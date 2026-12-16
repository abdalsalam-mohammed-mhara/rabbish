<?php

namespace App\Models;

use App\Models\Concerns\BelongsToStore;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class FleetVehicle extends Model
{
    use BelongsToStore;

    protected $guarded = ['id', 'store_id'];

    protected function casts(): array
    {
        return ['registration_expiry' => 'date', 'insurance_expiry' => 'date'];
    }

    public function driver(): HasOne
    {
        return $this->hasOne(Driver::class, 'current_vehicle_id');
    }

    public function inspections(): HasMany
    {
        return $this->hasMany(VehicleInspection::class)->latest();
    }

    public function issues(): HasMany
    {
        return $this->hasMany(VehicleIssue::class)->latest();
    }

    public function deliveries(): HasMany
    {
        return $this->hasMany(Delivery::class);
    }
}
