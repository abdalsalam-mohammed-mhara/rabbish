<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PartCompatibility extends Model
{
    protected $guarded = ['id'];

    public function vehicleModel(): \Illuminate\Database\Eloquent\Relations\BelongsTo
    {
        return $this->belongsTo(VehicleModel::class);
    }

    public function engine(): \Illuminate\Database\Eloquent\Relations\BelongsTo
    {
        return $this->belongsTo(Engine::class);
    }
}
