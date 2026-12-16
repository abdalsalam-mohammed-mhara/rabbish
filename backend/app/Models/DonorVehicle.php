<?php

namespace App\Models;

use App\Models\Concerns\BelongsToStore;
use Illuminate\Database\Eloquent\Model;

class DonorVehicle extends Model
{
    use BelongsToStore;

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['photo_paths' => 'array', 'acquired_at' => 'date'];
    }

    public function vehicleModel(): \Illuminate\Database\Eloquent\Relations\BelongsTo
    {
        return $this->belongsTo(VehicleModel::class);
    }

    public function engine(): \Illuminate\Database\Eloquent\Relations\BelongsTo
    {
        return $this->belongsTo(Engine::class);
    }

    public function parts(): \Illuminate\Database\Eloquent\Relations\HasMany
    {
        return $this->hasMany(Part::class);
    }
}
