<?php

namespace App\Services\Google;

/** The verified claims we use from a Google ID token. */
final readonly class GoogleIdentity
{
    public function __construct(
        public string $id,
        public ?string $email,
        public string $name,
        public ?string $avatar = null,
    ) {}
}
