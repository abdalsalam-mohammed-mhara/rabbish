<?php

namespace App\Services\Sms;

use App\Exceptions\DomainRuleException;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Works with any SMS/WhatsApp provider that accepts a JSON POST with a bearer token.
 * Field names are configurable (config/services.php → sms) so switching provider needs no code change.
 */
class HttpSmsGateway implements SmsGateway
{
    public function send(string $phone, string $message): void
    {
        $c = config('services.sms');
        $payload = array_filter([
            $c['to_field'] => $c['strip_plus'] ? ltrim($phone, '+') : $phone,
            $c['message_field'] => $message,
            $c['sender_field'] => $c['sender'],
        ], fn ($v) => $v !== null && $v !== '');

        $res = Http::timeout(12)->acceptJson()
            ->when($c['token'], fn ($h) => $h->withToken($c['token']))
            ->post($c['url'], $payload);

        if ($res->failed()) {
            // Never log the message body: it contains the code.
            Log::error('[sms] provider rejected the message', ['status' => $res->status()]);
            throw new DomainRuleException(__('account.sms_failed'), 'sms_failed', 503);
        }
    }
}
