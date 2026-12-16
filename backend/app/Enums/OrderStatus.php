<?php

namespace App\Enums;

enum OrderStatus: string
{
    case Pending = 'pending';
    case Accepted = 'accepted';
    case Rejected = 'rejected';
    case Preparing = 'preparing';
    case ReadyForDelivery = 'ready_for_delivery';
    case OutForDelivery = 'out_for_delivery';
    case Delivered = 'delivered';
    case Completed = 'completed';
    case Cancelled = 'cancelled';
    case Returned = 'returned';

    /** Allowed state machine transitions. */
    public function canTransitionTo(self $to): bool
    {
        return in_array($to, match ($this) {
            self::Pending => [self::Accepted, self::Rejected, self::Cancelled],
            self::Accepted => [self::Preparing, self::Cancelled],
            self::Preparing => [self::ReadyForDelivery, self::Cancelled],
            self::ReadyForDelivery => [self::OutForDelivery, self::Cancelled],
            self::OutForDelivery => [self::Delivered, self::ReadyForDelivery, self::Returned],
            self::Delivered => [self::Completed],
            default => [],
        }, true);
    }

    public function isActive(): bool
    {
        return ! in_array($this, [self::Completed, self::Cancelled, self::Rejected, self::Returned], true);
    }

    /** Stock has been converted from reserved → sold. */
    public function stockCommitted(): bool
    {
        return ! in_array($this, [self::Pending, self::Rejected], true);
    }
}
