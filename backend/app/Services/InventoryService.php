<?php

namespace App\Services;

use App\Exceptions\DomainRuleException;
use App\Models\Part;
use App\Models\StockMovement;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

/**
 * The only place stock counters change. Every method must run inside a DB transaction
 * and locks the part row (SELECT … FOR UPDATE) so concurrent checkouts cannot oversell.
 *
 *   available = on_hand − reserved   (never negative)
 */
class InventoryService
{
    public function __construct(private readonly Notifier $notifier) {}

    /** Hold stock for a pending order. */
    public function reserve(Part $part, int $qty, Model $ref, ?int $userId = null): Part
    {
        $locked = $this->lock($part);
        if ($locked->status !== 'active' || $locked->quantity_available < $qty) {
            throw DomainRuleException::insufficientStock($locked->title_en);
        }
        $locked->quantity_reserved += $qty;

        return $this->persist($locked, 'reserve', $qty, $ref, $userId);
    }

    /** Release a hold (order rejected / cancelled before acceptance / hold expired). */
    public function release(Part $part, int $qty, Model $ref, ?int $userId = null, ?string $note = null): Part
    {
        $locked = $this->lock($part);
        $locked->quantity_reserved = max(0, $locked->quantity_reserved - $qty);

        return $this->persist($locked, 'release', -$qty, $ref, $userId, $note);
    }

    /** Convert a hold into a sale (store accepted the order). */
    public function commitSale(Part $part, int $qty, Model $ref, ?int $userId = null): Part
    {
        $locked = $this->lock($part);
        if ($locked->quantity_on_hand < $qty) {
            throw DomainRuleException::insufficientStock($locked->title_en);
        }
        $locked->quantity_reserved = max(0, $locked->quantity_reserved - $qty);
        $locked->quantity_on_hand -= $qty;

        $saved = $this->persist($locked, 'sale', -$qty, $ref, $userId);
        if ($saved->isLowStock()) {
            $this->notifier->toStore($saved->store_id, 'inventory.view', 'stock.low',
                __('Low stock'), "{$saved->title_ar} — {$saved->quantity_available}", ['part_id' => $saved->id]);
        }

        return $saved;
    }

    /** Put sold units back (cancelled after acceptance, returned delivery). */
    public function returnToStock(Part $part, int $qty, Model $ref, ?int $userId = null, ?string $note = null): Part
    {
        $locked = $this->lock($part);
        $locked->quantity_on_hand += $qty;

        return $this->persist($locked, 'return', $qty, $ref, $userId, $note);
    }

    /** Manual intake / correction / write-off by inventory staff. */
    public function adjust(Part $part, string $type, int $delta, ?int $userId, ?string $note = null): Part
    {
        return DB::transaction(function () use ($part, $type, $delta, $userId, $note) {
            $locked = $this->lock($part);
            $newOnHand = $locked->quantity_on_hand + $delta;
            if ($newOnHand < $locked->quantity_reserved) {
                throw new DomainRuleException('Cannot reduce stock below the quantity reserved by open orders.', 'below_reserved', 422);
            }
            $locked->quantity_on_hand = $newOnHand;

            return $this->persist($locked, $type, $delta, null, $userId, $note);
        });
    }

    private function lock(Part $part): Part
    {
        return Part::withoutGlobalScopes()->whereKey($part->getKey())->lockForUpdate()->firstOrFail();
    }

    private function persist(Part $part, string $type, int $qty, ?Model $ref, ?int $userId, ?string $note = null): Part
    {
        $part->save();

        StockMovement::withoutGlobalScopes()->create([
            'store_id' => $part->store_id,
            'part_id' => $part->id,
            'type' => $type,
            'quantity' => $qty,
            'on_hand_after' => $part->quantity_on_hand,
            'reserved_after' => $part->quantity_reserved,
            'reference_type' => $ref?->getMorphClass(),
            'reference_id' => $ref?->getKey(),
            'user_id' => $userId,
            'note' => $note,
        ]);

        return $part;
    }
}
