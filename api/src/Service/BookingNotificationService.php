<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use XS2EventProxy\Repository\BookingRepository;

/**
 * Queues booking lifecycle notifications in the outbox.
 *
 * Every method is safe to call repeatedly: the outbox has a unique key per
 * booking and event, so a customer never receives the same email twice.
 * Events that can happen more than once (refunds, requests) add an occurrence to that key.
 */
class BookingNotificationService
{
    private const INACTIVE_STATUSES = ['cancelled', 'refunded', 'expired'];
    private const PAID_STATUSES = ['captured', 'authorized', 'cancel_pending'];

    public function __construct(private BookingRepository $bookingRepository)
    {
    }

    /**
     * Confirm the booking and queue the email once the supplier has accepted it
     * AND the payment is captured. Call this after either of those changes.
     */
    public function confirmIfReady(int $bookingId): bool
    {
        $booking = $this->bookingRepository->getBookingById($bookingId);
        if (
            !$booking
            || ($booking['supplier_booking_status'] ?? '') !== 'accepted'
            || ($booking['customer_payment_status'] ?? '') !== 'captured'
            || in_array($booking['status'], self::INACTIVE_STATUSES, true)
        ) {
            return false;
        }

        $this->bookingRepository->update($bookingId, [
            'status' => 'confirmed',
            'confirmed_at' => $booking['confirmed_at'] ?? date('Y-m-d H:i:s'),
            'manual_review_reason' => null
        ]);
        $this->notifyCustomer($booking, 'booking_confirmation');
        $this->bookingRepository->enqueueNotification(
            $bookingId,
            'admin_booking_confirmed',
            'dashboard',
            'admin',
            [
                'title' => 'Booking confirmed',
                'message' => 'Order ' . $booking['booking_reference'] . ': supplier booking accepted and payment captured.'
            ]
        );
        return true;
    }

    public function ticketsReady(int $bookingId): void
    {
        $this->notifyTickets($bookingId, 'booking_tickets_ready');
    }

    /** Tickets are fulfilled, but the organiser delivers them outside our site. */
    public function ticketsDeliveredExternally(int $bookingId): void
    {
        $this->notifyTickets($bookingId, 'booking_tickets_external');
    }

    /**
     * Email the customer and staff about every paid booking that automatic processing gave up on.
     * Reading saved state means no failure path, including a crashed worker, can skip the emails.
     */
    public function notifyFailedBookings(): void
    {
        foreach ($this->bookingRepository->getFailedPaidBookings() as $row) {
            $booking = $this->bookingRepository->getBookingById((int)$row['id']);
            if (!$booking) {
                continue;
            }
            $reason = (string)($booking['manual_review_reason'] ?: $row['job_error'] ?: 'Automatic processing stopped');
            // "Failed" is only said when the supplier is known to hold no booking
            $definite = $booking['supplier_booking_status'] !== 'accepted'
                && $row['last_outcome'] === 'definitive_failure';
            $this->notifyFailure($booking, $definite, 'admin_booking_attention', $reason);
        }
    }

    /** The customer paid, but not the amount or currency of the order, so it was not booked. */
    public function paymentMismatch(int $bookingId): void
    {
        $booking = $this->bookingRepository->getBookingById($bookingId);
        if (!$booking) {
            return;
        }
        $reason = 'Payment amount or currency does not match the order';
        if (($booking['manual_review_reason'] ?? '') !== $reason) {
            $this->bookingRepository->update($bookingId, ['manual_review_reason' => $reason]);
        }
        $this->notifyFailure($booking, false, 'admin_booking_attention', $reason);
    }

