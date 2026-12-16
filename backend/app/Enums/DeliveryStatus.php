<?php

namespace App\Enums;

enum DeliveryStatus: string
{
    case Assigned = 'assigned';
    case Acknowledged = 'acknowledged';
    case Preparing = 'preparing';
    case PickedUp = 'picked_up';
    case OnTheWay = 'on_the_way';
    case Delivered = 'delivered';
    case Failed = 'failed';
    case Cancelled = 'cancelled';

    /** Transitions a DRIVER may perform from the app. */
    public function driverCanMoveTo(self $to): bool
    {
        return in_array($to, match ($this) {
            self::Assigned => [self::Acknowledged],
            self::Acknowledged => [self::Preparing, self::PickedUp],
            self::Preparing => [self::PickedUp],
            self::PickedUp => [self::OnTheWay, self::Failed],
            self::OnTheWay => [self::Delivered, self::Failed],
            default => [],
        }, true);
    }

    /** Vehicle is moving with goods → location tracking is allowed. */
    public function isTracking(): bool
    {
        return in_array($this, [self::PickedUp, self::OnTheWay], true);
    }

    public function isOpen(): bool
    {
        return ! in_array($this, [self::Delivered, self::Failed, self::Cancelled], true);
    }

    /** Manager may still swap driver/vehicle. */
    public function isReassignable(): bool
    {
        return in_array($this, [self::Assigned, self::Acknowledged, self::Preparing], true);
    }
}
