<?php

namespace App\Models;

use App\Models\Concerns\BelongsToStore;
use Illuminate\Database\Eloquent\Model;

class VehicleInspection extends Model
{
    use BelongsToStore;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['checklist' => 'array', 'photo_paths' => 'array'];
    }

    public function vehicle(): \Illuminate\Database\Eloquent\Relations\BelongsTo
    {
        return $this->belongsTo(FleetVehicle::class, 'fleet_vehicle_id');
    }
}
