<?php

namespace App\Http\Controllers\Store;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class FinanceController extends Controller
{
    private const SOLD = ['accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered', 'completed'];

    public function summary(Request $request)
    {
        [$from, $to] = $this->range($request);
        $base = Order::whereIn('status', self::SOLD)->whereBetween('placed_at', [$from, $to]);

        return $this->ok([
            'range' => compact('from', 'to'),
            'orders' => (clone $base)->count(),
            'gross_sales' => (int) (clone $base)->sum('subtotal'),
            'delivery_fees' => (int) (clone $base)->sum('delivery_fee'),
            'commission' => (int) (clone $base)->sum('commission_amount'),
            'net_revenue' => (int) ((clone $base)->sum('subtotal') - (clone $base)->sum('commission_amount') + (clone $base)->sum('delivery_fee')),
            'by_payment_method' => (clone $base)->select('payment_method', DB::raw('SUM(total) as total'), DB::raw('COUNT(*) as orders'))->groupBy('payment_method')->get(),
            'unpaid' => (int) Order::whereIn('status', self::SOLD)->where('payment_status', 'unpaid')->sum('total'),
            'daily' => (clone $base)->selectRaw('DATE(placed_at) as day, SUM(subtotal) as sales, SUM(delivery_fee) as delivery, COUNT(*) as orders')->groupBy('day')->orderBy('day')->get(),
        ]);
    }

    public function payments(Request $request)
    {
        return $this->ok(Payment::with('order:id,number', 'driver.user:id,name')
            ->when($request->query('status'), fn ($q, $s) => $q->where('status', $s))->latest()->paginate($this->perPage()));
    }

    /** Cash held by drivers and not yet handed in to the store. */
    public function cash()
    {
        return $this->ok(Payment::where('method', 'cash_on_delivery')->where('status', 'collected')
            ->select('collected_by_driver_id', DB::raw('SUM(amount) as amount'), DB::raw('COUNT(*) as orders'))
            ->groupBy('collected_by_driver_id')->with('driver.user:id,name')->get());
    }

    public function settle(Payment $payment)
    {
        abort_unless($payment->status === 'collected', 409, 'Only collected cash can be settled.');
        $payment->update(['status' => 'settled', 'settled_at' => now()]);

        return $this->ok($payment);
    }

    /** Driver hands in all the cash they hold (store-scoped: a foreign driver id 404s). */
    public function settleDriver(\App\Models\Driver $driver)
    {
        $count = Payment::where('collected_by_driver_id', $driver->id)->where('status', 'collected')
            ->update(['status' => 'settled', 'settled_at' => now()]);

        return $this->ok(['settled' => $count]);
    }

    private function range(Request $request): array
    {
        $data = $request->validate(['from' => ['nullable', 'date'], 'to' => ['nullable', 'date', 'after_or_equal:from']]);

        return [
            isset($data['from']) ? now()->parse($data['from'])->startOfDay() : now()->subDays(29)->startOfDay(),
            isset($data['to']) ? now()->parse($data['to'])->endOfDay() : now()->endOfDay(),
        ];
    }
}
