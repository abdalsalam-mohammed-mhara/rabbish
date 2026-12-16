<?php

namespace Tests;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use Laravel\Sanctum\Sanctum;

abstract class TestCase extends BaseTestCase
{
    use RefreshDatabase;

    protected bool $seed = true;

    protected function actingAsType(User $user): static
    {
        Sanctum::actingAs($user, ['actor:'.$user->type->value]);

        return $this;
    }

    protected function staffOf(int $storeId, string $role): User
    {
        return User::whereHas('staff', fn ($q) => $q->where('store_id', $storeId)->where('role', $role))->firstOrFail();
    }
}
