<?php

namespace App\Services;

use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Exceptions\DomainRuleException;
use App\Models\Delivery;
use App\Models\Driver;
use App\Models\FleetVehicle;
use App\Models\LocationPing;
use App\Models\Order;
use App\Models\PlatformSetting;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * Store-owned delivery operations. See docs/ARCHITECTURE.md §5.
 * Drivers never pick work — the store assigns it.
 */
class DeliveryService
{
    public function __construct(
        private readonly OrderWorkflow $orders,
        private readonly Notifier $notifier,
    ) {}

    /** @return array{delivery: Delivery, code: string} plain code is returned once, for the customer. */
    public function assign(Order $order, Driver $driver, FleetVehicle $vehicle, User $by): array
    {
        $this->assertSameStore($order->store_id, $driver, $vehicle);

        if ($order->status !== OrderStatus::ReadyForDelivery && $order->status !== OrderStatus::Preparing && $order->status !== OrderStatus::Accepted) {
            throw new DomainRuleException('Order must be accepted before a delivery can be assigned.', 'order_not_ready');
        }
        if ($order->delivery && $order->delivery->status->isOpen()) {
            throw new DomainRuleException('Order already has an active delivery. Use reassign.', 'already_assigned');
        }
        $this->assertDriverUsable($driver, $vehicle);

        $code = (string) random_int(100000, 999999);

        $delivery = DB::transaction(function () use ($order, $driver, $vehicle, $by, $code) {
            $previousAttempts = $order->delivery?->attempts ?? 0;
            $order->delivery?->delete();

            $delivery = Delivery::create([
                'store_id' => $order->store_id,
                'order_id' => $order->id,
                'driver_id' => $driver->id,
                'fleet_vehicle_id' => $vehicle->id,
                'status' => DeliveryStatus::Assigned,
                'confirmation_code' => $code,
                'assigned_by' => $by->id,
                'assigned_at' => now(),
                'attempts' => $previousAttempts + 1,
            ]);
            $delivery->events()->create(['status' => 'assigned', 'user_id' => $by->id]);
            $vehicle->update(['status' => 'in_use']);

            return $delivery;
        });

        $this->notifier->toDriver($driver, 'delivery.assigned', 'مهمة توصيل جديدة',
            "{$order->number} — {$order->address['district']}", ['delivery_id' => $delivery->id, 'order_id' => $delivery->order_id]);
        $this->notifier->toUsers($order->customer, 'delivery.code', 'رمز تأكيد الاستلام',
            "رمز استلام طلبك {$order->number}: {$code}", ['order_id' => $order->id]);

        return ['delivery' => $delivery, 'code' => $code];
    }

    public function reassign(Delivery $delivery, Driver $driver, FleetVehicle $vehicle, User $by): Delivery
    {
        if (! $delivery->status->isReassignable()) {
            throw new DomainRuleException('Delivery can only be reassigned before pickup.', 'not_reassignable');
        }
        $this->assertSameStore($delivery->store_id, $driver, $vehicle);
        $this->assertDriverUsable($driver, $vehicle);

        $old = $delivery->driver;
        $delivery->update(['driver_id' => $driver->id, 'fleet_vehicle_id' => $vehicle->id, 'status' => DeliveryStatus::Assigned, 'acknowledged_at' => null]);
        $delivery->events()->create(['status' => 'assigned', 'user_id' => $by->id, 'note' => 'reassigned from driver #'.$old->id]);

        $this->notifier->toDriver($old, 'delivery.unassigned', 'تم سحب مهمة', $delivery->order->number, ['delivery_id' => $delivery->id, 'order_id' => $delivery->order_id]);
        $this->notifier->toDriver($driver, 'delivery.assigned', 'مهمة توصيل جديدة', $delivery->order->number, ['delivery_id' => $delivery->id, 'order_id' => $delivery->order_id]);

        return $delivery->refresh();
    }

    /** Driver-initiated status change along allowed transitions. */
    public function driverUpdate(Delivery $delivery, Driver $driver, DeliveryStatus $to, ?float $lat, ?float $lng, ?string $note): Delivery
    {
        $this->assertOwnedBy($delivery, $driver);
        if (! $delivery->status->driverCanMoveTo($to) || in_array($to, [DeliveryStatus::Delivered, DeliveryStatus::Failed], true)) {
            throw DomainRuleException::illegalTransition($delivery->status->value, $to->value);
        }

        DB::transaction(function () use ($delivery, $driver, $to, $lat, $lng, $note) {
            $stamp = match ($to) {
                DeliveryStatus::Acknowledged => ['acknowledged_at' => now()],
                DeliveryStatus::PickedUp => ['picked_up_at' => now()],
                default => [],
            };
            $delivery->update(['status' => $to] + $stamp);
            $delivery->events()->create(compact('lat', 'lng', 'note') + ['status' => $to->value, 'user_id' => $driver->user_id]);

            if ($to === DeliveryStatus::PickedUp) {
                $driver->update(['status' => 'on_delivery']);
                $order = $delivery->order;
                if ($order->status === OrderStatus::Accepted || $order->status === OrderStatus::Preparing) {
                    // Store skipped "ready" — walk the order forward so history stays consistent.
                    if ($order->status === OrderStatus::Accepted) {
                        $order = $this->orders->startPreparing($order, $driver->user);
                    }
                    $order = $this->orders->markReady($order, $driver->user);
                }
                $this->orders->syncFromDelivery($order, OrderStatus::OutForDelivery, $driver->user);
            }
        });

        $this->notifier->toStore($delivery->store_id, 'fleet.view', 'delivery.status',
            "{$driver->user->name}: ".__('delivery.status.'.$to->value), $delivery->order->number, ['delivery_id' => $delivery->id, 'order_id' => $delivery->order_id]);

        return $delivery->refresh();
    }

