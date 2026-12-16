<?php

namespace App\Http\Controllers\Driver;

use App\Enums\DeliveryStatus;
use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\Driver;
use App\Services\DeliveryService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * A driver only ever sees deliveries assigned to them. There is no "available orders" endpoint.
 */
class DeliveryController extends Controller
{
    public function __construct(private readonly DeliveryService $service) {}

    public function index(Request $request)
    {
        $driver = $this->driver($request);
        $scope = $request->query('scope', 'active');
        $q = $driver->deliveries()->with('order:id,number,address,total,payment_method,status')->latest('assigned_at');
        $scope === 'history'
            ? $q->whereIn('status', ['delivered', 'failed', 'cancelled'])
            : $q->whereIn('status', ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way']);

        return $this->ok($q->paginate($this->perPage()));
    }

    public function show(Request $request, Delivery $delivery)
    {
        $this->own($request, $delivery);

        return $this->ok($delivery->load([
            'order:id,number,address,total,subtotal,delivery_fee,payment_method,payment_status,customer_note,customer_id',
            'order.customer:id,name,phone', 'order.items:id,order_id,title_ar,title_en,oem_number,quantity,unit_price',
            'vehicle', 'events', 'store:id,name_ar,name_en,address,lat,lng,phone,requires_delivery_photo',
        ]));
    }

    public function acknowledge(Request $request, Delivery $delivery)
    {
        $this->own($request, $delivery);
        return $this->ok($this->service->driverUpdate($delivery, $this->driver($request), DeliveryStatus::Acknowledged, $request->input('lat'), $request->input('lng'), null));
    }

    public function status(Request $request, Delivery $delivery)
    {
        $this->own($request, $delivery);
        $data = $request->validate([
            'status' => ['required', Rule::in(['acknowledged', 'preparing', 'picked_up', 'on_the_way'])],
            'lat' => ['nullable', 'numeric'], 'lng' => ['nullable', 'numeric'],
            'note' => ['nullable', 'string', 'max:300'],
        ]);

        return $this->ok($this->service->driverUpdate($delivery, $this->driver($request), DeliveryStatus::from($data['status']), $data['lat'] ?? null, $data['lng'] ?? null, $data['note'] ?? null));
    }

    public function complete(Request $request, Delivery $delivery)
    {
        $this->own($request, $delivery);
        $data = $request->validate([
            'code' => ['nullable', 'digits:6'],
            'proof_photo' => ['nullable', 'image', 'max:8192'],
            'notes' => ['nullable', 'string', 'max:500'],
            'cash_collected' => ['nullable', 'integer', 'min:0'],
        ]);
        $path = $request->file('proof_photo')?->store("stores/{$delivery->store_id}/deliveries/{$delivery->id}");

        return $this->ok($this->service->complete($delivery, $this->driver($request), $data['code'] ?? null, $path, $data['notes'] ?? null, $data['cash_collected'] ?? null));
    }

    public function fail(Request $request, Delivery $delivery)
    {
        $this->own($request, $delivery);
        $data = $request->validate([
            'reason' => ['required', Rule::in(['customer_unreachable', 'wrong_address', 'refused', 'vehicle_issue', 'other'])],
            'note' => ['nullable', 'string', 'max:500'],
        ]);

        return $this->ok($this->service->fail($delivery, $this->driver($request), $data['reason'], $data['note'] ?? null));
    }

    public function location(Request $request)
    {
        $data = $request->validate([
            'lat' => ['required', 'numeric', 'between:-90,90'], 'lng' => ['required', 'numeric', 'between:-180,180'],
            'speed' => ['nullable', 'numeric', 'min:0'], 'heading' => ['nullable', 'integer', 'between:0,359'],
        ]);
        $this->service->recordLocation($this->driver($request), $data['lat'], $data['lng'], $data['speed'] ?? null, $data['heading'] ?? null);

        return $this->ok(['recorded' => true, 'next_in' => config('rabbish.location_ping_seconds')]);
    }

    private function driver(Request $request): Driver
    {
        return Driver::with('user')->where('user_id', $request->user()->id)->firstOrFail();
    }

    private function own(Request $request, Delivery $delivery): void
    {
        abort_unless($delivery->driver_id === $this->driver($request)->id, 404);
    }
}
