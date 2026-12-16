<?php

namespace App\Models\Concerns;

use App\Models\Subscription;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Relations\HasMany;

/** Shared by Store and Driver. `subscription_ends_at` NULL means the account is not subscription-managed. */
trait HasSubscription
{
    public function subscriptions(): HasMany
    {
        return $this->hasMany(Subscription::class);
    }

    /** The period covering today (or the last one, once it ended), with its plan. */
    public function currentSubscription(): ?Subscription
    {
        return $this->subscriptions()->with('plan')->where('status', '!=', 'cancelled')
            ->orderByRaw('CASE WHEN starts_at <= ? THEN 0 ELSE 1 END', [now()])->latest('starts_at')->first();
    }

    /** Still inside the paid period or the short grace window after it. */
    public function subscriptionValid(): bool
    {
        return $this->subscription_ends_at === null
            || $this->subscription_ends_at->copy()->addDays(config('rabbish.subscription.grace_days'))->isFuture();
    }

    public function scopeSubscribed(Builder $q): Builder
    {
        $col = $q->getModel()->getTable().'.subscription_ends_at';

        return $q->where(fn ($w) => $w->whereNull($col)->orWhere($col, '>', now()->subDays(config('rabbish.subscription.grace_days'))));
    }
}