    /** Needs a person to decide on a replacement or refund. */
    public function supplierCancelled(int $bookingId): void
    {
        $booking = $this->bookingRepository->getBookingById($bookingId);
        if (!$booking) {
            return;
        }
        $this->bookingRepository->update($bookingId, [
            'supplier_booking_status' => 'cancelled',
            'manual_review_reason' => 'Supplier cancelled the order'
        ]);
        $this->bookingRepository->recordStatusHistory(
            $bookingId,
            'supplier_booking',
            (string)($booking['supplier_booking_status'] ?? 'not_started'),
            'cancelled',
            'supplier_webhook',
            'Supplier cancelled the order',
            null
        );
        $this->bookingRepository->enqueueNotification(
            $bookingId,
            'admin_supplier_cancelled',
            'dashboard',
            'admin',
            [
                'title' => 'Supplier cancelled an order',
                'message' => 'Order ' . $booking['booking_reference'] . ' was cancelled by the supplier. Contact the customer and review the refund.'
            ]
        );
        if (
            in_array($booking['customer_payment_status'] ?? '', self::PAID_STATUSES, true)
            && !in_array($booking['status'], self::INACTIVE_STATUSES, true)
            && !$this->cancellationAccepted($booking)
        ) {
            $booking['supplier_booking_status'] = 'cancelled';
            $this->notifyFailure($booking, true, 'admin_supplier_cancelled', 'Supplier cancelled the order');
        }
    }

    /** Money is on its way back to the customer. $total also identifies the refund, so it is announced once. */
    public function refundRecorded(array $booking, float $amount, float $total, bool $isFull): void
    {
        $closed = $isFull || $this->cancellationAccepted($booking);
        $retried = ($booking['refund_status'] ?? '') === 'refund_failed' ? '_' . $booking['refund_id'] : '';
        $this->notifyCustomer($booking, 'booking_refund_initiated', [
            'refund_amount_currency' => $this->money($booking, $amount),
            'refund_note' => $closed
                ? 'Your booking is cancelled and its tickets can no longer be used.'
                : 'This is a partial refund. Your booking is still active.'
        ], number_format($total, 2, '.', '') . $retried);
        if ($closed) {
            $this->alertSupplierOrderOpen($booking, 'The customer has been refunded.');
        }
    }

    public function refundFailed(array $booking, float $amount, string $refundId): void
    {
        $extra = ['refund_amount_currency' => $this->money($booking, $amount)];
        $this->notifyCustomer($booking, 'booking_refund_failed', $extra, $refundId);
        $this->alertStaff($booking, 'admin_refund_failed', $extra + [
            'title' => 'Refund failed',
            'message' => 'Order ' . $booking['booking_reference'] . ': the refund of ' . $extra['refund_amount_currency']
                . ' was returned. Refund the customer again or contact them.'
        ], $refundId);
    }

    public function cancellationRequested(array $booking, int $requestId, string $reason): void
    {
        $extra = ['cancellation_reason' => $reason];
        $this->notifyCustomer($booking, 'booking_cancellation_requested', $extra, (string)$requestId);
        $this->alertStaff($booking, 'admin_cancellation_requested', $extra + [
            'title' => 'Cancellation requested',
            'message' => 'Order ' . $booking['booking_reference'] . ': the customer asked to cancel. Reason: ' . $reason
        ], (string)$requestId);
    }

    public function cancellationApproved(array $booking, int $requestId, float $refundDue): void
    {
        $this->notifyCustomer($booking, 'booking_cancellation_approved', [
            'refund_note' => $refundDue > 0
                ? 'We will refund ' . $this->money($booking, $refundDue) . ' and email you when it has been sent.'
                : 'No refund is due for this booking.'
        ], (string)$requestId);
        $this->alertSupplierOrderOpen($booking, 'The cancellation has been approved.');
    }

    public function cancellationDeclined(array $booking, int $requestId, string $reason): void
    {
        $this->notifyCustomer($booking, 'booking_cancellation_declined', ['decline_reason' => $reason], (string)$requestId);
    }

    public function cancellationCompleted(array $booking, int $requestId): void
    {
        $this->notifyCustomer($booking, 'booking_cancelled', [], (string)$requestId);
        $this->alertSupplierOrderOpen($booking, 'The cancellation has been completed.');
    }

    /** Paid and confirmed, the event is close, and the supplier has not delivered the tickets. */
    public function notifyLateTickets(): void
    {
        foreach ($this->bookingRepository->getLateTicketBookings() as $row) {
            $booking = $this->bookingRepository->getBookingById((int)$row['id']);
            if (!$booking) {
                continue;
            }
            $hours = (int)$row['hours_left'];
            $timeLeft = $hours >= 48 ? intdiv($hours, 24) . ' days' : ($hours === 1 ? '1 hour' : $hours . ' hours');
            // Alerted twice at most: three days before the event, and again on the last day
            $this->alertStaff($booking, 'admin_tickets_late', [
                'title' => 'Tickets still missing',
                'message' => 'Order ' . $booking['booking_reference'] . ': the event is in ' . $timeLeft
                    . ' and the tickets have not arrived. Contact the supplier.',
                'time_left' => $timeLeft,
                'supplier_booking_id' => (string)$booking['api_booking_id']
            ], $hours < 24 ? 'last_day' : 'three_days');
        }
    }

