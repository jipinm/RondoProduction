<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use XS2EventProxy\Repository\BookingRepository;

/**
 * Applies Stripe refunds to a booking.
 * The admin refund action and the Stripe webhook both report the same refund, in either order,
 * so refunds are recorded as a running total instead of being added up.
 */
class RefundRecorder
{
    private BookingNotificationService $notifications;

    public function __construct(private BookingRepository $bookingRepository)
    {
        $this->notifications = new BookingNotificationService($bookingRepository);
    }

    /** @param float $totalRefunded Everything refunded on this booking so far, in the booking currency */
    public function recordTotal(int $bookingId, float $totalRefunded): void
    {
        $booking = $this->bookingRepository->getBookingById($bookingId);
        if (!$booking) {
            return;
        }
        $orderTotal = round((float)$booking['total_amount'], 2);
        $previous = round((float)($booking['refund_amount'] ?? 0), 2);
        $total = min(round($totalRefunded, 2), $orderTotal);
        if ($total <= $previous) {
            return;
        }
        $isFull = $total >= $orderTotal;

        // Queued first: if saving fails, the repeated event cannot lose or duplicate the emails
        $this->notifications->refundRecorded($booking, $total - $previous, $total, $isFull);

        $changes = [
            'refund_amount' => $total,
            'refund_status' => 'refunded',
            'refunded_at' => date('Y-m-d H:i:s'),
            'refund_completed_at' => date('Y-m-d H:i:s'),
            'payment_status' => $isFull ? 'refunded' : 'partially_refunded'
        ];
        if ($isFull) {
            $changes['customer_payment_status'] = 'refunded';
            if (in_array($booking['status'], ['pending', 'confirmed'], true)) {
                $changes['status'] = 'refunded';
            }
        }
        $this->bookingRepository->update($bookingId, $changes);
        $this->bookingRepository->completeSettledCancellation($bookingId);
    }

    /** The bank returned a refund, so the customer has not been paid back after all. */
    public function recordFailure(int $bookingId, string $refundId, int $amountMinor): void
    {
        $booking = $this->bookingRepository->getBookingById($bookingId);
        if (!$booking || ($booking['refund_status'] === 'refund_failed' && $booking['refund_id'] === $refundId)) {
            return;
        }
        $orderTotal = (float)$booking['total_amount'];
        $orderMinor = (int)($booking['amount_minor_units'] ?? 0);
        $amount = round($orderMinor > 0 ? $orderTotal * $amountMinor / $orderMinor : $amountMinor / 100, 2);
        $remaining = max(0.0, round((float)($booking['refund_amount'] ?? 0) - $amount, 2));

        $this->notifications->refundFailed($booking, $amount, $refundId);

        // payment_status is reopened so staff can refund again; a closed booking stays closed
        $this->bookingRepository->update($bookingId, [
            'refund_id' => $refundId,
            'refund_status' => 'refund_failed',
            'refund_amount' => $remaining,
            'payment_status' => $remaining > 0 ? 'partially_refunded' : 'completed',
            'customer_payment_status' => $booking['status'] === 'refunded' ? 'refund_failed' : $booking['customer_payment_status']
        ]);
    }
}
