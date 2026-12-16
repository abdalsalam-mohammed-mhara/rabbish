<?php

namespace App\Services;

use App\Jobs\SendPushNotification;
use App\Models\Driver;
use App\Models\StoreStaff;
use App\Models\User;
use App\Models\UserNotification;
use Throwable;

/**
 * Writes an in-app inbox entry and queues an FCM push for each recipient.
 */
class Notifier
{
    /** @param iterable<User>|User $users */
    public function toUsers(iterable|User $users, string $type, string $title, string $body, array $data = []): void
    {
        $users = $users instanceof User ? [$users] : $users;

        foreach ($users as $user) {
            UserNotification::create([
                'user_id' => $user->id,
                'type' => $type,
                'title' => $title,
                'body' => $body,
                'data' => $data,
            ]);
            try {
                SendPushNotification::dispatch($user->id, $title, $body, $data + ['type' => $type]);
            } catch (Throwable $e) {
                report($e); // a push outage must never fail an order (matters with QUEUE_CONNECTION=sync)
            }
        }
    }

    /** Notify staff of a store that hold a given permission (e.g. orders.manage). */
    public function toStore(int $storeId, string $permission, string $type, string $title, string $body, array $data = []): void
    {
        $users = StoreStaff::withoutGlobalScopes()
            ->where('store_id', $storeId)
            ->with('user')
            ->get()
            ->pluck('user')
            ->filter(fn (User $u) => $u->status === 'active' && $u->hasStorePermission($permission));

        $this->toUsers($users, $type, $title, $body, $data);
    }

    public function toDriver(Driver $driver, string $type, string $title, string $body, array $data = []): void
    {
        $this->toUsers($driver->user, $type, $title, $body, $data);
    }
}