    public function complete(Delivery $delivery, Driver $driver, ?string $code, ?string $proofPath, ?string $notes, ?int $cashCollected): Delivery
    {
        $this->assertOwnedBy($delivery, $driver);
        if (! $delivery->status->driverCanMoveTo(DeliveryStatus::Delivered)) {
            throw DomainRuleException::illegalTransition($delivery->status->value, 'delivered');
        }

        $codeOk = $code !== null && hash_equals($delivery->confirmation_code, trim($code));
        $store = $delivery->store;
        if (! $codeOk && ! ($proofPath && ! $store->requires_delivery_photo && $notes)) {
            throw new DomainRuleException('Invalid confirmation code. Provide the customer code, or a proof photo with notes.', 'invalid_code', 422);
        }
        if ($store->requires_delivery_photo && ! $proofPath) {
            throw new DomainRuleException('This store requires a proof-of-delivery photo.', 'photo_required', 422);
        }

        DB::transaction(function () use ($delivery, $driver, $proofPath, $notes, $cashCollected, $codeOk) {
            $order = $delivery->order;
            $delivery->update([
                'status' => DeliveryStatus::Delivered,
                'delivered_at' => now(),
                'proof_photo_path' => $proofPath,
                'notes' => $notes,
                'cash_collected' => $order->payment_method === 'cash_on_delivery' ? ($cashCollected ?? $order->total) : null,
            ]);
            $delivery->events()->create(['status' => 'delivered', 'user_id' => $driver->user_id, 'note' => $codeOk ? 'code verified' : 'proof photo']);

            if ($order->payment_method === 'cash_on_delivery') {
                Payment::create([
                    'store_id' => $order->store_id, 'order_id' => $order->id, 'method' => 'cash_on_delivery',
                    'amount' => $delivery->cash_collected, 'status' => 'collected',
                    'collected_by_driver_id' => $driver->id, 'collected_at' => now(),
                ]);
                $order->update(['payment_status' => 'paid']);
            }

            $this->orders->syncFromDelivery($order, OrderStatus::Delivered, $driver->user);
            $this->releaseDriver($driver, $delivery);
        });

        $this->notifier->toStore($delivery->store_id, 'orders.view', 'delivery.completed', 'تم التسليم', $delivery->order->number, ['delivery_id' => $delivery->id, 'order_id' => $delivery->order_id]);

        return $delivery->refresh();
    }

    public function fail(Delivery $delivery, Driver $driver, string $reason, ?string $note): Delivery
    {
        $this->assertOwnedBy($delivery, $driver);
        if (! $delivery->status->driverCanMoveTo(DeliveryStatus::Failed)) {
            throw DomainRuleException::illegalTransition($delivery->status->value, 'failed');
        }

        DB::transaction(function () use ($delivery, $driver, $reason, $note) {
            $delivery->update(['status' => DeliveryStatus::Failed, 'failed_at' => now(), 'failed_reason' => $reason, 'notes' => $note]);
            $delivery->events()->create(['status' => 'failed', 'user_id' => $driver->user_id, 'note' => "{$reason}: {$note}"]);

            $attemptsLeft = $delivery->attempts < (int) PlatformSetting::get('delivery.max_attempts', config('rabbish.max_delivery_attempts'));
            $this->orders->syncFromDelivery($delivery->order, $attemptsLeft ? OrderStatus::ReadyForDelivery : OrderStatus::Returned, $driver->user, $reason);
            $this->releaseDriver($driver, $delivery);
        });

        $this->notifier->toStore($delivery->store_id, 'deliveries.assign', 'delivery.failed', 'تعذر التسليم', $delivery->order->number." — {$reason}", ['delivery_id' => $delivery->id, 'order_id' => $delivery->order_id]);

        return $delivery->refresh();
    }

    public function recordLocation(Driver $driver, float $lat, float $lng, ?float $speed, ?int $heading): void
    {
        $active = $driver->activeDelivery();
        if (! $active) {
            throw new DomainRuleException('Location is only shared during an active delivery.', 'no_active_delivery', 403);
        }

        LocationPing::create([
            'store_id' => $driver->store_id, 'driver_id' => $driver->id, 'delivery_id' => $active->id,
            'lat' => $lat, 'lng' => $lng, 'speed_kmh' => $speed, 'heading' => $heading, 'recorded_at' => now(),
        ]);
        $driver->update(['last_lat' => $lat, 'last_lng' => $lng, 'last_seen_at' => now()]);
    }

    private function releaseDriver(Driver $driver, Delivery $delivery): void
    {
        $stillBusy = $driver->deliveries()->whereKeyNot($delivery->id)->whereIn('status', ['picked_up', 'on_the_way'])->exists();
        if (! $stillBusy) {
            $driver->update(['status' => 'available']);
        }
    }

    private function assertSameStore(int $storeId, Driver $driver, FleetVehicle $vehicle): void
    {
        if ($driver->store_id !== $storeId || $vehicle->store_id !== $storeId) {
            abort(403, 'Driver and vehicle must belong to the same store as the order.');
        }
    }

    private function assertDriverUsable(Driver $driver, FleetVehicle $vehicle): void
    {
        if (in_array($driver->status, ['suspended', 'off_duty'], true) || $driver->user->status !== 'active') {
            throw new DomainRuleException('Driver is not on duty.', 'driver_unavailable');
        }
        if (in_array($vehicle->status, ['maintenance', 'out_of_service'], true)) {
            throw new DomainRuleException('Vehicle is not operational.', 'vehicle_unavailable');
        }
    }

    private function assertOwnedBy(Delivery $delivery, Driver $driver): void
    {
        abort_unless($delivery->driver_id === $driver->id, 403, 'This delivery is not assigned to you.');
    }
}
