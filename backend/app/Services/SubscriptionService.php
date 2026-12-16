<?php

namespace App\Services;

use App\Exceptions\DomainRuleException;
use App\Models\Driver;
use App\Models\Store;
use App\Models\Subscription;
use App\Models\SubscriptionPlan;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class SubscriptionService
{
    public function __construct(private readonly Notifier $notifier) {}

    /**
     * Grants or renews a plan. A renewal before expiry starts when the current period ends, so no paid day is lost.
     *
     * @param  array{amount_paid?:int|null, payment_method?:string|null, payment_reference?:string|null, note?:string|null}  $payment
     */
    public function grant(Store|Driver $subject, SubscriptionPlan $plan, array $payment, User $by): Subscription
    {
        $audience = $subject instanceof Store ? 'store' : 'driver';
        if ($plan->audience !== $audience) {
            throw new DomainRuleException(__('account.plan_mismatch'), 'plan_mismatch', 422);
        }

        return DB::transaction(function () use ($subject, $plan, $payment, $by, $audience) {
            $locked = $subject->newQueryWithoutScopes()->lockForUpdate()->findOrFail($subject->id);
            $start = $locked->subscription_ends_at?->isFuture() ? $locked->subscription_ends_at->copy() : now();
            $end = $start->copy()->addDays($plan->duration_days);
            $method = $payment['payment_method'] ?? 'cash';

            $sub = Subscription::create([
                'plan_id' => $plan->id,
                $audience.'_id' => $subject->id,
                'starts_at' => $start,
                'ends_at' => $end,
                'amount_paid' => $method === 'free' ? 0 : ($payment['amount_paid'] ?? $plan->price),
                'payment_method' => $method,
                'payment_reference' => $payment['payment_reference'] ?? null,
                'note' => $payment['note'] ?? null,
                'created_by' => $by->id,
            ]);
            $locked->update(['subscription_ends_at' => $end]);
            $subject->refresh();

            return $sub->load('plan');
        });
    }

    /** Ends a period now; access falls back to whatever other paid period remains. */
    public function cancel(Subscription $sub): Subscription
    {
        return DB::transaction(function () use ($sub) {
            $sub->update(['status' => 'cancelled']);
            $subject = $sub->store ?? $sub->driver;
            $latest = $subject->subscriptions()->where('status', 'active')->max('ends_at');
            $subject->update(['subscription_ends_at' => $latest ?? now()->subDays(config('rabbish.subscription.grace_days'))]);

            return $sub->fresh('plan');
        });
    }

    /** Daily: mark finished periods and remind owners/drivers 7, 3 and 1 days before access ends. */
    public function runDaily(): void
    {
        Subscription::where('status', 'active')->where('ends_at', '<=', now())->update(['status' => 'expired']);

        $steps = config('rabbish.subscription.reminder_days');
        Subscription::with(['store.owner', 'driver.user'])->where('status', 'active')
            ->whereBetween('ends_at', [now(), now()->addDays(max($steps))])->each(function (Subscription $sub) use ($steps) {
                $subject = $sub->store ?? $sub->driver;
                if (! $subject || $subject->subscription_ends_at?->gt($sub->ends_at)) {
                    return; // already renewed
                }
                $step = collect($steps)->filter(fn ($d) => $sub->days_left <= $d)->min();
                if ($step === null || ($sub->last_reminder_days !== null && $sub->last_reminder_days <= $step)) {
                    return;
                }
                $user = $sub->store?->owner ?? $sub->driver?->user;
                if ($user) {
                    $this->notifier->toUsers($user, 'subscription.expiring', 'اشتراكك يوشك على الانتهاء',
                        "متبقٍ {$sub->days_left} يوم على انتهاء اشتراكك. تواصل مع إدارة رابش للتجديد.", ['subscription_id' => $sub->id]);
                }
                $sub->update(['last_reminder_days' => $step]);
            });
    }

    public function assertCanAddPart(Store $store): void
    {
        $this->assertBelow($store, 'max_parts', fn () => $store->parts()->where('status', '!=', 'archived')->count(), 'account.limit_parts');
    }

    public function assertCanAddDriver(Store $store): void
    {
        $this->assertBelow($store, 'max_drivers', fn () => $store->drivers()->where('status', '!=', 'suspended')->count(), 'account.limit_drivers');
    }

    private function assertBelow(Store $store, string $limit, callable $count, string $message): void
    {
        $max = $store->currentSubscription()?->plan?->{$limit};
        if ($max !== null && $count() >= $max) {
            throw new DomainRuleException(__($message, ['max' => $max]), 'plan_limit', 402);
        }
    }
}
