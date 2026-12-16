<?php

namespace App\Services;

use App\Enums\UserType;
use App\Exceptions\DomainRuleException;
use App\Models\AccountApplication;
use App\Models\PlatformSetting;
use App\Models\Driver;
use App\Models\Store;
use App\Models\SubscriptionPlan;
use App\Models\User;
use App\Services\Google\GoogleIdentity;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Google sign-up → phone code → (store owners & drivers) application → admin review → account + subscription.
 */
class OnboardingService
{
    public function __construct(
        private readonly Notifier $notifier,
        private readonly SubscriptionService $subscriptions,
        private readonly OtpService $otp,
    ) {}

    public function findOrCreateFromGoogle(GoogleIdentity $g, UserType $type): User
    {
        return DB::transaction(function () use ($g, $type) {
            $user = User::where('type', $type)->where('google_id', $g->id)->first();
            if (! $user && $g->email) {
                // An account the store/admin created with this e-mail: Google has verified the address, so link it.
                $user = User::where('type', $type)->where('email', $g->email)->whereNull('google_id')->first();
                $user?->update(['google_id' => $g->id]);
            }

            return $user ?? User::create([
                'type' => $type,
                'google_id' => $g->id,
                // Leave the address empty if another account of the same app already holds it.
                'email' => $g->email && ! User::where('type', $type)->where('email', $g->email)->exists() ? $g->email : null,
                'name' => Str::limit($g->name, 80, ''),
                'avatar_path' => $g->avatar,
                'locale' => app()->getLocale(),
            ]);
        });
    }

    /** Throws when the number belongs to another account that this user may not take over. */
    public function assertPhoneAvailable(User $user, string $phone): void
    {
        $other = $this->accountWithPhone($user, $phone);
        if ($other && ! $this->mergeable($other)) {
            throw new DomainRuleException(
                __($other->password ? 'account.phone_has_password' : 'account.phone_taken'), 'phone_taken', 422);
        }
    }

    /**
     * Saves the phone after its code was verified. If the number already belongs to an older customer account that
     * signed in by phone only, that account (orders, garage, addresses) is kept and Google is attached to it.
     */
    public function confirmPhone(User $user, string $phone): User
    {
        return DB::transaction(function () use ($user, $phone) {
            $this->assertPhoneAvailable($user, $phone);
            $verified = ['phone' => $phone, 'phone_verified_at' => $this->otp->provesPhone() ? now() : null];

            $older = $this->accountWithPhone($user, $phone);
            if (! $older) {
                $user->update($verified);

                return $user;
            }

            $google = $user->only(['google_id', 'email', 'avatar_path']);
            $user->tokens()->delete();
            $user->delete();
            $older->update(['google_id' => $google['google_id'], 'email' => $older->email ?? $google['email'],
                'avatar_path' => $older->avatar_path ?? $google['avatar_path']] + $verified);

            return $older;
        });
    }

    private function accountWithPhone(User $user, string $phone): ?User
    {
        return User::where('type', $user->type)->where('phone', $phone)->whereKeyNot($user->id)->first();
    }

    private function mergeable(User $other): bool
    {
        return $other->type === UserType::Customer && ! $other->google_id && $other->status === 'active' && $this->otp->provesPhone();
    }

    public function submit(User $user, array $data, array $documents, ?int $planId): AccountApplication
    {
        $kind = $user->type === UserType::StoreStaff ? 'store' : 'driver';

        $app = DB::transaction(function () use ($user, $data, $documents, $planId, $kind) {
            User::whereKey($user->id)->lockForUpdate()->first(); // two taps must not create two applications
            if ($user->applications()->open()->exists()) {
                throw new DomainRuleException(__('account.already_applied'), 'already_applied');
            }

            return $user->applications()->create(['kind' => $kind, 'data' => $data, 'documents' => $documents, 'plan_id' => $planId]);
        });

        $title = $kind === 'store' ? 'طلب انضمام محل جديد' : 'طلب انضمام سائق جديد';
        $this->notifier->toUsers(User::where('type', UserType::Admin)->where('status', 'active')->get(), 'application.new',
            // Isolated left-to-right, otherwise the + jumps to the end inside Arabic text.
            $title, ($data['name_ar'] ?? $user->name)." — \u{2066}{$user->phone}\u{2069}", ['application_id' => $app->id]);

        return $app;
    }

    public function markContacted(AccountApplication $app, ?string $note, User $by): AccountApplication
    {
        $this->assertOpen($app);
        $first = $app->status === 'pending';
        $app->update(['status' => 'contacted', 'contacted_at' => now(), 'admin_note' => $note ?? $app->admin_note, 'reviewed_by' => $by->id]);
        if ($first) {
            $this->notifier->toUsers($app->user, 'application.contacted', 'طلبك قيد المراجعة',
                'تواصلت معك إدارة رابش، وسيتم تفعيل حسابك بعد تحديد الاشتراك.', ['application_id' => $app->id]);
        }

        return $app;
    }