    /** Tell staff about emails that were given up on, so they can contact the customer another way. */
    public function notifyUndeliveredEmails(): void
    {
        foreach ($this->bookingRepository->getUnreportedDeadEmails() as $email) {
            $booking = $this->bookingRepository->getBookingById((int)$email['booking_id']);
            if ($booking) {
                $toStaff = $email['recipient_channel'] === 'admin_email';
                $extra = [
                    'title' => 'Email not delivered',
                    'email_name' => (string)($email['event_label'] ?? $email['event_key']),
                    'email_recipient' => $toStaff ? 'Staff' : ((string)$email['recipient'] ?: 'No email address'),
                    'customer_email' => (string)($booking['customer_email'] ?? ''),
                    'customer_phone' => (string)($booking['customer_phone'] ?? '') ?: 'Not provided'
                ];
                $extra['message'] = 'Order ' . $booking['booking_reference'] . ': the "' . $extra['email_name']
                    . '" email could not be sent to ' . $extra['email_recipient'] . '.';
                $this->enqueue($booking, 'admin_email_failed', 'dashboard', 'admin', $extra, (string)$email['id']);
                if (!$toStaff) {
                    $this->enqueue($booking, 'admin_email_failed', 'admin_email', 'admin', $extra, (string)$email['id']);
                }
            }
            $this->bookingRepository->markDeadEmailReported((int)$email['id']);
        }
    }

    /**
     * What to tell the customer about their booking: confirmed, processing, checking, failed or closed.
     * "checking" and "failed" follow the email they were sent, so the site and the email always agree.
     */
    public function customerState(array $booking): string
    {
        if (self::isClosed($booking)) {
            return 'closed';
        }
        if (
            ($booking['supplier_booking_status'] ?? '') === 'accepted'
            && ($booking['customer_payment_status'] ?? '') === 'captured'
        ) {
            return 'confirmed';
        }
        return match ($this->bookingRepository->getLatestFailureNotice((int)$booking['id'])) {
            'booking_failed_final' => 'failed',
            'booking_needs_review' => 'checking',
            default => 'processing'
        };
    }

    /** We may still owe the supplier for an order the customer no longer pays for. */
    private function alertSupplierOrderOpen(array $booking, string $why): void
    {
        $state = (string)($booking['supplier_booking_status'] ?? '');
        if (
            in_array($state, ['cancelled', 'rejected'], true)
            || (empty($booking['api_booking_id']) && !in_array($state, ['accepted', 'outcome_unknown', 'manual_review'], true))
        ) {
            return;
        }
        $this->alertStaff($booking, 'admin_cancel_supplier_order', [
            'title' => 'Supplier order still open',
            'message' => 'Order ' . $booking['booking_reference'] . ': ' . $why . ' Cancel the order with the supplier.',
            'reason' => $why,
            'supplier_state' => $state,
            'supplier_booking_id' => (string)($booking['api_booking_id'] ?? '') ?: 'Not known - check with the supplier'
        ]);
    }

    private function money(array $booking, float $amount): string
    {
        return $booking['currency'] . ' ' . number_format($amount, 2);
    }

    /** Tickets of these bookings must no longer be handed out. */
    public static function isClosed(array $booking): bool
    {
        return in_array($booking['status'] ?? '', self::INACTIVE_STATUSES, true)
            || ($booking['payment_status'] ?? '') === 'refunded'
            || self::cancellationAccepted($booking);
    }

    private static function cancellationAccepted(array $booking): bool
    {
        return in_array($booking['cancellation_status'] ?? 'none', ['approved', 'cancelled'], true);
    }

