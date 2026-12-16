<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Store;
use Illuminate\Http\Request;

class FinanceController extends Controller
{
    private const SOLD = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];

    public function summary(Request $request)
    {
        [$from, $to] = $this->range($request);
        $base = Order::whereIn('status', self::SOLD)->whereBetween('placed_at', [$from, $to]);

        return $this->ok([
            'range' => compact('from', 'to'),
            'gmv' => (int) (clone $base)->sum('total'),
            'sales' => (int) (clone $base)->sum('subtotal'),
            'delivery_fees' => (int) (clone $base)->sum('delivery_fee'),
            'commission' => (int) (clone $base)->sum('commission_amount'),
            'orders' => (clone $base)->count(),
            'avg_order_value' => (int) (clone $base)->avg('total'),
            'monthly' => (clone $base)->selectRaw(\App\Support\Sql::yearMonth('placed_at').' month, SUM(subtotal) sales, SUM(delivery_fee) delivery, SUM(commission_amount) commission')
                ->groupBy('month')->orderBy('month')->get(),
        ]);
    }

    public function stores(Request $request)
    {
        [$from, $to] = $this->range($request);
        $scope = fn ($q) => $q->whereIn('status', self::SOLD)->whereBetween('placed_at', [$from, $to]);

        return $this->ok(Store::withCount(['orders' => $scope])
            ->withSum(['orders as sales' => $scope], 'subtotal')
            ->withSum(['orders as delivery_fees' => $scope], 'delivery_fee')
            ->withSum(['orders as commission' => $scope], 'commission_amount')
            ->orderByDesc('sales')->get(['id', 'name_ar', 'name_en', 'city', 'commission_rate_bp']));
    }

    private function range(Request $request): array
    {
        return [
            $request->date('from')?->startOfDay() ?? now()->subMonths(5)->startOfMonth(),
            $request->date('to')?->endOfDay() ?? now()->endOfDay(),
        ];
    }
}
