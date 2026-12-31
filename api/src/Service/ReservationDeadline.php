<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

class ReservationDeadline
{
    /**
     * Unix timestamp of a supplier reservation deadline, or false if unreadable.
     * The supplier sends UTC without a timezone marker, so it must not be read in PHP's local timezone.
     */
    public static function timestamp(?string $validUntil): int|false
    {
        if ($validUntil === null || trim($validUntil) === '') {
            return false;
        }
        try {
            // An explicit offset or "Z" in the value takes precedence over this UTC default
            return (new \DateTimeImmutable($validUntil, new \DateTimeZone('UTC')))->getTimestamp();
        } catch (\Exception) {
            return false;
        }
    }
}
