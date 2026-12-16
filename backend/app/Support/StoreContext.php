<?php

namespace App\Support;

/**
 * Holds the store the current request is acting for.
 * Bound as a scoped singleton; set by ResolveStoreContext middleware for staff & drivers.
 * When null (customer / admin / console) the BelongsToStore scope is not applied.
 */
class StoreContext
{
    private ?int $storeId = null;

    public function set(?int $storeId): void
    {
        $this->storeId = $storeId;
    }

    public function id(): ?int
    {
        return $this->storeId;
    }

    public function has(): bool
    {
        return $this->storeId !== null;
    }
}
