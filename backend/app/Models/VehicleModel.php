<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class VehicleModel extends Model
{
    protected $guarded = ['id'];

    public function make(): \Illuminate\Database\Eloquent\Relations\BelongsTo
    {
        return $this->belongsTo(Make::class);
    }

    public function engines(): \Illuminate\Database\Eloquent\Relations\HasMany
    {
        return $this->hasMany(Engine::class);
    }
}
