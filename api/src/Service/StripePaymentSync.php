<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use Psr\Log\LoggerInterface;
use Stripe\PaymentIntent;
use XS2EventProxy\Repository\BookingRepository;

/**
 * Applies verified Stripe payment results to bookings.
 * Used by the Stripe webhook, and by the worker as a fallback when no webhook arrives.
 */
class StripePaymentSync
{
    private BookingNotificationService $notifications;

    public function __construct(
        private BookingRepository $bookingRepository,
        private LoggerInterface $logger
    ) {
        $this->notifications = new BookingNotificationService($bookingRepository);
    }

    /**
     * Record a paid (or authorized) PaymentIntent and queue the supplier booking.
     * Safe to call more than once for the same payment.
     */
    public function applyIntent(object $paymentIntent): void
    {
        $status = (string)$paymentIntent->status;
        if (!in_array($status, ['succeeded', 'requires_capture'], true)) {
            return;
        }
        $bookingId = (int)($paymentIntent->metadata['booking_id'] ?? 0);
        if ($bookingId <= 0) {
            $this->logger->warning('Payment received but no booking ID in metadata', [
                'payment_intent_id' => $paymentIntent->id
            ]);
            return;
        }
        $booking = $this->bookingRepository->findById($bookingId);
        if (!$booking) {
            $this->logger->warning('Payment booking not found', ['booking_id' => $bookingId]);
            return;
        }
        // A refunded PaymentIntent still reads "succeeded"; never reopen it
        if (in_array($booking['payment_status'], ['refunded', 'partially_refunded'], true)) {
            return;
        }
        if (!empty($booking['amount_minor_units'])) {
            $expectedMinor = (int)$booking['amount_minor_units'];
            $actualMinor = (int)$paymentIntent->amount;
            $currencyMatches = strtolower((string)$paymentIntent->currency) === strtolower((string)$booking['currency']);
            if ($actualMinor !== $expectedMinor || !$currencyMatches) {
                $this->logger->critical('Stripe amount mismatch', [
                    'booking_id' => $bookingId,
                    'expected_minor' => $expectedMinor,
                    'actual_minor' => $actualMinor
                ]);
                $this->notifications->paymentMismatch($bookingId);
                return;
            }
        }

        if ($status === 'requires_capture') {
            if (($booking['customer_payment_status'] ?? '') === 'captured') {
                return; // Late event for a payment that has since been captured
            }
            $this->bookingRepository->update($bookingId, [
                'payment_status' => 'pending',
                'customer_payment_status' => 'authorized',
                'payment_intent_id' => $paymentIntent->id,
                'payment_reference' => $paymentIntent->id,
                'updated_at' => date('Y-m-d H:i:s')
            ]);
        } else {
            $this->bookingRepository->updatePaymentGatewayData($bookingId, [
                'stripe_payment_method_id' => $paymentIntent->payment_method ?? null,
                'stripe_customer_id' => $paymentIntent->customer ?? null,
                'stripe_charge_id' => $paymentIntent->latest_charge ?? null,
                'payment_gateway_response' => json_encode([
                    'payment_intent_id' => $paymentIntent->id,
                    'status' => $status,
                    'amount' => $paymentIntent->amount,
                    'currency' => $paymentIntent->currency
                ]),
                'payment_gateway_fee' => $this->calculateStripeFee($paymentIntent),
                'payment_completed_at' => date('Y-m-d H:i:s', $paymentIntent->created ?? time())
            ]);
            $this->bookingRepository->update($bookingId, [
                'payment_status' => 'completed',
                'customer_payment_status' => 'captured',
                'payment_reference' => $paymentIntent->id,
                'updated_at' => date('Y-m-d H:i:s')
            ]);
        }

        $this->bookingRepository->enqueueBookingJob($bookingId, 'reconcile_supplier');
        $this->notifications->confirmIfReady($bookingId);

        $this->logger->info('Booking payment recorded', [
            'booking_id' => $bookingId,
            'payment_intent_id' => $paymentIntent->id,
            'payment_status' => $status
        ]);
    }

    /**
     * Ask Stripe directly about recent bookings that have not been reported as paid.
     */
    public function verifyRecentPayments(): void
    {
        foreach ($this->bookingRepository->getUnverifiedPayments() as $row) {
            try {
                $this->applyIntent(PaymentIntent::retrieve((string)$row['payment_intent_id']));
            } catch (\Throwable $e) {
                $this->logger->warning('Direct payment check failed', [
                    'booking_id' => $row['id'],
                    'error' => $e->getMessage()
                ]);
            }
        }
    }

    private function calculateStripeFee(object $paymentIntent): float
    {
        // Approximate standard fee: 2.9% + 0.30
        return round((($paymentIntent->amount ?? 0) * 0.029 + 30) / 100, 2);
    }
}
