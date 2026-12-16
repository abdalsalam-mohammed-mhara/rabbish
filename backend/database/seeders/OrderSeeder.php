<?php

namespace Database\Seeders;

use App\Enums\DeliveryStatus;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Part;
use App\Models\User;
use App\Services\CheckoutService;
use App\Services\DeliveryService;
use App\Services\OrderWorkflow;
use Illuminate\Database\Seeder;

/**
 * Builds realistic history by driving the REAL domain services — so stock ledger,
 * status history, deliveries, payments and notifications are all consistent.
 */
class OrderSeeder extends Seeder
{
    public function run(CheckoutService $checkout, OrderWorkflow $wf, DeliveryService $deliveries): void
    {
        $customers = User::where('type', 'customer')->with('addresses')->get();
        // Target end-state for each generated order, weighted toward completed history.
        $plan = ['completed', 'completed', 'completed', 'completed', 'delivered', 'on_the_way', 'picked_up', 'assigned',
            'ready_for_delivery', 'preparing', 'accepted', 'pending', 'pending', 'rejected', 'cancelled', 'failed'];

        foreach (range(0, 27) as $n) {
            $customer = $customers[$n % $customers->count()];
            $address = $customer->addresses->firstWhere('is_default', true);
            $part = Part::withoutGlobalScopes()->where('status', 'active')
                ->whereColumn('quantity_on_hand', '>', 'quantity_reserved')
                ->whereHas('store', fn ($s) => $s->where('city', $address->city))
                ->inRandomOrder()->first();
            if (! $part) {
                continue;
            }

            $order = $checkout->place($customer, [['part_id' => $part->id, 'quantity' => 1]], $address, 'cash_on_delivery')->orders->first();
            $target = $plan[$n % count($plan)];
            $staff = User::whereHas('staff', fn ($s) => $s->where('store_id', $order->store_id)->where('role', 'sales'))->first();

            $this->advance($order, $target, $staff, $wf, $deliveries);

            // Spread history over the last 30 days (newest orders are the still-active ones).
            $daysAgo = in_array($target, ['completed', 'rejected', 'cancelled'], true) ? random_int(1, 29) : 0;
            $placed = now()->subDays($daysAgo)->subMinutes(random_int(10, 600));
            Order::withoutGlobalScopes()->whereKey($order->id)->update(['placed_at' => $placed, 'created_at' => $placed]);
        }
    }

    private function advance(Order $order, string $target, User $staff, OrderWorkflow $wf, DeliveryService $deliveries): void
    {
        if ($target === 'pending') {
            return;
        }
        if ($target === 'rejected') {
            $wf->reject($order, $staff, 'القطعة محجوزة لزبون في المحل');

            return;
        }
        if ($target === 'cancelled') {
            $wf->cancel($order, $order->customer, 'وجدت القطعة في مكان أقرب');

            return;
        }

        $order = $wf->accept($order, $staff);
        if ($target === 'accepted') {
            return;
        }
        $order = $wf->startPreparing($order, $staff);
        if ($target === 'preparing') {
            return;
        }
        $order = $wf->markReady($order, $staff);
        if ($target === 'ready_for_delivery') {
            return;
        }

        $driver = Driver::withoutGlobalScopes()->with('user')->where('store_id', $order->store_id)->whereNotNull('current_vehicle_id')->inRandomOrder()->first();
        $result = $deliveries->assign($order, $driver, $driver->vehicle()->withoutGlobalScopes()->first(), $staff);
        $delivery = $result['delivery'];
        if ($target === 'assigned') {
            return;
        }

        foreach ([DeliveryStatus::Acknowledged, DeliveryStatus::PickedUp] as $step) {
            $delivery = $deliveries->driverUpdate($delivery, $driver, $step, null, null, null);
        }
        if ($target === 'picked_up') {
            return;
        }
        $delivery = $deliveries->driverUpdate($delivery, $driver, DeliveryStatus::OnTheWay, null, null, null);
        $deliveries->recordLocation($driver->fresh(), $order->address['lat'] + 0.02, $order->address['lng'] - 0.015, 38.5, 120);
        if ($target === 'on_the_way') {
            return;
        }
        if ($target === 'failed') {
            $deliveries->fail($delivery, $driver, 'customer_unreachable', 'الهاتف مغلق، تم الاتصال 3 مرات');

            return;
        }

        $deliveries->complete($delivery, $driver, $result['code'], null, null, null);
        if ($target === 'completed') {
            $wf->complete($order->fresh(), $staff);
        }
    }
}
