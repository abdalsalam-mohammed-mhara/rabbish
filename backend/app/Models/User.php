<?php

namespace App\Models;

use App\Enums\UserType;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, Notifiable;

    protected $fillable = ['name', 'phone', 'email', 'google_id', 'password', 'type', 'locale', 'status', 'avatar_path', 'phone_verified_at', 'last_login_at'];

    protected $hidden = ['password', 'remember_token', 'google_id'];

    protected function casts(): array
    {
        return [
            'type' => UserType::class,
            'password' => 'hashed',
            'phone_verified_at' => 'datetime',
            'last_login_at' => 'datetime',
        ];
    }

    public function staff(): HasOne
    {
        return $this->hasOne(StoreStaff::class);
    }

    public function driver(): HasOne
    {
        return $this->hasOne(Driver::class);
    }

    public function addresses(): HasMany
    {
        return $this->hasMany(CustomerAddress::class);
    }

    public function vehicles(): HasMany
    {
        return $this->hasMany(CustomerVehicle::class);
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class, 'customer_id');
    }

    public function deviceTokens(): HasMany
    {
        return $this->hasMany(DeviceToken::class);
    }

    public function inbox(): HasMany
    {
        return $this->hasMany(UserNotification::class);
    }

    public function applications(): HasMany
    {
        return $this->hasMany(AccountApplication::class);
    }

    /**
     * What the app must show next:
     * phone → application → pending → active, or rejected (may apply again).
     */
    public function onboardingStep(): string
    {
        if (! $this->phone) {
            return 'phone';
        }
        $linked = match ($this->type) {
            UserType::StoreStaff => $this->staff !== null,
            UserType::Driver => $this->driver !== null,
            default => true,
        };
        if ($linked) {
            return 'active';
        }

        return match ($this->applications()->latest('id')->value('status')) {
            null => 'application',
            'rejected' => 'rejected',
            default => 'pending',
        };
    }

    public function isType(UserType $type): bool
    {
        return $this->type === $type;
    }

    /** The store this account acts for (staff or driver), null for customers/admins. */
    public function storeId(): ?int
    {
        return match ($this->type) {
            UserType::StoreStaff => $this->staff?->store_id,
            UserType::Driver => $this->driver?->store_id,
            default => null,
        };
    }

    public function storePermissions(): array
    {
        if ($this->type !== UserType::StoreStaff || ! $this->staff) {
            return [];
        }

        return config('rabbish.store_permissions.'.$this->staff->role, []);
    }

    public function hasStorePermission(string $key): bool
    {
        $perms = $this->storePermissions();

        return in_array('*', $perms, true) || in_array($key, $perms, true);
    }
}
