<?php

namespace App\Services;

use App\Exceptions\DomainRuleException;
use App\Mail\VerificationCodeMail;
use App\Models\OtpCode;
use App\Services\Sms\SmsGateway;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * One-time codes. Drivers (OTP_DRIVER):
 *   log  – development: written to the log and returned by the API outside production
 *   sms  – production: sent to the phone through the configured provider
 *   mail – fallback without an SMS contract: sent to the Google e-mail address; does NOT prove phone ownership
 */
class OtpService
{
    public function __construct(private readonly SmsGateway $sms) {}

    /** True when a correct code proves the user holds the phone number. */
    public function provesPhone(): bool
    {
        return config('rabbish.otp.driver') !== 'mail';
    }

    /** @return string|null the plain code in non-production with the log driver, null otherwise */
    public function send(string $phone, string $purpose = 'login', ?string $email = null): ?string
    {
        $driver = config('rabbish.otp.driver');
        if ($driver === 'mail' && ! $email) {
            throw new DomainRuleException(__('account.use_google'), 'use_google', 422);
        }

        $length = config('rabbish.otp.length');
        $code = str_pad((string) random_int(0, 10 ** $length - 1), $length, '0', STR_PAD_LEFT);

        OtpCode::where('phone', $phone)->where('purpose', $purpose)->whereNull('consumed_at')->update(['consumed_at' => now()]);
        $otp = OtpCode::create([
            'phone' => $phone,
            'purpose' => $purpose,
            'code_hash' => Hash::make($code),
            'expires_at' => now()->addMinutes(config('rabbish.otp.ttl_minutes')),
        ]);

        try {
            match ($driver) {
                'sms' => $this->sms->send($phone, __('account.sms_code', ['code' => $code, 'minutes' => config('rabbish.otp.ttl_minutes')])),
                'mail' => Mail::to($email)->send(new VerificationCodeMail($code, config('rabbish.otp.ttl_minutes'))),
                default => app()->isProduction()
                    ? throw new DomainRuleException(__('account.sms_failed'), 'otp_not_configured', 503)
                    : Log::info("[otp] {$phone} → {$code}"),
            };
        } catch (\Throwable $e) {
            $otp->delete();
            throw $e;
        }

        return $driver === 'log' && ! app()->isProduction() ? $code : null;
    }

    public function verify(string $phone, string $code, string $purpose = 'login'): void
    {
        $otp = OtpCode::where('phone', $phone)->where('purpose', $purpose)->whereNull('consumed_at')->latest('id')->first();

        if (! $otp || $otp->expires_at->isPast()) {
            throw new DomainRuleException(__('account.otp_expired'), 'otp_expired', 422);
        }
        if ($otp->attempts >= config('rabbish.otp.max_attempts')) {
            throw new DomainRuleException(__('account.otp_locked'), 'otp_locked', 429);
        }
        // Count the attempt before checking so parallel guesses cannot exceed the limit.
        $otp->increment('attempts');
        if (! Hash::check($code, $otp->code_hash)) {
            throw new DomainRuleException(__('account.otp_invalid'), 'otp_invalid', 422);
        }

        $otp->update(['consumed_at' => now()]);
    }
}
