<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\Driver;
use App\Models\FleetVehicle;
use App\Models\Order;
use App\Models\Part;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DashboardController extends Controller
{
    public function __invoke(Request $request)
    {
        // All queries below are automatically scoped to the caller's store.
        $today = now()->startOfDay();
        $sold = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];

        $byStatus = Order::select('status', DB::raw('count(*) as c'))->groupBy('status')->pluck('c', 'status');

        $revenue7d = Order::whereIn('status', $sold)->where('placed_at', '>=', now()->subDays(6)->startOfDay())
            ->selectRaw('DATE(placed_at) as day, SUM(subtotal) as revenue, COUNT(*) as orders')
            ->groupBy('day')->orderBy('day')->get();

        $can = fn (string $p) => $request->user()->hasStorePermission($p);

        return $this->ok([
            'today' => [
                'sales' => (int) Order::whereIn('status', $sold)->where('placed_at', '>=', $today)->sum('subtotal'),
                'orders' => Order::where('placed_at', '>=', $today)->count(),
            ],
            'orders' => [
                'total' => $byStatus->sum(),
                'pending' => (int) ($byStatus['pending'] ?? 0),
                'in_progress' => (int) collect(['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery'])->sum(fn ($s) => $byStatus[$s] ?? 0),
                'completed' => (int) (($byStatus['completed'] ?? 0) + ($byStatus['delivered'] ?? 0)),
                'cancelled' => (int) (($byStatus['cancelled'] ?? 0) + ($byStatus['rejected'] ?? 0)),
            ],
            'revenue_7d' => $can('finance.view') ? $revenue7d : null,
            'inventory' => [
                'active_parts' => Part::where('status', 'active')->count(),
                'low_stock' => Part::where('status', 'active')->whereRaw('quantity_on_hand - quantity_reserved <= low_stock_threshold')
                    ->limit(10)->get(['id', 'title_ar', 'title_en', 'quantity_on_hand', 'quantity_reserved', 'low_stock_threshold']),
            ],
            'fleet' => $can('fleet.view') ? [
                'vehicles' => FleetVehicle::select('status', DB::raw('count(*) as c'))->groupBy('status')->pluck('c', 'status'),
                'drivers' => Driver::select('status', DB::raw('count(*) as c'))->groupBy('status')->pluck('c', 'status'),
            ] : null,
            'deliveries' => $can('fleet.view') ? [
                'active' => Delivery::whereIn('status', ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way'])->count(),
                'delivered_today' => Delivery::where('status', 'delivered')->where('delivered_at', '>=', $today)->count(),
                'failed_today' => Delivery::where('status', 'failed')->where('failed_at', '>=', $today)->count(),
                'avg_minutes' => (int) Delivery::where('status', 'delivered')->where('delivered_at', '>=', now()->subDays(30))
                    ->selectRaw('AVG('.\App\Support\Sql::minutesBetween('assigned_at', 'delivered_at').') as m')->value('m'),
            ] : null,
        ]);
    }
}
