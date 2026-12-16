<?php

namespace App\Http\Controllers\Driver;

use App\Exceptions\DomainRuleException;
use App\Http\Controllers\Controller;
use App\Models\Announcement;
use App\Models\Driver;
use Illuminate\Http\Request;

class DriverController extends Controller
{
    public function dashboard(Request $request)
    {
        $driver = $this->driver($request)->load('vehicle', 'store:id,name_ar,name_en,phone,lat,lng');
        $today = now()->startOfDay();
        $shift = $driver->openShift();
        $minutesToday = $driver->shifts()->where('started_at', '>=', $today)->get()
            ->sum(fn ($s) => $s->started_at->diffInMinutes($s->ended_at ?? now()));

        return $this->ok([
            'driver' => $driver,
            'shift' => $shift,
            'subscription' => $driver->currentSubscription(),
            'worked_minutes_today' => (int) $minutesToday,
            'active' => $driver->deliveries()->whereIn('status', ['assigned', 'acknowledged', 'preparing', 'picked_up', 'on_the_way'])
                ->with('order:id,number,address,total,payment_method')->orderBy('assigned_at')->get(),
            'stats' => [
                'delivered_today' => $driver->deliveries()->where('status', 'delivered')->where('delivered_at', '>=', $today)->count(),
                'failed_today' => $driver->deliveries()->where('status', 'failed')->where('failed_at', '>=', $today)->count(),
                'delivered_total' => $driver->deliveries()->where('status', 'delivered')->count(),
                'cash_on_hand' => (int) \App\Models\Payment::where('collected_by_driver_id', $driver->id)->where('status', 'collected')->sum('amount'),
            ],
        ]);
    }

    public function startShift(Request $request)
    {
        $driver = $this->driver($request);
        abort_if($driver->status === 'suspended', 403);
        if (! $driver->subscriptionValid()) {
            throw new DomainRuleException(__('account.subscription_expired'), 'subscription_expired', 402);
        }
        abort_if($driver->openShift(), 409, 'Shift already started.');
        abort_unless($driver->current_vehicle_id, 422, 'No vehicle assigned. Contact your manager.');

        $shift = $driver->shifts()->create(['store_id' => $driver->store_id, 'fleet_vehicle_id' => $driver->current_vehicle_id, 'started_at' => now()]);
        $driver->update(['status' => 'available']);

        return $this->ok($shift, status: 201);
    }

    public function endShift(Request $request)
    {
        $driver = $this->driver($request);
        abort_if($driver->deliveries()->whereIn('status', ['picked_up', 'on_the_way'])->exists(), 409, 'Finish your active delivery first.');
        $shift = $driver->openShift();
        abort_unless($shift, 409, 'No open shift.');
        $shift->update(['ended_at' => now()]);
        $driver->update(['status' => 'off_duty']);

        return $this->ok($shift);
    }

    public function announcements()
    {
        return $this->ok(Announcement::with('author:id,name')->latest()->limit(30)->get());
    }

    private function driver(Request $request): Driver
    {
        return Driver::where('user_id', $request->user()->id)->firstOrFail();
    }
}
