<?php

namespace App\Services\Push;

use Kreait\Firebase\Contract\Messaging;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;

/** Firebase Cloud Messaging via kreait/laravel-firebase. */
class FcmPushGateway implements PushGateway
{
    public function __construct(private readonly Messaging $messaging) {}

    public function send(array $tokens, string $title, string $body, array $data = []): void
    {
        if ($tokens === []) {
            return;
        }

        $message = CloudMessage::new()
            ->withNotification(Notification::create($title, $body))
            ->withData(array_map('strval', $data))
            ->withAndroidConfig(['priority' => 'high', 'notification' => ['channel_id' => 'rabbish_default', 'sound' => 'default']])
            ->withApnsConfig(['headers' => ['apns-priority' => '10'], 'payload' => ['aps' => ['sound' => 'default']]]);

        $report = $this->messaging->sendMulticast($message, $tokens);

        // Prune dead tokens so we stop sending to uninstalled apps.
        $invalid = array_merge($report->unknownTokens(), $report->invalidTokens());
        if ($invalid !== []) {
            \App\Models\DeviceToken::whereIn('token', $invalid)->delete();
        }
    }
}
