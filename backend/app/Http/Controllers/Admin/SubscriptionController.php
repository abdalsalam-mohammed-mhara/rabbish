<?php

namespace App\Http\Controllers\Admin;

use App\Exceptions\DomainRuleException;
use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\Store;
use App\Models\Subscription;
use App\Models\SubscriptionPlan;
use App\Services\Notifier;
use App\Services\SubscriptionService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class SubscriptionController extends Controller
{
    public function __construct(private readonly SubscriptionService $service, private readonly Notifier $notifier) {}

    public static function paymentRules(): array
    {
        return [
            'amount_paid' => ['nullable', 'integer', 'min:0', 'max:4000000000'],
            'payment_method' => ['required', Rule::in(['cash', 'bank_transfer', 'wallet', 'free'])],
            'payment_reference' => ['nullable', 'string', 'max:80'],
            'note' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function index(Request $request)
    {
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['active', 'expiring', 'expired', 'cancelled'])],
            'audience' => ['nullable', Rule::in(['store', 'driver'])],
        ]);
        // A period that was already renewed does not need chasing.
        $expiring = fn ($q) => $q->where('subscriptions.status', 'active')->whereBetween('subscriptions.ends_at', [now(), now()->addDays(7)])
            ->whereNotExists(fn ($n) => $n->from('subscriptions as later')->where('later.status', 'active')
                ->whereColumn('later.ends_at', '>', 'subscriptions.ends_at')
                ->where(fn ($w) => $w->whereColumn('later.store_id', 'subscriptions.store_id')->orWhereColumn('later.driver_id', 'subscriptions.driver_id')));
        $q = Subscription::with(['plan', 'store:id,name_ar,name_en,phone,city', 'driver:id,user_id,store_id', 'driver.user:id,name,phone'])
            ->when($f['audience'] ?? null, fn ($q, $a) => $q->whereNotNull($a.'_id'));
        match ($f['status'] ?? null) {
            'expiring' => $expiring($q),
            'active' => $q->where('status', 'active')->where('ends_at', '>', now()),
            'expired' => $q->where(fn ($w) => $w->where('status', 'expired')->orWhere(fn ($x) => $x->where('status', 'active')->where('ends_at', '<=', now()))),
            'cancelled' => $q->where('status', 'cancelled'),
            default => null,
        };

        return $this->ok($q->orderBy('ends_at')->paginate($this->perPage()), [
            'active' => Subscription::where('status', 'active')->where('ends_at', '>', now())->count(),
            'expiring' => $expiring(Subscription::query())->count(),
            'revenue_month' => (int) Subscription::where('created_at', '>=', now()->startOfMonth())->sum('amount_paid'),
        ]);
    }

    /** Renew, or start a subscription for a store/driver that never had one. */
    public function store(Request $request)
    {
        $data = $request->validate([
            'plan_id' => ['required', 'exists:subscription_plans,id'],
            'store_id' => ['required_without:driver_id', 'prohibits:driver_id', 'exists:stores,id'],
            'driver_id' => ['required_without:store_id', 'exists:drivers,id'],
        ] + self::paymentRules());

        $subject = isset($data['store_id']) ? Store::findOrFail($data['store_id']) : Driver::findOrFail($data['driver_id']);
        $sub = $this->service->grant($subject, SubscriptionPlan::findOrFail($data['plan_id']),
            collect($data)->only(['amount_paid', 'payment_method', 'payment_reference', 'note'])->all(), $request->user());

        $user = $subject instanceof Store ? $subject->owner : $subject->user;
        if ($user) {
            $this->notifier->toUsers($user, 'subscription.renewed', 'تم تجديد اشتراكك', 'ساري حتى '.$sub->ends_at->format('Y-m-d'), ['subscription_id' => $sub->id]);
        }

        return $this->ok($sub, status: 201);
    }

    public function cancel(Subscription $subscription)
    {
        abort_unless($subscription->status === 'active', 409);

        return $this->ok($this->service->cancel($subscription));
    }

    public function plans()
    {
        return $this->ok(SubscriptionPlan::orderBy('audience')->orderBy('sort')->orderBy('price')->get());
    }

    public function storePlan(Request $request)
    {
        return $this->ok(SubscriptionPlan::create($this->planData($request))->fresh(), status: 201);
    }

    public function updatePlan(Request $request, SubscriptionPlan $plan)
    {
        $plan->update($this->planData($request, partial: true));

        return $this->ok($plan);
    }

    public function destroyPlan(SubscriptionPlan $plan)
    {
        if (Subscription::where('plan_id', $plan->id)->exists()) {
            throw new DomainRuleException(__('account.plan_in_use'), 'plan_in_use');
        }
        $plan->delete();

        return $this->ok(['deleted' => true]);
    }

    private function planData(Request $request, bool $partial = false): array
    {
        $req = $partial ? 'sometimes' : 'required';

        return $request->validate([
            'name_ar' => [$req, 'string', 'max:80'],
            'name_en' => [$req, 'string', 'max:80'],
            'description_ar' => ['nullable', 'string', 'max:255'],
            'description_en' => ['nullable', 'string', 'max:255'],
            'price' => [$req, 'integer', 'min:0', 'max:4000000000'],
            'duration_days' => [$req, 'integer', 'between:1,1100'],
            'max_parts' => ['nullable', 'integer', 'min:1'],
            'max_drivers' => ['nullable', 'integer', 'min:1'],
            'is_active' => ['sometimes', 'boolean'],
            'sort' => ['sometimes', 'integer', 'between:0,1000'],
        ] + ($partial ? [] : ['audience' => ['required', Rule::in(['store', 'driver'])]]));
    }
}
