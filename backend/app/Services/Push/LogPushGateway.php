<?php

namespace App\Services\Push;

use Illuminate\Support\Facades\Log;

/** Development gateway: writes pushes to the log instead of calling FCM. */
class LogPushGateway implements PushGateway
{
    public function send(array $tokens, string $title, string $body, array $data = []): void
    {
        Log::info('[push]', compact('tokens', 'title', 'body', 'data'));
    }
}
