<?php

namespace App\Exceptions;

use RuntimeException;

/**
 * A business rule was violated (insufficient stock, illegal status transition, …).
 * Rendered as JSON {message, code} with the given HTTP status (409 by default).
 */
class DomainRuleException extends RuntimeException
{
    public function __construct(string $message, public readonly string $ruleCode = 'rule_violation', public readonly int $status = 409)
    {
        parent::__construct($message);
    }

    public static function insufficientStock(string $title): self
    {
        return new self(__('Insufficient stock for :part', ['part' => $title]), 'insufficient_stock');
    }

    public static function illegalTransition(string $from, string $to): self
    {
        return new self("Cannot move from {$from} to {$to}", 'illegal_transition');
    }
}