    /**
     * Creates the store (or driver record) and starts the subscription in one transaction.
     *
     * @param  array{amount_paid?:int|null, payment_method?:string|null, payment_reference?:string|null, note?:string|null}  $payment
     */
    public function approve(AccountApplication $application, SubscriptionPlan $plan, array $payment, ?Store $store, User $by, ?int $commissionBp = null): AccountApplication
    {
        $app = DB::transaction(function () use ($application, $plan, $payment, $store, $by, $commissionBp) {
            $app = AccountApplication::with('user')->lockForUpdate()->findOrFail($application->id);
            $this->assertOpen($app);

            $subject = $app->kind === 'store' ? $this->createStore($app, $commissionBp) : $this->createDriver($app, $store);
            $this->subscriptions->grant($subject, $plan, $payment, $by);

            $app->update([
                'status' => 'approved', 'plan_id' => $plan->id, 'reviewed_at' => now(), 'reviewed_by' => $by->id,
                'store_id' => $subject instanceof Store ? $subject->id : $store->id,
            ]);

            return $app;
        });

        $this->notifier->toUsers($app->user, 'application.approved', 'تم تفعيل حسابك 🎉',
            $app->kind === 'store' ? 'أهلاً بك في رابش. يمكنك الآن إضافة قطعك واستقبال الطلبات.' : 'أهلاً بك في رابش. يمكنك الآن بدء الدوام واستلام المهام.',
            ['application_id' => $app->id]);

        return $app->fresh(['user', 'plan', 'store', 'reviewer:id,name']);
    }

    public function reject(AccountApplication $app, string $reason, User $by): AccountApplication
    {
        $this->assertOpen($app);
        $app->update(['status' => 'rejected', 'rejection_reason' => $reason, 'reviewed_at' => now(), 'reviewed_by' => $by->id]);
        $this->notifier->toUsers($app->user, 'application.rejected', 'لم يُقبل طلبك', $reason, ['application_id' => $app->id]);

        return $app;
    }

    private function createStore(AccountApplication $app, ?int $commissionBp): Store
    {
        $d = $app->data;
        $store = Store::create([
            'owner_user_id' => $app->user_id,
            'name_ar' => $d['name_ar'], 'name_en' => $d['name_en'] ?: $d['name_ar'],
            'slug' => (Str::slug($d['name_en'] ?? '') ?: 'store').'-'.Str::lower(Str::random(6)),
            'phone' => $app->user->phone, 'city' => $d['city'], 'address' => $d['address'] ?? null,
            'lat' => $d['lat'], 'lng' => $d['lng'], 'commercial_reg_no' => $d['commercial_reg_no'] ?? null,
            'status' => 'active', 'approved_at' => now(),
            'commission_rate_bp' => $commissionBp ?? (int) PlatformSetting::get('commission.default_bp', config('rabbish.defaults.commission_rate_bp')),
        ]);
        $store->staff()->create(['user_id' => $app->user_id, 'role' => 'owner']);

        return $store;
    }

    /** A driver always works for one store, so the admin picks it (the applicant may have suggested one). */
    private function createDriver(AccountApplication $app, ?Store $store): Driver
    {
        if (! $store || ! $store->isActive()) {
            throw new DomainRuleException(__('account.driver_needs_store'), 'driver_needs_store', 422);
        }
        $this->subscriptions->assertCanAddDriver($store);
        $d = $app->data;
        $driver = $store->drivers()->create([
            'user_id' => $app->user_id, 'license_no' => $d['license_no'], 'license_expiry' => $d['license_expiry'] ?? null,
        ]);

        // A driver bringing their own vehicle: register it with the store's fleet and bind it.
        if (! empty($d['plate_no'])) {
            $vehicle = $store->vehicles()->firstOrCreate(['plate_no' => $d['plate_no']], [
                'type' => $d['vehicle_type'] ?? 'car', 'make' => $d['vehicle_make'] ?? '—', 'model' => $d['vehicle_model'] ?? '—',
            ]);
            if ($vehicle->wasRecentlyCreated) {
                $driver->update(['current_vehicle_id' => $vehicle->id]);
            }
        }

        return $driver;
    }

    private function assertOpen(AccountApplication $app): void
    {
        if (! $app->isOpen()) {
            throw new DomainRuleException(__('account.already_reviewed'), 'already_reviewed');
        }
    }
}
