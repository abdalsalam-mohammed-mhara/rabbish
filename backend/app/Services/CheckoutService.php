<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Exceptions\DomainRuleException;
use App\Models\Checkout;
use App\Models\CustomerAddress;
use App\Models\Order;
use App\Models\Part;
use App\Models\PlatformSetting;
use App\Models\Store;
use App\Models\User;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Turns a multi-store cart into one Checkout + one Order per store,
 * reserving stock for every line atomically.
 */
class CheckoutService
{
    public function __construct(
        private readonly InventoryService $inventory,
        private readonly DeliveryFeeCalculator $fees,
        private readonly Notifier $notifier,
    ) {}

    /**
     * @param  array<int, array{part_id:int, quantity:int}>  $items
     * @return array{groups: array, subtotal:int, delivery_total:int, grand_total:int}
     */
    public function quote(array $items, CustomerAddress $address): array
    {
        $parts = $this->loadParts($items);
        $groups = [];

        foreach ($parts->groupBy('store_id') as $storeId => $storeParts) {
            /** @var Store $store */
            $store = $storeParts->first()->store;
            $lines = $storeParts->map(function (Part $p) use ($items) {
                $qty = $this->qtyFor($items, $p->id);

                return [
                    'part_id' => $p->id,
                    'title_ar' => $p->title_ar,
                    'title_en' => $p->title_en,
                    'unit_price' => $p->price,
                    'quantity' => $qty,
                    'line_total' => $p->price * $qty,
                    'available' => $p->quantity_available,
                    'ok' => $p->quantity_available >= $qty,
                ];
            })->values();
            $delivery = $this->fees->quote($store, $address->lat, $address->lng);
            $subtotal = $lines->sum('line_total');

            $groups[] = [
                'store' => ['id' => $store->id, 'name_ar' => $store->name_ar, 'name_en' => $store->name_en],
                'lines' => $lines->all(),
                'subtotal' => $subtotal,
                'delivery_fee' => $delivery['fee'],
                'distance_km' => $delivery['distance_km'],
                'total' => $subtotal + $delivery['fee'],
            ];
        }

        $subtotal = array_sum(array_column($groups, 'subtotal'));
        $deliveryTotal = array_sum(array_column($groups, 'delivery_fee'));

        return ['groups' => $groups, 'subtotal' => $subtotal, 'delivery_total' => $deliveryTotal, 'grand_total' => $subtotal + $deliveryTotal];
    }

    public function place(User $customer, array $items, CustomerAddress $address, string $paymentMethod, ?string $note = null): Checkout
    {
        if (PlatformSetting::get('general.maintenance_mode', false)) {
            throw new DomainRuleException(__('account.maintenance'), 'maintenance', 503);
        }
        $quote = $this->quote($items, $address);

        $checkout = DB::transaction(function () use ($customer, $quote, $address, $paymentMethod, $note) {
            $checkout = Checkout::create([
                'user_id' => $customer->id,
                'address_id' => $address->id,
                'payment_method' => $paymentMethod,
                'subtotal' => $quote['subtotal'],
                'delivery_total' => $quote['delivery_total'],
                'grand_total' => $quote['grand_total'],
            ]);

            foreach ($quote['groups'] as $group) {
                $store = Store::findOrFail($group['store']['id']);
                $order = Order::withoutGlobalScopes()->create([
                    'number' => $this->orderNumber(),
                    'checkout_id' => $checkout->id,
                    'store_id' => $store->id,
                    'customer_id' => $customer->id,
                    'address' => $address->only(['label', 'city', 'district', 'street', 'landmark', 'lat', 'lng']) + ['phone' => $customer->phone, 'name' => $customer->name],
                    'status' => OrderStatus::Pending,
                    'payment_method' => $paymentMethod,
                    'subtotal' => $group['subtotal'],
                    'delivery_fee' => $group['delivery_fee'],
                    'delivery_distance_km' => $group['distance_km'],
                    'commission_amount' => intdiv($group['subtotal'] * $store->commission_rate_bp, 10_000),
                    'total' => $group['total'],
                    'customer_note' => $note,
                    'placed_at' => now(),
                    'reservation_expires_at' => now()->addMinutes((int) PlatformSetting::get('orders.reservation_minutes', config('rabbish.reservation_minutes'))),
                ]);

                foreach ($group['lines'] as $line) {
                    $part = Part::withoutGlobalScopes()->findOrFail($line['part_id']);
                    // Throws 409 and rolls back the whole checkout if any line can't be reserved.
                    $this->inventory->reserve($part, $line['quantity'], $order, $customer->id);
                    $order->items()->create([
                        'part_id' => $part->id,
                        'title_ar' => $part->title_ar,
                        'title_en' => $part->title_en,
                        'oem_number' => $part->oem_number,
                        'condition' => $part->condition,
                        'unit_price' => $part->price,
                        'quantity' => $line['quantity'],
                        'line_total' => $line['line_total'],
                    ]);
                }

                $order->history()->create(['to_status' => 'pending', 'actor_user_id' => $customer->id]);
            }

            return $checkout;
        });

        foreach ($checkout->orders as $order) {
            $this->notifier->toStore($order->store_id, 'orders.manage', 'order.new',
                'طلب جديد '.$order->number, number_format($order->total / 1000, 3).' د.ل', ['order_id' => $order->id]);
        }

        return $checkout->load('orders.items');
    }

    private function loadParts(array $items): Collection
    {
        if ($items === []) {
            throw new DomainRuleException('Cart is empty.', 'empty_cart', 422);
        }

        $parts = Part::withoutGlobalScopes()->with('store')
            ->whereIn('id', array_column($items, 'part_id'))->get();

        foreach ($items as $item) {
            $part = $parts->firstWhere('id', $item['part_id']);
            if (! $part || $part->status !== 'active' || ! $part->store->isSelling()) {
                throw new DomainRuleException('A product in your cart is no longer available.', 'part_unavailable', 422);
            }
            if ($part->quantity_available < $item['quantity']) {
                throw DomainRuleException::insufficientStock($part->title_en);
            }
        }

        return $parts;
    }

    private function qtyFor(array $items, int $partId): int
    {
        return (int) collect($items)->where('part_id', $partId)->sum('quantity');
    }

    private function orderNumber(): string
    {
        return 'RB'.now()->format('ymd').strtoupper(Str::random(4));
    }
}
