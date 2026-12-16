<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Order;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function index(Request $request)
    {
        $f = $request->validate([
            'store_id' => ['nullable', 'integer'], 'customer_id' => ['nullable', 'integer'], 'driver_id' => ['nullable', 'integer'],
            'status' => ['nullable', 'string'], 'from' => ['nullable', 'date'], 'to' => ['nullable', 'date'], 'q' => ['nullable', 'string'],
        ]);

        $q = Order::with(['store:id,name_ar,name_en', 'customer:id,name,phone', 'delivery.driver.user:id,name'])
            ->when($f['store_id'] ?? null, fn ($q, $v) => $q->where('store_id', $v))
            ->when($f['customer_id'] ?? null, fn ($q, $v) => $q->where('customer_id', $v))
            ->when($f['driver_id'] ?? null, fn ($q, $v) => $q->whereHas('delivery', fn ($d) => $d->where('driver_id', $v)))
            ->when($f['status'] ?? null, fn ($q, $v) => $q->whereIn('status', explode(',', $v)))
            ->when($f['from'] ?? null, fn ($q, $v) => $q->where('placed_at', '>=', $v))
            ->when($f['to'] ?? null, fn ($q, $v) => $q->where('placed_at', '<=', now()->parse($v)->endOfDay()))
            ->when($f['q'] ?? null, fn ($q, $v) => $q->where('number', 'like', "%$v%"))
            ->latest('placed_at');

        return $this->ok($q->paginate($this->perPage()));
    }

    public function show(int $id)
    {
        return $this->ok(Order::with(['store', 'customer:id,name,phone', 'items', 'history', 'delivery.driver.user:id,name,phone', 'delivery.vehicle', 'delivery.events', 'payments'])->findOrFail($id));
    }
}