    private function notifyFailure(array $booking, bool $definite, string $adminEventKey, string $reason): void
    {
        $amount = $booking['currency'] . ' ' . number_format((float)$booking['total_amount'], 2);
        $paymentState = (string)($booking['customer_payment_status'] ?? '');
        $extra = [
            'payment_state' => $paymentState,
            'payment_note' => match ($paymentState) {
                'captured' => "We have received your payment of {$amount}.",
                'authorized' => "Your card has been authorised for {$amount}, but you have not been charged.",
                'cancel_pending' => "Your card was authorised for {$amount}. We are checking whether the payment went through.",
                default => 'Your payment reached us and we are checking it.'
            },
            'recovery_action' => 'Our team has been alerted and will contact you about replacement tickets or your payment'
        ];
        // Someone who already asked to cancel only needs the answer to that request
        $tellCustomer = ($booking['cancellation_status'] ?? 'none') === 'none' || $booking['cancellation_status'] === 'declined';
        if ($tellCustomer) {
            $this->notifyCustomer($booking, $definite ? 'booking_failed_final' : 'booking_needs_review', $extra);
        }
        $customerNotice = $tellCustomer
            ? 'The customer has been sent an email about this.'
            : 'The customer has asked to cancel this booking and has not been emailed about this problem.';

        $admin = $extra + [
            'title' => $definite ? 'Paid booking failed' : 'Paid booking needs checking',
            'message' => 'Order ' . $booking['booking_reference'] . ': ' . $reason . '. ' . $customerNotice,
            'customer_notice' => $customerNotice,
            'outcome' => $definite
                ? 'The customer has no tickets. Arrange a replacement or a refund.'
                : 'The outcome is not certain. Check the order with the supplier and the payment provider before rebooking or refunding.',
            'reason' => $reason,
            'supplier_state' => (string)($booking['supplier_booking_status'] ?? '')
        ];
        // Queued last: getFailedPaidBookings() treats the staff email as proof that all were queued
        $this->alertStaff($booking, $adminEventKey, $admin);
    }

    private function alertStaff(array $booking, string $eventKey, array $extra, string $occurrence = ''): void
    {
        $extra += [
            'customer_email' => (string)($booking['customer_email'] ?? ''),
            'customer_phone' => (string)($booking['customer_phone'] ?? '') ?: 'Not provided'
        ];
        $this->enqueue($booking, $eventKey, 'dashboard', 'admin', $extra, $occurrence);
        $this->enqueue($booking, $eventKey, 'admin_email', 'admin', $extra, $occurrence);
    }

    private function notifyTickets(int $bookingId, string $eventKey): void
    {
        $booking = $this->bookingRepository->getBookingById($bookingId);
        if (
            $booking
            && ($booking['customer_payment_status'] ?? '') === 'captured'
            && !self::isClosed($booking)
        ) {
            $this->notifyCustomer($booking, $eventKey);
        }
    }

    private function notifyCustomer(array $booking, string $eventKey, array $extra = [], string $occurrence = ''): void
    {
        $this->enqueue($booking, $eventKey, 'customer', (string)($booking['customer_email'] ?? ''), $extra, $occurrence);
    }

    private function enqueue(array $booking, string $eventKey, string $channel, string $recipient, array $extra, string $occurrence = ''): void
    {
        $frontendUrl = rtrim((string)($_ENV['FRONTEND_URL'] ?? 'https://www.rondosportstravel.com'), '/');
        $eventDate = strtotime((string)($booking['event_date'] ?? ''));
        $this->bookingRepository->enqueueNotification(
            (int)$booking['id'],
            $eventKey,
            $channel,
            $recipient,
            $extra + [
                'customer_name' => trim((string)($booking['customer_name'] ?? '')) ?: 'Valued Customer',
                'booking_id' => (int)$booking['id'],
                'booking_reference' => (string)($booking['booking_reference'] ?? ''),
                'event_name' => (string)($booking['event_name'] ?? 'Event'),
                'event_date' => $eventDate ? date('l, j F Y', $eventDate) : 'To be confirmed',
                'venue_name' => (string)($booking['venue_name'] ?? '') ?: 'To be confirmed',
                'ticket_count' => (int)($booking['ticket_count'] ?? 0),
                'total_amount' => number_format((float)($booking['total_amount'] ?? 0), 2),
                'currency' => (string)($booking['currency'] ?? ''),
                'payment_state' => 'captured',
                'bookings_url' => $frontendUrl . '/bookings'
            ],
            $occurrence
        );
    }
}
