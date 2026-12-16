<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\Driver;
use App\Models\FleetVehicle;
use App\Models\Order;
use App\Services\DeliveryService;
use Illuminate\Http\Request;

class DeliveryController extends Controller
{
    public function __construct(private readonly DeliveryService $deliveries) {}

    /** Assign the order to one of THIS store's drivers + vehicles (scoped lookups → 404 otherwise). */
    public function assign(Request $request, Order $order)
    {
        [$driver, $vehicle] = $this->resolve($request);
        $result = $this->deliveries->assign($order, $driver, $vehicle, $request->user());

        return $this->ok($result['delivery']->load('driver.user:id,name,phone', 'vehicle'), status: 201);
    }

    public function reassign(Request $request, Delivery $delivery)
    {
        [$driver, $vehicle] = $this->resolve($request);

        return $this->ok($this->deliveries->reassign($delivery, $driver, $vehicle, $request->user())->load('driver.user:id,name', 'vehicle'));
    }

    private function resolve(Request $request): array
    {
        $data = $request->validate(['driver_id' => ['required', 'integer'], 'fleet_vehicle_id' => ['nullable', 'integer']]);
        $driver = Driver::with('user')->findOrFail($data['driver_id']);
        $vehicleId = $data['fleet_vehicle_id'] ?? $driver->current_vehicle_id;
        abort_unless($vehicleId, 422, 'Driver has no assigned vehicle; choose one.');

        return [$driver, FleetVehicle::findOrFail($vehicleId)];
    }
}
