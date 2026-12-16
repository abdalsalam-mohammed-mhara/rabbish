<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\Driver;
use App\Models\FleetVehicle;
use App\Models\Order;
use App\Models\Part;
use App\Models\Store;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class OverviewController extends Controller
{
    private const SOLD = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];

    public function __invoke()
    {
        $last30 = now()->subDays(29)->startOfDay();
        $prev30 = now()->subDays(59)->startOfDay();

        return $this->ok([
            'totals' => [
                'stores' => Store::count(),
                'applications_open' => \App\Models\AccountApplication::open()->count(),
                'stores_pending' => Store::where('status', 'pending')->count(),
                'customers' => User::where('type', 'customer')->count(),
                'drivers' => Driver::count(),
                'vehicles' => FleetVehicle::count(),
                'parts' => Part::where('status', 'active')->count(),
                'orders' => Order::count(),
                'revenue' => (int) Order::whereIn('status', self::SOLD)->sum('subtotal'),
                'commission' => (int) Order::whereIn('status', self::SOLD)->sum('commission_amount'),
                'active_deliveries' => Delivery::whereIn('status', ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way'])->count(),
                'revenue_30d' => (int) Order::whereIn('status', self::SOLD)->where('placed_at', '>=', $last30)->sum('subtotal'),
                'revenue_prev_30d' => (int) Order::whereIn('status', self::SOLD)->whereBetween('placed_at', [$prev30, $last30])->sum('subtotal'),
                'orders_30d' => Order::where('placed_at', '>=', $last30)->count(),
                'orders_prev_30d' => Order::whereBetween('placed_at', [$prev30, $last30])->count(),
            ],
            'daily' => Order::where('placed_at', '>=', $last30)
                ->selectRaw("DATE(placed_at) as day, COUNT(*) as orders, SUM(CASE WHEN status IN ('".implode("','", self::SOLD)."') THEN subtotal ELSE 0 END) as revenue")
                ->groupBy('day')->orderBy('day')->get(),
            'orders_by_status' => Order::select('status', DB::raw('count(*) as c'))->groupBy('status')->pluck('c', 'status'),
            'top_stores' => Store::withSum(['orders as revenue' => fn ($q) => $q->whereIn('status', self::SOLD)->where('placed_at', '>=', $last30)], 'subtotal')
                ->withCount(['orders' => fn ($q) => $q->where('placed_at', '>=', $last30)])
                ->orderByDesc('revenue')->limit(5)->get(['id', 'name_ar', 'name_en', 'city']),
            'recent_orders' => Order::with('store:id,name_ar,name_en', 'customer:id,name')->latest('placed_at')->limit(8)->get(),
        ]);
    }
}
