<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\OrderWorkflow;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function __construct(private readonly OrderWorkflow $workflow) {}

    public function index(Request $request)
    {
        $q = Order::with(['customer:id,name,phone', 'items:id,order_id,title_ar,title_en,quantity', 'delivery.driver.user:id,name'])
            ->when($request->query('status'), fn ($q, $s) => $q->whereIn('status', explode(',', $s)))
            ->when($request->query('q'), fn ($q, $t) => $q->where('number', 'like', "%$t%"))
            ->latest('placed_at');

        return $this->ok($q->paginate($this->perPage()));
    }

    public function show(Order $order)
    {
        return $this->ok($order->load([
            'customer:id,name,phone', 'items.part:id,sku,quantity_on_hand,quantity_reserved,status',
            'items.part.images', 'history', 'delivery.driver.user:id,name,phone', 'delivery.vehicle', 'delivery.events', 'payments',
        ]));
    }

    public function accept(Request $request, Order $order)
    {
        return $this->ok($this->workflow->accept($order, $request->user()));
    }

    public function reject(Request $request, Order $order)
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:200']]);

        return $this->ok($this->workflow->reject($order, $request->user(), $data['reason']));
    }

    public function prepare(Request $request, Order $order)
    {
        return $this->ok($this->workflow->startPreparing($order, $request->user()));
    }

    public function ready(Request $request, Order $order)
    {
        return $this->ok($this->workflow->markReady($order, $request->user()));
    }

    public function complete(Request $request, Order $order)
    {
        return $this->ok($this->workflow->complete($order, $request->user()));
    }

    public function cancel(Request $request, Order $order)
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:200']]);

        return $this->ok($this->workflow->cancel($order, $request->user(), $data['reason']));
    }
}
