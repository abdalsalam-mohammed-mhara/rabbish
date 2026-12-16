<?php

namespace App\Models\Concerns;

use App\Models\Store;
use App\Support\StoreContext;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Store-level data isolation.
 *
 * When a request is acting for a store (staff or driver token) every query on a
 * model using this trait is constrained to that store, and new rows are stamped
 * with that store's id. Cross-store reads are impossible through Eloquent.
 */
trait BelongsToStore
{
    public static function bootBelongsToStore(): void
    {
        static::addGlobalScope('store', function (Builder $query) {
            $ctx = app(StoreContext::class);
            if ($ctx->has()) {
                $query->where($query->getModel()->getTable().'.store_id', $ctx->id());
            }
        });

        static::creating(function ($model) {
            $ctx = app(StoreContext::class);
            if ($ctx->has()) {
                if ($model->store_id && (int) $model->store_id !== $ctx->id()) {
                    abort(403, 'Cross-store write rejected.');
                }
                $model->store_id = $ctx->id();
            }
        });
    }

    public function store(): BelongsTo
    {
        return $this->belongsTo(Store::class);
    }
}
