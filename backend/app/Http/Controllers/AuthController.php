<?php

namespace App\Http\Controllers;

use App\Enums\UserType;
use App\Models\AccountApplication;
use App\Models\DeviceToken;
use App\Models\User;
use App\Services\AccountDeletionService;
use App\Services\Google\GoogleTokenVerifier;
use App\Services\OnboardingService;
use App\Services\OtpService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    private const APPS = ['customer' => UserType::Customer, 'store' => UserType::StoreStaff, 'driver' => UserType::Driver, 'admin' => UserType::Admin];

    public function __construct(private readonly OtpService $otp, private readonly OnboardingService $onboarding) {}

    /** "Sign in with Google" for the three mobile apps. Creates the account on first use. */
    public function google(Request $request, GoogleTokenVerifier $google)
    {
        $data = $request->validate([
            'id_token' => ['required', 'string', 'max:4096'],
            'app' => ['required', Rule::in(['customer', 'store', 'driver'])],
            'device_name' => ['nullable', 'string', 'max:60'],
        ]);
        $user = $this->onboarding->findOrCreateFromGoogle($google->verify($data['id_token']), self::APPS[$data['app']]);

        return $this->signIn($user, $data['device_name'] ?? $data['app'].'-app');
    }

    /** Customer step 1 (phone-only sign-in, kept for people without a Google account). */
    public function requestOtp(Request $request)
    {
        $phone = $this->phone($request);
        $existing = User::where('type', UserType::Customer)->where('phone', $phone)->exists();

        return $this->codeSent($this->otp->send($phone), ['is_new' => ! $existing]);
    }

    /** Customer step 2 → token. Creates the account on first login. */
    public function verifyOtp(Request $request)
    {
        $phone = $this->phone($request);
        $data = $request->validate([
            'code' => ['required', 'digits:'.config('rabbish.otp.length')],
            'name' => ['nullable', 'string', 'max:80'],
            'device_name' => ['nullable', 'string', 'max:60'],
        ]);
        $this->otp->verify($phone, $data['code']);

        $user = User::firstOrCreate(['phone' => $phone, 'type' => UserType::Customer], [
            'name' => $data['name'] ?? 'زبون',
            'locale' => app()->getLocale(),
        ]);
        $user->update(['phone_verified_at' => $user->phone_verified_at ?? now()]);

        return $this->signIn($user, $data['device_name'] ?? 'customer-app');
    }

    /** After Google sign-up (or to change number): send a code to the phone the user typed. */
    public function requestPhone(Request $request)
    {
        $phone = $this->phone($request);
        $user = $request->user();
        $this->onboarding->assertPhoneAvailable($user, $phone);

        return $this->codeSent($this->otp->send($phone, 'phone:'.$user->id, $user->email), [
            'channel' => $this->otp->provesPhone() ? 'sms' : 'email',
        ]);
    }

    /** Confirms the code. The token may change: the number can belong to an older account of the same customer. */
    public function verifyPhone(Request $request)
    {
        $phone = $this->phone($request);
        $data = $request->validate([
            'code' => ['required', 'digits:'.config('rabbish.otp.length')],
            'device_name' => ['nullable', 'string', 'max:60'],
        ]);
        $user = $request->user();
        $this->otp->verify($phone, $data['code'], 'phone:'.$user->id);

        $account = $this->onboarding->confirmPhone($user, $phone);
        if ($account->is($user)) {
            return $this->ok(['token' => null, 'user' => $this->profile($account->fresh())]);
        }

        return $this->signIn($account, $data['device_name'] ?? 'app');
    }

    /** Staff, drivers and admins: password login. `app` pins the token to one client. */
    public function login(Request $request)
    {
        $data = $request->validate([
            'login' => ['required', 'string', 'max:190'],          // phone or email
            'password' => ['required', 'string'],
            'app' => ['required', Rule::in(['store', 'driver', 'admin'])],
            'device_name' => ['nullable', 'string', 'max:60'],
        ]);

        $user = User::where('type', self::APPS[$data['app']])
            ->where(fn ($q) => $q->where('phone', $data['login'])->orWhere('email', $data['login']))->first();

        if (! $user || ! $user->password || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['login' => __('account.login_failed')]);
        }

        return $this->signIn($user, $data['device_name'] ?? $data['app'].'-app');
    }

    public function me(Request $request)
    {
        return $this->ok($this->profile($request->user()));
    }

    /** `device_token` stops pushes to this phone as soon as its user signs out. */
    public function logout(Request $request)
    {
        $data = $request->validate(['device_token' => ['nullable', 'string', 'max:512']]);
        if (! empty($data['device_token'])) {
            $request->user()->deviceTokens()->where('token', $data['device_token'])->delete();
        }
        $request->user()->currentAccessToken()?->delete();

        return $this->ok(['logged_out' => true]);
    }

    public function registerDevice(Request $request)
    {
        $data = $request->validate([
            'token' => ['required', 'string', 'max:512'],
            'platform' => ['required', Rule::in(['android', 'ios', 'web'])],
            'app' => ['required', Rule::in(['customer', 'store', 'driver', 'admin'])],
        ]);
        // One phone belongs to whoever is signed in now; never push the previous user's messages to it.
        DeviceToken::where('token', $data['token'])->where('user_id', '!=', $request->user()->id)->delete();
        DeviceToken::updateOrCreate(['user_id' => $request->user()->id, 'token' => $data['token']], $data);

        return $this->ok(['registered' => true]);
    }

    public function deleteAccount(Request $request, AccountDeletionService $service)
    {
        return $this->ok($service->delete($request->user()));
    }

    private function phone(Request $request): string
    {
        return $request->validate(
            ['phone' => ['required', 'string', 'regex:/^\+2189[1-5]\d{7}$/']],   // Libyan mobile, E.164
            ['phone.*' => __('account.phone_invalid')],
        )['phone'];
    }

    private function codeSent(?string $devCode, array $extra)
    {
        return $this->ok(['sent' => true, 'ttl' => config('rabbish.otp.ttl_minutes') * 60, 'length' => config('rabbish.otp.length')]
            + $extra + ($devCode ? ['dev_code' => $devCode] : []));
    }

    private function signIn(User $user, string $device)
    {
        abort_if($user->status === 'suspended', 403, __('account.suspended'));
        $user->forceFill(['last_login_at' => now()])->save();
        $token = $user->createToken($device, ['actor:'.$user->type->value])->plainTextToken;

        return $this->ok(['token' => $token, 'user' => $this->profile($user)]);
    }

    private function profile(User $user): array
    {
        $user->loadMissing('staff.store', 'driver.store', 'driver.vehicle');
        $store = $user->staff?->store ?? $user->driver?->store;
        $subject = $user->staff?->role === 'owner' ? $store : $user->driver;
        $sub = $subject?->currentSubscription();
        $step = $user->onboardingStep();

        return [
            'id' => $user->id,
            'name' => $user->name,
            'phone' => $user->phone,
            'email' => $user->email,
            'avatar' => $user->avatar_path,
            'google_linked' => $user->google_id !== null,
            'type' => $user->type->value,
            'locale' => $user->locale,
            'onboarding' => $step,
            'application' => in_array($step, ['pending', 'rejected'], true)
                ? AccountApplication::with('plan')->where('user_id', $user->id)->latest('id')->first()?->makeHidden('admin_note') : null,
            'store' => $store?->only(['id', 'name_ar', 'name_en', 'status', 'phone', 'city', 'address', 'lat', 'lng', 'requires_delivery_photo']),
            'role' => $user->staff?->role,
            'permissions' => $user->storePermissions(),
            'subscription' => $subject?->subscription_ends_at ? [
                'plan' => $sub?->plan?->only(['id', 'name_ar', 'name_en', 'max_parts', 'max_drivers']),
                'ends_at' => $subject->subscription_ends_at,
                'valid' => $subject->subscriptionValid(),
            ] : null,
            'driver' => $user->driver ? ['id' => $user->driver->id, 'status' => $user->driver->status, 'vehicle' => $user->driver->vehicle] : null,
        ];
    }
}
