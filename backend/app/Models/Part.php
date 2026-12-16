<?php

namespace App\Models;

use App\Models\Concerns\BelongsToStore;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Part extends Model
{
    use BelongsToStore;

    protected $guarded = ['id', 'store_id', 'quantity_reserved', 'views'];

    protected $appends = ['quantity_available'];

    protected function casts(): array
    {
        return ['price' => 'integer', 'quantity_on_hand' => 'integer', 'quantity_reserved' => 'integer'];
    }

    public function getQuantityAvailableAttribute(): int
    {
        return max(0, $this->quantity_on_hand - $this->quantity_reserved);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function donorVehicle(): BelongsTo
    {
        return $this->belongsTo(DonorVehicle::class);
    }

    public function images(): HasMany
    {
        return $this->hasMany(PartImage::class)->orderBy('sort');
    }

    public function compatibilities(): HasMany
    {
        return $this->hasMany(PartCompatibility::class);
    }

    public function movements(): HasMany
    {
        return $this->hasMany(StockMovement::class)->latest('created_at');
    }

    public function scopeSellable(Builder $q): Builder
    {
        return $q->where('parts.status', 'active')
            ->whereColumn('quantity_on_hand', '>', 'quantity_reserved')
            ->whereHas('store', fn ($s) => $s->selling());
    }

    /** Parts compatible with a given model/year (optionally engine). */
    public function scopeFits(Builder $q, int $modelId, ?int $year = null, ?int $engineId = null): Builder
    {
        return $q->whereHas('compatibilities', function ($c) use ($modelId, $year, $engineId) {
            $c->where('vehicle_model_id', $modelId);
            if ($year) {
                $c->where('year_from', '<=', $year)->where('year_to', '>=', $year);
            }
            if ($engineId) {
                $c->where(fn ($e) => $e->whereNull('engine_id')->orWhere('engine_id', $engineId));
            }
        });
    }

    public function isLowStock(): bool
    {
        return $this->quantity_available <= $this->low_stock_threshold;
    }
}
