<?php

namespace App\Http\Controllers\Customer;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\DeliveryFeeCalculator;
use App\Services\OrderWorkflow;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function __construct(private readonly OrderWorkflow $workflow) {}

    public function index(Request $request)
    {
        $scope = $request->query('scope', 'active'); // active | past
        $q = $request->user()->orders()->with(['store:id,name_ar,name_en', 'items', 'delivery:id,order_id,status'])->latest('placed_at');
        $scope === 'past'
            ? $q->whereIn('status', ['completed', 'cancelled', 'rejected', 'returned', 'delivered'])
            : $q->whereNotIn('status', ['completed', 'cancelled', 'rejected', 'returned', 'delivered']);

        return $this->ok($q->paginate($this->perPage()));
    }

    public function show(Request $request, Order $order)
    {
        $this->own($request, $order);
        $order->load(['store:id,name_ar,name_en,phone,lat,lng', 'items.part.images', 'history', 'delivery.driver.user:id,name,phone', 'delivery.vehicle:id,plate_no,type,make,model,color']);

        return $this->ok($order, [
            'can_cancel' => $order->customerCanCancel(),
            // The customer reads this code to the driver at hand-over.
            'delivery_code' => $order->delivery?->status->isOpen() ? $order->delivery->confirmation_code : null,
        ]);
    }

    public function cancel(Request $request, Order $order)
    {
        $this->own($request, $order);
        abort_unless($order->customerCanCancel(), 409, 'This order can no longer be cancelled. Please contact the store.');
        $data = $request->validate(['reason' => ['required', 'string', 'max:200']]);

        return $this->ok($this->workflow->cancel($order, $request->user(), $data['reason']));
    }

    /** Last known vehicle position — only while the parcel is on the move. */
    public function tracking(Request $request, Order $order, DeliveryFeeCalculator $geo)
    {
        $this->own($request, $order);
        $delivery = $order->delivery;
        if (! $delivery || ! $delivery->status->isTracking()) {
            return $this->ok(['available' => false, 'status' => $delivery?->status]);
        }
        $ping = $delivery->pings()->latest('recorded_at')->first();
        $driver = $delivery->driver()->with('user:id,name,phone')->first();
        $eta = null;
        if ($ping) {
            $km = $geo->haversineKm($ping->lat, $ping->lng, $order->address['lat'], $order->address['lng']) * 1.3;
            $eta = (int) ceil($km / 30 * 60); // ~30 km/h urban average
        }

        return $this->ok([
            'available' => true,
            'status' => $delivery->status,
            'driver' => ['name' => $driver->user->name, 'phone' => $driver->user->phone],
            'vehicle' => $delivery->vehicle()->first(['plate_no', 'type', 'make', 'model', 'color']),
            'position' => $ping ? ['lat' => $ping->lat, 'lng' => $ping->lng, 'heading' => $ping->heading, 'at' => $ping->recorded_at] : null,
            'origin' => $order->store?->only(['lat', 'lng']),
            'destination' => ['lat' => $order->address['lat'], 'lng' => $order->address['lng']],
            'eta_minutes' => $eta,
        ]);
    }

    private function own(Request $request, Order $order): void
    {
        abort_unless($order->customer_id === $request->user()->id, 404);
    }
}
