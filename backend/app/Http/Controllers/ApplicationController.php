<?php

namespace App\Http\Controllers;

use App\Enums\UserType;
use App\Exceptions\DomainRuleException;
use App\Models\PlatformSetting;
use App\Models\SubscriptionPlan;
use App\Services\OnboardingService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

/** The applicant's side: plans to choose from and submitting the join form. Status is part of /auth/me. */
class ApplicationController extends Controller
{
    public function plans(Request $request)
    {
        $data = $request->validate(['audience' => ['required', Rule::in(['store', 'driver'])]]);

        return $this->ok(SubscriptionPlan::where('audience', $data['audience'])->where('is_active', true)->orderBy('sort')->orderBy('price')->get());
    }

    /** Public settings the apps need before and after sign-in. */
    public function appConfig()
    {
        $get = fn (string $k, $d = null) => PlatformSetting::get($k, $d);

        return $this->ok([
            'support_phone' => $get('general.support_phone'),
            'maintenance' => (bool) $get('general.maintenance_mode', false),
            'payment_methods' => $get('payments.methods', ['cash_on_delivery']),
            'returns_ar' => $get('policies.returns_ar'), 'returns_en' => $get('policies.returns_en'),
            'terms_ar' => $get('policies.terms_ar'), 'terms_en' => $get('policies.terms_en'),
            'google_sign_in' => config('services.google.client_ids', []) !== [],
        ]);
    }

    public function store(Request $request, OnboardingService $service)
    {
        $user = $request->user();
        abort_unless(in_array($user->type, [UserType::StoreStaff, UserType::Driver], true), 403);
        $step = $user->onboardingStep();
        if ($step === 'phone') {
            throw new DomainRuleException(__('account.phone_required'), 'phone_required', 403);
        }
        if ($step === 'active') {
            throw new DomainRuleException(__('account.already_active'), 'already_active');
        }

        $isStore = $user->type === UserType::StoreStaff;
        $data = $request->validate(($isStore ? $this->storeRules() : $this->driverRules()) + [
            'applicant_name' => ['required', 'string', 'min:3', 'max:80'],
            'plan_id' => ['nullable', Rule::exists('subscription_plans', 'id')->where('audience', $isStore ? 'store' : 'driver')->where('is_active', true)],
            'note' => ['nullable', 'string', 'max:1000'],
            'documents' => ['nullable', 'array', 'max:5'],
            'documents.*' => ['file', 'mimes:jpg,jpeg,png,webp,pdf', 'max:8192'],
        ]);

        // Identity papers never go to the public disk.
        $disk = config('rabbish.private_disk');
        $docs = collect($request->file('documents', []))->map(fn ($f) => [
            'name' => $f->getClientOriginalName(),
            'path' => $f->store("applications/{$user->id}", $disk),
        ])->all();

        try {
            $app = $service->submit($user, collect($data)->except(['documents', 'plan_id'])->all(), $docs, $data['plan_id'] ?? null);
        } catch (\Throwable $e) {
            Storage::disk($disk)->delete(array_column($docs, 'path'));
            throw $e;
        }
        $user->update(['name' => $data['applicant_name']]);

        return $this->ok($app->load('plan'), status: 201);
    }

    private function storeRules(): array
    {
        return [
            'name_ar' => ['required', 'string', 'min:3', 'max:100'],
            'name_en' => ['nullable', 'string', 'max:100'],
            'city' => ['required', 'string', 'max:60'],
            'address' => ['required', 'string', 'max:255'],
            'lat' => ['required', 'numeric', 'between:19,34'],   // Libya
            'lng' => ['required', 'numeric', 'between:9,26'],
            'commercial_reg_no' => ['nullable', 'string', 'max:40'],
        ];
    }

    private function driverRules(): array
    {
        return [
            'city' => ['required', 'string', 'max:60'],
            'license_no' => ['required', 'string', 'max:30'],
            'license_expiry' => ['required', 'date', 'after:today'],
            'store_id' => ['nullable', Rule::exists('stores', 'id')->where('status', 'active')],
            'vehicle_type' => ['nullable', Rule::in(['motorcycle', 'car', 'pickup', 'van', 'truck'])],
            'vehicle_make' => ['nullable', 'required_with:plate_no', 'string', 'max:40'],
            'vehicle_model' => ['nullable', 'required_with:plate_no', 'string', 'max:40'],
            'plate_no' => ['nullable', 'string', 'max:20'],
        ];
    }
}
