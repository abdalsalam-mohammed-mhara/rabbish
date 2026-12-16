<?php

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Services\OrderWorkflow;
use Illuminate\Support\Facades\Schedule;

// Release stock held by pending orders the store never answered.
Schedule::call(fn (OrderWorkflow $wf) => $wf->expireStaleReservations())->everyMinute()->name('expire-reservations')->withoutOverlapping();

// Auto-complete delivered orders after the dispute window.
Schedule::call(function (OrderWorkflow $wf) {
    Order::withoutGlobalScopes()->where('status', OrderStatus::Delivered)
        ->where('delivered_at', '<', now()->subHours(config('rabbish.auto_complete_hours')))
        ->each(fn (Order $o) => $wf->complete($o, $o->customer));
})->hourly()->name('auto-complete-orders');

// Expire finished subscriptions and remind owners/drivers before they end.
Schedule::call(fn (App\Services\SubscriptionService $s) => $s->runDaily())->dailyAt('09:00')->timezone('Africa/Tripoli')->name('subscriptions-daily');

// Keep location history bounded.
Schedule::call(fn () => App\Models\LocationPing::withoutGlobalScopes()
    ->where('recorded_at', '<', now()->subDays(90))->delete())->daily()->name('prune-location-pings');
