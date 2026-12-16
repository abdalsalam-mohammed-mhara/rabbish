<?php

namespace App\Jobs;

use App\Models\DeviceToken;
use App\Models\PlatformSetting;
use App\Services\Push\PushGateway;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;

class SendPushNotification implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    public int $tries = 3;

    public function __construct(
        public readonly int $userId,
        public readonly string $title,
        public readonly string $body,
        public readonly array $data = [],
    ) {}

    public function handle(PushGateway $push): void
    {
        if (! PlatformSetting::get('notifications.push_enabled', true)) {
            return; // the in-app inbox still receives it
        }
        $tokens = DeviceToken::where('user_id', $this->userId)->pluck('token')->all();
        $push->send($tokens, $this->title, $this->body, $this->data);
    }
}
