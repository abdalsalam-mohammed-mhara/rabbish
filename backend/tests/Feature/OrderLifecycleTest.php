<?php

namespace Tests\Feature;

use App\Models\Delivery;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Part;
use App\Models\User;
use Tests\TestCase;

class OrderLifecycleTest extends TestCase
{
    private function customerAndPart(): array
    {
        $customer = User::where('type', 'customer')->with('addresses')->firstOrFail();
        $address = $customer->addresses->firstWhere('is_default', true);
        $part = Part::withoutGlobalScopes()->where('status', 'active')
            ->whereColumn('quantity_on_hand', '>', 'quantity_reserved')
            ->whereHas('store', fn ($s) => $s->where('city', $address->city))->firstOrFail();

        return [$customer, $address, $part];
    }

    public function test_checkout_reserves_stock_and_reject_releases_it(): void
    {
        [$customer, $address, $part] = $this->customerAndPart();
        $before = $part->quantity_available;

        $this->actingAsType($customer)->postJson('/api/v1/customer/checkout', [
            'items' => [['part_id' => $part->id, 'quantity' => 1]], 'address_id' => $address->id, 'payment_method' => 'cash_on_delivery',
        ])->assertCreated();
        $this->assertSame($before - 1, $part->fresh()->quantity_available);

        $order = Order::withoutGlobalScopes()->where('customer_id', $customer->id)->latest('id')->firstOrFail();
        $this->actingAsType($this->staffOf($order->store_id, 'sales'))
            ->postJson("/api/v1/store/orders/{$order->id}/reject", ['reason' => 'test'])->assertOk();
        $this->assertSame($before, $part->fresh()->quantity_available);
    }

    public function test_cannot_buy_more_than_available(): void
    {
        [$customer, $address, $part] = $this->customerAndPart();

        $this->actingAsType($customer)->postJson('/api/v1/customer/checkout', [
            'items' => [['part_id' => $part->id, 'quantity' => $part->quantity_available + 1]],
            'address_id' => $address->id, 'payment_method' => 'cash_on_delivery',
        ])->assertStatus(409)->assertJsonPath('code', 'insufficient_stock');
    }

    public function test_full_happy_path_with_store_fleet_and_delivery_code(): void
    {
        [$customer, $address, $part] = $this->customerAndPart();
        $onHand = $part->quantity_on_hand;

        $this->actingAsType($customer)->postJson('/api/v1/customer/checkout', [
            'items' => [['part_id' => $part->id, 'quantity' => 1]], 'address_id' => $address->id, 'payment_method' => 'cash_on_delivery',
        ])->assertCreated();
        $order = Order::withoutGlobalScopes()->where('customer_id', $customer->id)->latest('id')->firstOrFail();

        $sales = $this->staffOf($order->store_id, 'sales');
        $this->actingAsType($sales);
        foreach (['accept', 'prepare', 'ready'] as $step) {
            $this->postJson("/api/v1/store/orders/{$order->id}/{$step}")->assertOk();
        }
        $this->assertSame($onHand - 1, $part->fresh()->quantity_on_hand);

        $driver = Driver::withoutGlobalScopes()->where('store_id', $order->store_id)->whereNotNull('current_vehicle_id')->firstOrFail();
        $this->postJson("/api/v1/store/orders/{$order->id}/delivery", ['driver_id' => $driver->id])->assertCreated();
        $delivery = Delivery::withoutGlobalScopes()->where('order_id', $order->id)->firstOrFail();

        $code = $this->actingAsType($customer)->getJson("/api/v1/customer/orders/{$order->id}")->assertOk()->json('meta.delivery_code');
        $this->assertMatchesRegularExpression('/^\d{6}$/', $code);

        $this->actingAsType(User::findOrFail($driver->user_id));
        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/acknowledge")->assertOk();
        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/status", ['status' => 'picked_up'])->assertOk();
        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/status", ['status' => 'on_the_way'])->assertOk();
        $this->postJson('/api/v1/driver/location', ['lat' => 32.88, 'lng' => 13.18])->assertOk();
        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/complete", ['code' => '000000'])->assertStatus(422);
        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/complete", ['code' => $code])->assertOk();

        $order->refresh();
        $this->assertSame('delivered', $order->status->value);
        $this->assertSame('paid', $order->payment_status);
    }
}
