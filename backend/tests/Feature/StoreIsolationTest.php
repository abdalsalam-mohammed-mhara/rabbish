<?php

namespace Tests\Feature;

use App\Models\Delivery;
use App\Models\Driver;
use App\Models\Order;
use App\Models\Part;
use App\Models\Store;
use App\Models\User;
use Tests\TestCase;

class StoreIsolationTest extends TestCase
{
    public function test_staff_cannot_read_another_stores_order_or_part(): void
    {
        [$a, $b] = Store::where('status', 'active')->take(2)->get();
        $foreignOrder = Order::withoutGlobalScopes()->where('store_id', $b->id)->firstOrFail();
        $foreignPart = Part::withoutGlobalScopes()->where('store_id', $b->id)->firstOrFail();

        $this->actingAsType($this->staffOf($a->id, 'manager'));

        $this->getJson("/api/v1/store/orders/{$foreignOrder->id}")->assertNotFound();
        $this->getJson("/api/v1/store/parts/{$foreignPart->id}")->assertNotFound();
        $this->postJson("/api/v1/store/orders/{$foreignOrder->id}/accept")->assertNotFound();

        $ids = collect($this->getJson('/api/v1/store/orders?per_page=100')->assertOk()->json('data'))->pluck('store_id')->unique();
        $this->assertEquals([$a->id], $ids->values()->all());
    }

    public function test_store_cannot_assign_another_stores_driver(): void
    {
        [$a, $b] = Store::where('status', 'active')->take(2)->get();
        $order = Order::withoutGlobalScopes()->where('store_id', $a->id)->where('status', 'ready_for_delivery')->first()
            ?? Order::withoutGlobalScopes()->where('store_id', $a->id)->where('status', 'accepted')->firstOrFail();
        $foreignDriver = Driver::withoutGlobalScopes()->where('store_id', $b->id)->firstOrFail();

        $this->actingAsType($this->staffOf($a->id, 'sales'))
            ->postJson("/api/v1/store/orders/{$order->id}/delivery", ['driver_id' => $foreignDriver->id])
            ->assertNotFound();
    }

    public function test_inventory_role_cannot_manage_orders_or_fleet(): void
    {
        // Seeded orders land on random stores, so start from a pending order rather than from a store.
        $order = Order::withoutGlobalScopes()->where('status', 'pending')->firstOrFail();

        $this->actingAsType($this->staffOf($order->store_id, 'inventory'));
        $this->postJson("/api/v1/store/orders/{$order->id}/accept")->assertForbidden();
        $this->getJson('/api/v1/store/fleet/drivers')->assertForbidden();
        $this->getJson('/api/v1/store/finance/summary')->assertForbidden();
        $this->getJson('/api/v1/store/parts')->assertOk();
    }

    public function test_driver_only_sees_own_deliveries_and_no_order_pool(): void
    {
        $delivery = Delivery::withoutGlobalScopes()->firstOrFail();
        $other = Driver::withoutGlobalScopes()->where('store_id', $delivery->store_id)->whereKeyNot($delivery->driver_id)->firstOrFail();

        $this->actingAsType(User::findOrFail($other->user_id));
        $this->getJson("/api/v1/driver/deliveries/{$delivery->id}")->assertNotFound();
        $this->postJson("/api/v1/driver/deliveries/{$delivery->id}/acknowledge")->assertNotFound();
        $this->getJson('/api/v1/store/orders')->assertForbidden();   // wrong app
        $this->getJson('/api/v1/admin/overview')->assertForbidden();
    }

    public function test_suspended_store_is_locked_out(): void
    {
        $store = Store::where('status', 'active')->firstOrFail();
        $store->update(['status' => 'suspended']);

        $this->actingAsType($this->staffOf($store->id, 'owner'))->getJson('/api/v1/store/dashboard')->assertForbidden();
        $this->getJson("/api/v1/catalog/parts?store_id={$store->id}")->assertOk()->assertJsonCount(0, 'data');
    }
}
