<?php

namespace App\Services;

use App\Enums\UserType;
use App\Exceptions\DomainRuleException;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Facades\DB;

/**
 * In-app account deletion (required by Google Play and the App Store).
 * Orders are kept for the store's books, but the person behind them is anonymised.
 */
class AccountDeletionService
{
    private const FINISHED = ['completed', 'cancelled', 'rejected', 'returned', 'delivered'];

    public function __construct(private readonly Notifier $notifier) {}

    /** @return array{deleted: bool, requested: bool} */
    public function delete(User $user): array
    {
        // An owner leaving affects staff, stock and open orders, so the platform closes the store with them.
        if ($user->type === UserType::Admin || $user->staff?->role === 'owner') {
            $this->notifier->toUsers(User::where('type', UserType::Admin)->whereKeyNot($user->id)->get(), 'account.deletion_requested',
                'طلب حذف حساب', "{$user->name} — {$user->phone}", ['user_id' => $user->id]);

            return ['deleted' => false, 'requested' => true];
        }

        $busy = match ($user->type) {
            UserType::Customer => Order::withoutGlobalScopes()->where('customer_id', $user->id)->whereNotIn('status', self::FINISHED)->exists(),
            UserType::Driver => (bool) $user->driver?->deliveries()->whereNotIn('status', ['delivered', 'failed', 'cancelled'])->exists(),
            default => false,
        };
        if ($busy) {
            throw new DomainRuleException(__('account.has_active_orders'), 'has_active_orders');
        }

        DB::transaction(function () use ($user) {
            foreach (['tokens', 'deviceTokens', 'inbox', 'applications', 'addresses', 'vehicles'] as $relation) {
                $user->{$relation}()->delete();
            }
            $user->driver?->update(['status' => 'suspended', 'license_no' => null, 'last_lat' => null, 'last_lng' => null, 'current_vehicle_id' => null]);
            Order::withoutGlobalScopes()->where('customer_id', $user->id)->each(
                fn (Order $o) => $o->update(['address' => array_intersect_key($o->address ?? [], array_flip(['city', 'district', 'lat', 'lng']))]));
            $user->forceFill([
                'name' => 'حساب محذوف', 'phone' => null, 'email' => null, 'google_id' => null, 'password' => null,
                'avatar_path' => null, 'phone_verified_at' => null, 'status' => 'suspended',
            ])->save();
        });

        return ['deleted' => true, 'requested' => false];
    }
}
