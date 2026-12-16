<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** A store owner's or driver's request to join; reviewed by the platform admin. */
class AccountApplication extends Model
{
    public const OPEN = ['pending', 'contacted'];

    protected $guarded = ['id'];

    protected $hidden = ['documents'];

    protected $appends = ['document_names'];

    protected function casts(): array
    {
        return ['data' => 'array', 'documents' => 'array', 'contacted_at' => 'datetime', 'reviewed_at' => 'datetime'];
    }

    public function getDocumentNamesAttribute(): array
    {
        return array_map(fn ($d) => $d['name'], $this->documents ?? []);
    }

    public function scopeOpen(Builder $q): Builder
    {
        return $q->whereIn('status', self::OPEN);
    }

    public function isOpen(): bool
    {
        return in_array($this->status, self::OPEN, true);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function plan(): BelongsTo
    {
        return $this->belongsTo(SubscriptionPlan::class);
    }

    public function store(): BelongsTo
    {
        return $this->belongsTo(Store::class);
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }
}
