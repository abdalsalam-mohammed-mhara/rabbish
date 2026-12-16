<?php

namespace App\Services\Google;

use App\Exceptions\DomainRuleException;
use Firebase\JWT\JWK;
use Firebase\JWT\JWT;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Verifies the ID token produced by "Sign in with Google" on the device:
 * RS256 signature against Google's published keys, issuer, expiry, and audience = one of OUR client ids.
 */
class GoogleTokenVerifier
{
    private const CERTS = 'https://www.googleapis.com/oauth2/v3/certs';

    private const ISSUERS = ['accounts.google.com', 'https://accounts.google.com'];

    public function verify(string $idToken): GoogleIdentity
    {
        $audiences = config('services.google.client_ids', []);
        if ($audiences === []) {
            throw new DomainRuleException(__('account.google_not_configured'), 'google_not_configured', 503);
        }

        $claims = $this->decode($idToken);

        if (! in_array($claims->iss ?? null, self::ISSUERS, true)
            || ! in_array($claims->aud ?? null, $audiences, true)
            || empty($claims->sub)) {
            throw $this->invalid();
        }

        // Only a verified address may ever be used to recognise an account.
        $email = ($claims->email_verified ?? false) && ! empty($claims->email) ? strtolower($claims->email) : null;

        return new GoogleIdentity((string) $claims->sub, $email, trim($claims->name ?? '') ?: 'مستخدم رابش', $claims->picture ?? null);
    }

    private function decode(string $idToken): object
    {
        JWT::$leeway = 60;
        try {
            return JWT::decode($idToken, JWK::parseKeySet($this->keys(), 'RS256'));
        } catch (Throwable) {
            // Google rotates its keys: retry once with a fresh copy before rejecting.
            try {
                return JWT::decode($idToken, JWK::parseKeySet($this->keys(refresh: true), 'RS256'));
            } catch (Throwable) {
                throw $this->invalid();
            }
        }
    }

    private function keys(bool $refresh = false): array
    {
        // At most one forced refresh per minute, so junk tokens cannot make us hammer Google.
        if ($refresh && Cache::add('google.certs.refreshed', 1, 60)) {
            Cache::forget('google.certs');
        }

        return Cache::remember('google.certs', 3600, fn () => Http::timeout(8)->retry(2, 200)->get(self::CERTS)->throw()->json());
    }

    private function invalid(): DomainRuleException
    {
        return new DomainRuleException(__('account.google_invalid'), 'google_invalid', 401);
    }
}
