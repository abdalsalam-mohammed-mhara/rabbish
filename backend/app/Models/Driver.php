<?php

namespace App\Models;

use App\Models\Concerns\BelongsToStore;
use App\Models\Concerns\HasSubscription;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Driver extends Model
{
    use BelongsToStore, HasSubscription;

    protected $guarded = ['id', 'store_id'];

    protected function casts(): array
    {
        return [
            'license_expiry' => 'date',
            'last_lat' => 'float',
            'last_lng' => 'float',
            'last_seen_at' => 'datetime',
            'subscription_ends_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function vehicle(): BelongsTo
    {
        return $this->belongsTo(FleetVehicle::class, 'current_vehicle_id');
    }

    public function deliveries(): HasMany
    {
        return $this->hasMany(Delivery::class);
    }

    public function shifts(): HasMany
    {
        return $this->hasMany(DriverShift::class);
    }

    public function openShift(): ?DriverShift
    {
        return $this->shifts()->whereNull('ended_at')->latest('started_at')->first();
    }

    public function activeDelivery(): ?Delivery
    {
        return $this->deliveries()->whereIn('status', ['picked_up', 'on_the_way'])->latest('assigned_at')->first();
    }
}
