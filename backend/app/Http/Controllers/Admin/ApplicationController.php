<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AccountApplication;
use App\Models\Store;
use App\Models\SubscriptionPlan;
use App\Services\OnboardingService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/** Review queue: contact the applicant, agree on a plan, then approve or reject. */
class ApplicationController extends Controller
{
    private const WITH = ['user:id,name,phone,email,avatar_path,phone_verified_at,created_at', 'plan', 'store:id,name_ar,name_en', 'reviewer:id,name'];

    public function __construct(private readonly OnboardingService $service) {}

    public function index(Request $request)
    {
        $f = $request->validate([
            'status' => ['nullable', Rule::in(['open', 'pending', 'contacted', 'approved', 'rejected'])],
            'kind' => ['nullable', Rule::in(['store', 'driver'])],
            'q' => ['nullable', 'string', 'max:80'],
        ]);
        $q = AccountApplication::with(self::WITH)
            ->when($f['status'] ?? null, fn ($q, $s) => $s === 'open' ? $q->open() : $q->where('status', $s))
            ->when($f['kind'] ?? null, fn ($q, $k) => $q->where('kind', $k))
            ->when($f['q'] ?? null, fn ($q, $t) => $q->whereHas('user', fn ($u) => $u->where(
                fn ($w) => $w->where('name', 'like', "%$t%")->orWhere('phone', 'like', "%$t%"))))
            ->latest('id');

        return $this->ok($q->paginate($this->perPage()), ['open' => AccountApplication::open()->count()]);
    }

    public function show(AccountApplication $application)
    {
        return $this->ok($application->load(self::WITH));
    }

    public function document(AccountApplication $application, int $index)
    {
        $doc = ($application->documents ?? [])[$index] ?? abort(404);
        $disk = Storage::disk(config('rabbish.private_disk'));
        abort_unless($disk->exists($doc['path']), 404);

        return $disk->response($doc['path'], null, ['Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff']);
    }

    public function contacted(Request $request, AccountApplication $application)
    {
        $data = $request->validate(['note' => ['nullable', 'string', 'max:2000']]);

        return $this->ok($this->service->markContacted($application, $data['note'] ?? null, $request->user())->load(self::WITH));
    }

    public function approve(Request $request, AccountApplication $application)
    {
        $data = $request->validate([
            'plan_id' => ['required', 'exists:subscription_plans,id'],
            'store_id' => [Rule::requiredIf($application->kind === 'driver'), 'nullable', 'exists:stores,id'],
            'commission_rate_bp' => ['nullable', 'integer', 'between:0,5000'],
        ] + SubscriptionController::paymentRules());

        return $this->ok($this->service->approve(
            $application,
            SubscriptionPlan::findOrFail($data['plan_id']),
            collect($data)->only(['amount_paid', 'payment_method', 'payment_reference', 'note'])->all(),
            isset($data['store_id']) ? Store::findOrFail($data['store_id']) : null,
            $request->user(),
            $data['commission_rate_bp'] ?? null,
        )->load(self::WITH));
    }

    public function reject(Request $request, AccountApplication $application)
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return $this->ok($this->service->reject($application, $data['reason'], $request->user())->load(self::WITH));
    }
}
