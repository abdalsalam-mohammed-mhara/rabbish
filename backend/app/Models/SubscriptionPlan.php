<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SubscriptionPlan extends Model
{
    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean', 'price' => 'integer', 'duration_days' => 'integer', 'max_parts' => 'integer', 'max_drivers' => 'integer'];
    }
}
