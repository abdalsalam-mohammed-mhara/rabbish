<?php

namespace App\Services\Push;

interface PushGateway
{
    /** @param string[] $tokens */
    public function send(array $tokens, string $title, string $body, array $data = []): void;
}
