<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Exceptions\DomainRuleException;
use App\Models\Order;
use App\Models\Part;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * Order state machine + its inventory side effects. See docs/ARCHITECTURE.md §4.
 */
class OrderWorkflow
{
    public function __construct(
        private readonly InventoryService $inventory,
        private readonly Notifier $notifier,
    ) {}

    public function accept(Order $order, User $actor): Order
    {
        return $this->transition($order, OrderStatus::Accepted, $actor, function (Order $o) use ($actor) {
            foreach ($o->items as $item) {
                $this->inventory->commitSale($this->part($item->part_id), $item->quantity, $o, $actor->id);
            }
            $o->accepted_at = now();
            $o->reservation_expires_at = null;
        });
    }

    public function reject(Order $order, User $actor, string $reason): Order
    {
        return $this->transition($order, OrderStatus::Rejected, $actor, function (Order $o) use ($actor, $reason) {
            $this->releaseAll($o, $actor, 'rejected');
            $o->reject_reason = $reason;
        }, $reason);
    }

    public function startPreparing(Order $order, User $actor): Order
    {
        return $this->transition($order, OrderStatus::Preparing, $actor);
    }

    public function markReady(Order $order, User $actor): Order
    {
        return $this->transition($order, OrderStatus::ReadyForDelivery, $actor, fn (Order $o) => $o->ready_at = now());
    }

    public function cancel(Order $order, User $actor, string $reason): Order
    {
        if ($order->delivery && in_array($order->delivery->status->value, ['picked_up', 'on_the_way'], true)) {
            throw new DomainRuleException('Order is already on the way and can no longer be cancelled.', 'too_late');
        }

        return $this->transition($order, OrderStatus::Cancelled, $actor, function (Order $o) use ($actor, $reason) {
            $o->status->stockCommitted()
                ? $this->returnAll($o, $actor, 'cancelled')
                : $this->releaseAll($o, $actor, 'cancelled');
            $o->delivery?->update(['status' => 'cancelled']);
            $o->cancel_reason = $reason;
            $o->cancelled_by = $actor->id;
            $o->cancelled_at = now();
        }, $reason);
    }

    public function complete(Order $order, User $actor): Order
    {
        return $this->transition($order, OrderStatus::Completed, $actor, fn (Order $o) => $o->completed_at = now());
    }

    /** Called by the delivery service — keeps order status mirrored to the delivery. */
    public function syncFromDelivery(Order $order, OrderStatus $to, ?User $actor, ?string $note = null): Order
    {
        return $this->transition($order, $to, $actor, function (Order $o) use ($to, $actor) {
            if ($to === OrderStatus::Delivered) {
                $o->delivered_at = now();
            }
            if ($to === OrderStatus::Returned) {
                $this->returnAll($o, $actor, 'returned after failed delivery');
            }
        }, $note);
    }

    /** Scheduler: release stock of pending orders whose hold expired. */
    public function expireStaleReservations(): int
    {
        $count = 0;
        Order::withoutGlobalScopes()->where('status', 'pending')
            ->where('reservation_expires_at', '<', now())
            ->each(function (Order $o) use (&$count) {
                $this->transition($o, OrderStatus::Rejected, null, function (Order $o) {
                    $this->releaseAll($o, null, 'reservation expired');
                    $o->reject_reason = 'Store did not respond in time';
                });
                $count++;
            });

        return $count;
    }

    private function transition(Order $order, OrderStatus $to, ?User $actor, ?callable $effect = null, ?string $note = null): Order
    {
        $order = DB::transaction(function () use ($order, $to, $actor, $effect, $note) {
            /** @var Order $o */
            $o = Order::withoutGlobalScopes()->whereKey($order->id)->lockForUpdate()->firstOrFail();
            $o->load('items', 'delivery', 'store');
            $from = $o->status;

            if (! $from->canTransitionTo($to)) {
                throw DomainRuleException::illegalTransition($from->value, $to->value);
            }
            if ($effect) {
                $effect($o);
            }
            $o->status = $to;
            $o->save();
            $o->history()->create(['from_status' => $from->value, 'to_status' => $to->value, 'actor_user_id' => $actor?->id, 'note' => $note]);

            return $o;
        });

        $this->notifier->toUsers($order->customer, 'order.status', __('order.status.'.$to->value),
            $order->number, ['order_id' => $order->id, 'status' => $to->value]);

        if ($to === OrderStatus::Cancelled && $actor?->id === $order->customer_id) {
            $this->notifier->toStore($order->store_id, 'orders.view', 'order.cancelled', 'إلغاء طلب '.$order->number, $note ?? '', ['order_id' => $order->id]);
        }

        return $order;
    }

    private function releaseAll(Order $o, ?User $actor, string $note): void
    {
        foreach ($o->items as $item) {
            $this->inventory->release($this->part($item->part_id), $item->quantity, $o, $actor?->id, $note);
        }
    }

    private function returnAll(Order $o, ?User $actor, string $note): void
    {
        foreach ($o->items as $item) {
            $this->inventory->returnToStock($this->part($item->part_id), $item->quantity, $o, $actor?->id, $note);
        }
    }

    private function part(int $id): Part
    {
        return Part::withoutGlobalScopes()->findOrFail($id);
    }
}
