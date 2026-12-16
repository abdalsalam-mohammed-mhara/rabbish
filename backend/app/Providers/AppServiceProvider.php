<?php

namespace App\Providers;

use App\Services\Push\FcmPushGateway;
use App\Services\Push\LogPushGateway;
use App\Services\Push\PushGateway;
use App\Services\Sms\HttpSmsGateway;
use App\Services\Sms\SmsGateway;
use App\Support\StoreContext;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->scoped(StoreContext::class);

        $this->app->bind(PushGateway::class, fn () => $this->useFcm()
            ? $this->app->make(FcmPushGateway::class)
            : new LogPushGateway);
        $this->app->bind(SmsGateway::class, HttpSmsGateway::class);
    }

    /** PUSH_DRIVER=auto turns real push on as soon as the Firebase service-account file is in place. */
    private function useFcm(): bool
    {
        $driver = config('services.push.driver');
        if ($driver !== 'auto') {
            return $driver === 'fcm';
        }
        $file = config('firebase.projects.app.credentials');

        return ! $this->app->environment('testing') && is_string($file) && $file !== ''
            && (is_file($file) || is_file(base_path($file)));
    }

    public function boot(): void
    {
        Model::preventSilentlyDiscardingAttributes(! $this->app->isProduction());

        // Never let a store scope leak into the next request handled by the same process (Octane, tests).
        \Illuminate\Support\Facades\Event::listen(
            \Illuminate\Foundation\Http\Events\RequestHandled::class,
            fn () => $this->app->make(StoreContext::class)->set(null),
        );

        RateLimiter::for('otp', fn (Request $r) => [
            // Separate buckets for sending and checking, otherwise one resend would eat the attempts.
            Limit::perMinute(5)->by($r->path().'|'.$r->input('phone')),
            Limit::perHour(30)->by('otp-ip|'.$r->ip()),
        ]);
        RateLimiter::for('api', fn (Request $r) => Limit::perMinute(120)->by($r->user()?->id ?: $r->ip()));
        RateLimiter::for('location', fn (Request $r) => Limit::perMinute(12)->by($r->user()?->id));
    }
}
