#!/usr/bin/env php
<?php
declare(strict_types=1);

require_once __DIR__ . '/../vendor/autoload.php';

$dotenv = Dotenv\Dotenv::createImmutable(__DIR__ . '/..');
$dotenv->load();

use Monolog\Logger;
use Monolog\Handler\StreamHandler;
use GuzzleHttp\Client;
use XS2EventProxy\Service\DatabaseService;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Service\XS2EventBookingBridge;
use XS2EventProxy\Service\BookingNotificationService;
use XS2EventProxy\Service\ETicketService;
use XS2EventProxy\Service\StripePaymentSync;
use XS2EventProxy\Service\EmailService;
use XS2EventProxy\Service\WorkerMonitor;
use XS2EventProxy\Repository\EmailTemplateRepository;

$logger = new Logger('booking-reliability-worker');
$logger->pushHandler(new StreamHandler(__DIR__ . '/../logs/app.log', Logger::INFO));
$exitCode = 0;
$batchSize = max(1, min(25, (int)($_ENV['BOOKING_WORKER_BATCH_SIZE'] ?? 10)));
$leaseSeconds = max(60, (int)($_ENV['BOOKING_WORKER_LEASE_SECONDS'] ?? 300));

function getFirstCreateAttemptTimestamp(\PDO $pdo, int $bookingId, string $fallback): int
{
    $stmt = $pdo->prepare(
        "SELECT MIN(started_at) FROM booking_attempts
         WHERE booking_id=? AND operation='create_booking'"
    );
    $stmt->execute([$bookingId]);
    $started = $stmt->fetchColumn();
    $timestamp = $started ? strtotime((string)$started) : strtotime($fallback);
    return $timestamp !== false ? $timestamp : time();
}

function captureAuthorizedPaymentIfNeeded(
    \PDO $pdo,
    BookingRepository $repository,
    Logger $logger,
    array $booking
): void {
    if (($booking['customer_payment_status'] ?? '') !== 'authorized') {
        return;
    }
    $paymentIntentId = trim((string)($booking['payment_intent_id'] ?? ''));
    if ($paymentIntentId === '') {
        return;
    }
    $secret = (string)($_ENV['STRIPE_SECRET_KEY'] ?? '');
    if ($secret === '') {
        $repository->update((int)$booking['id'], [
            'customer_payment_status' => 'cancel_pending',
            'manual_review_reason' => 'Stripe capture configuration unavailable after supplier acceptance'
        ]);
        return;
    }
    $attemptId = null;
    try {
        \Stripe\Stripe::setApiKey($secret);
        $intent = \Stripe\PaymentIntent::retrieve($paymentIntentId);
        if (
            (string)$intent->status !== 'requires_capture'
            || (int)$intent->amount !== (int)($booking['amount_minor_units'] ?? $intent->amount)
            || strtolower((string)$intent->currency) !== strtolower((string)$booking['currency'])
        ) {
            throw new RuntimeException('Authorized PaymentIntent failed amount/currency/state verification');
        }
        $correlationId = 'capture_' . bin2hex(random_bytes(12));
        $stmt = $pdo->prepare(
            "INSERT INTO booking_attempts
             (booking_id, operation, attempt_number, correlation_id, started_at, outcome_classification, retryable, redacted_request_metadata)
             VALUES (?, 'capture', 1, ?, NOW(), 'unknown', 0, ?)"
        );
        $stmt->execute([
            $booking['id'],
            $correlationId,
            json_encode(['payment_intent_id' => $paymentIntentId])
        ]);
        $attemptId = (int)$pdo->lastInsertId();
        $captured = $intent->capture([], ['idempotency_key' => 'capture_booking_' . $booking['id']]);
        if ((string)$captured->status !== 'succeeded') {
            throw new RuntimeException('Stripe capture did not reach succeeded state');
        }
        $repository->update((int)$booking['id'], [
            'payment_status' => 'completed',
            'customer_payment_status' => 'captured',
            'payment_completed_at' => date('Y-m-d H:i:s'),
            'updated_at' => date('Y-m-d H:i:s')
        ]);
        $repository->recordStatusHistory(
            (int)$booking['id'],
            'customer_payment',
            'authorized',
            'captured',
            'worker',
            'Captured after supplier acceptance',
            $correlationId
        );
        $pdo->prepare(
            "UPDATE booking_attempts SET finished_at=NOW(), provider_object_ids=?, outcome_classification='success', retryable=0 WHERE id=?"
        )->execute([json_encode(['payment_intent_id' => $paymentIntentId]), $attemptId]);
    } catch (Throwable $e) {
        $logger->critical('Post-supplier Stripe capture failed', [
            'booking_id' => $booking['id']
        ]);
        $repository->update((int)$booking['id'], [
            'customer_payment_status' => 'cancel_pending',
            'manual_review_reason' => 'Supplier accepted but Stripe capture failed'
        ]);
        if ($attemptId !== null) {
            $pdo->prepare(
                "UPDATE booking_attempts SET finished_at=NOW(), outcome_classification='unknown', retryable=0, sanitized_error='Stripe capture failed' WHERE id=?"
            )->execute([$attemptId]);
        }
    }
}

try {
    $database = new DatabaseService($logger);
    $pdo = $database->getConnection();
    $apiKey = (string)($_ENV['API_KEY'] ?? '');
    $apiBaseUrl = (string)($_ENV['API_BASE_URL'] ?? '');
    if ($apiKey === '' || $apiBaseUrl === '') {
        throw new RuntimeException('XS2Event worker API configuration is missing');
    }
    $repository = new BookingRepository($database);
    $httpClient = new Client([
        'timeout' => (int)($_ENV['PROXY_REQUEST_TIMEOUT_MS'] ?? 15000) / 1000,
        'connect_timeout' => 5,
        'http_errors' => false,
    ]);
    $bridge = new XS2EventBookingBridge(
        $logger,
        $repository,
        $httpClient,
        $apiBaseUrl,
        $apiKey
    );
    $notifications = new BookingNotificationService($repository);

    // Fallback for payments whose Stripe webhook never arrived
    $stripeKey = (string)($_ENV['STRIPE_SECRET_KEY'] ?? '');
    if ($stripeKey !== '') {
        \Stripe\Stripe::setApiKey($stripeKey);
        try {
            (new StripePaymentSync($repository, $logger))->verifyRecentPayments();
        } catch (Throwable $e) {
            $logger->error('Payment verification sweep failed', ['error' => $e->getMessage()]);
        }
    }

    foreach ($repository->getPaidBookingsWithoutJob() as $paidBookingId) {
        $repository->enqueueBookingJob((int)$paidBookingId);
    }

    // Expired leases are never replayed blindly. Persisted in-flight supplier
    // work is moved to manual review for reconciliation.
    $pdo->exec("UPDATE booking_jobs SET status='manual_review', lease_token=NULL, lease_expires_at=NULL,
                       last_error='Expired worker lease; supplier outcome requires reconciliation'
                WHERE status='leased' AND lease_expires_at <= NOW()");

    $due = $pdo->prepare(
        "SELECT * FROM booking_jobs
         WHERE status='queued' AND due_at <= NOW()
         ORDER BY due_at ASC LIMIT {$batchSize}"
    );
    $due->execute();
    $jobs = $due->fetchAll(PDO::FETCH_ASSOC);

    foreach ($jobs as $job) {
        $leaseToken = bin2hex(random_bytes(16));
        $claim = $pdo->prepare(
            "UPDATE booking_jobs SET status='leased', lease_token=?, lease_expires_at=DATE_ADD(NOW(), INTERVAL {$leaseSeconds} SECOND)
             WHERE id=? AND status='queued' AND due_at <= NOW()"
        );
        $claim->execute([$leaseToken, $job['id']]);
        if ($claim->rowCount() !== 1) {
            continue;
        }

        $booking = $repository->getBookingById((int)$job['booking_id']);
        if (!$booking) {
            $pdo->prepare("UPDATE booking_jobs SET status='dead_letter', last_error='Booking not found', lease_token=NULL WHERE id=?")
                ->execute([$job['id']]);
            continue;
        }

        // Refunded or cancelled while waiting: booking it now would cost us the tickets
        if (BookingNotificationService::isClosed($booking)) {
            $pdo->prepare("UPDATE booking_jobs SET status='cancelled', last_error='Booking refunded or cancelled', lease_token=NULL, lease_expires_at=NULL WHERE id=?")
                ->execute([$job['id']]);
            continue;
        }

        $reservationId = $booking['api_reservation_id'] ?? null;
        $deadline = $booking['reservation_valid_until'] ?? $job['reservation_deadline'] ?? null;
        if (empty($reservationId) || empty($deadline)) {
            $pdo->prepare("UPDATE booking_jobs SET status='manual_review', last_error='Reservation identity/deadline missing', lease_token=NULL WHERE id=?")
                ->execute([$job['id']]);
            continue;
        }

        $correlationId = 'wrk_' . bin2hex(random_bytes(12));
        $started = date('Y-m-d H:i:s');
        $attemptNumber = (int)$job['attempt_count'] + 1;

        $lookupStmt = $pdo->prepare(
            "INSERT INTO booking_attempts
             (booking_id, operation, attempt_number, correlation_id, started_at, outcome_classification, retryable, redacted_request_metadata)
             VALUES (?, 'supplier_lookup', ?, ?, ?, 'unknown', 0, ?)"
        );
        $lookupStmt->execute([
            $booking['id'],
            $attemptNumber,
            $correlationId,
            $started,
            json_encode(['reservation_id' => $reservationId])
        ]);
        $lookupAttemptId = (int)$pdo->lastInsertId();
        $reconcile = $bridge->reconcileReservation((string)$reservationId);
        $pdo->prepare(
            "UPDATE booking_attempts SET finished_at=NOW(), http_status=?, outcome_classification=?, retryable=? WHERE id=?"
        )->execute([
            $reconcile['http_status'] ?? null,
            $reconcile['booking_found'] ? 'success' : ($reconcile['unknown'] ? 'unknown' : 'definitive_failure'),
            $reconcile['unknown'] ? 1 : 0,
            $lookupAttemptId
        ]);
        if ($reconcile['booking_found']) {
            $oldSupplierState = (string)($booking['supplier_booking_status'] ?? 'not_started');
            $repository->updateApiBookingId((int)$booking['id'], (string)$reconcile['booking_id']);
            $repository->updateXS2EventStatus(
                (int)$booking['id'],
                'OPEN',
                null,
                null,
                $reconcile['booking_code']
            );
            $repository->update((int)$booking['id'], [
                'supplier_booking_status' => 'accepted',
                'next_retry_at' => null
            ]);
            $repository->recordStatusHistory(
                (int)$booking['id'],
                'supplier_booking',
                $oldSupplierState,
                'accepted',
                'worker',
                'Supplier reconciliation found existing booking',
                $correlationId
            );
            captureAuthorizedPaymentIfNeeded($pdo, $repository, $logger, $booking);
            $notifications->confirmIfReady((int)$booking['id']);
            $pdo->prepare(
                "UPDATE booking_jobs SET status='completed', attempt_count=?, lease_token=NULL, lease_expires_at=NULL WHERE id=?"
            )->execute([$attemptNumber, $job['id']]);
            continue;
        }
        if ($reconcile['unknown']) {
            $repository->update((int)$booking['id'], [
                'supplier_booking_status' => 'manual_review',
                'manual_review_reason' => 'Supplier reconciliation could not establish absence'
            ]);
            $pdo->prepare(
                "UPDATE booking_jobs SET status='manual_review', attempt_count=?, last_error='Ambiguous supplier lookup', lease_token=NULL WHERE id=?"
            )->execute([$attemptNumber, $job['id']]);
            continue;
        }

        $now = time();
        $deadlineTs = \XS2EventProxy\Service\ReservationDeadline::timestamp($deadline);
        $cutoffTs = $deadlineTs - 120;
        if ($now >= $cutoffTs || $now >= $deadlineTs) {
            $repository->update((int)$booking['id'], [
                'reservation_status' => 'expired',
                'supplier_booking_status' => 'manual_review',
                'manual_review_reason' => 'Reservation safety cutoff reached'
            ]);
            $pdo->prepare("UPDATE booking_jobs SET status='dead_letter', lease_token=NULL, last_error='Reservation cutoff/expiry' WHERE id=?")
                ->execute([$job['id']]);
            continue;
        }

        if ($attemptNumber > 4) {
            $repository->update((int)$booking['id'], [
                'supplier_booking_status' => 'manual_review',
                'manual_review_reason' => 'Maximum booking attempts exhausted'
            ]);
            $pdo->prepare("UPDATE booking_jobs SET status='dead_letter', lease_token=NULL, last_error='Max attempts exhausted' WHERE id=?")
                ->execute([$job['id']]);
            continue;
        }

        $attemptStmt = $pdo->prepare(
            "INSERT INTO booking_attempts
             (booking_id, operation, attempt_number, correlation_id, started_at, outcome_classification, retryable, redacted_request_metadata)
             VALUES (?, 'create_booking', ?, ?, ?, 'unknown', 1, ?)"
        );
        $attemptStmt->execute([
            $booking['id'],
            $attemptNumber,
            $correlationId,
            $started,
            json_encode(['reservation_id' => $reservationId, 'attempt_schedule' => '2m/7m/15m'])
        ]);
        $attemptId = (int)$pdo->lastInsertId();

        try {
            $created = $bridge->createXS2EventBooking((string)$reservationId, $booking);
            $apiBookingId = $created['booking_id'] ?? null;
            $classification = (string)($created['_classification'] ?? 'unknown');
            $retryable = (bool)($created['_retryable'] ?? false);
            $httpStatus = (int)($created['_http_status'] ?? 0);
            $retryAfter = (int)($created['_retry_after'] ?? 0);
            if ($classification === 'definitive_failure') {
                $supplierState = $httpStatus === 429 ? 'outcome_unknown' : 'rejected';
                $repository->update((int)$booking['id'], [
                    'supplier_booking_status' => $supplierState,
                    'manual_review_reason' => $httpStatus === 429
                        ? 'Supplier rate limit requires reconciliation'
                        : 'Supplier definitively rejected the booking request'
                ]);
                $pdo->prepare(
                    "UPDATE booking_attempts SET finished_at=NOW(), http_status=?, outcome_classification='definitive_failure', retryable=?, sanitized_error=? WHERE id=?"
                )->execute([$httpStatus, $retryable ? 1 : 0, 'XS2Event rejected or rate-limited request', $attemptId]);

                if ($retryable && $attemptNumber < 4) {
                    $offsets = [2 => 120, 3 => 420, 4 => 900];
                    $nextOffset = $offsets[$attemptNumber + 1] ?? null;
                    $nextDueTs = $retryAfter > 0
                        ? time() + $retryAfter
                        : (getFirstCreateAttemptTimestamp($pdo, (int)$booking['id'], (string)$job['created_at']) + ($nextOffset ?? 120));
                    $deadlineTs = \XS2EventProxy\Service\ReservationDeadline::timestamp($deadline);
                    if ($deadlineTs !== false && $nextDueTs >= ($deadlineTs - 120)) {
                        $pdo->prepare(
                            "UPDATE booking_jobs SET status='dead_letter', attempt_count=?, lease_token=NULL, last_error='Retry-After exceeds reservation cutoff' WHERE id=?"
                        )->execute([$attemptNumber, $job['id']]);
                        $repository->update((int)$booking['id'], [
                            'reservation_status' => 'expired',
                            'supplier_booking_status' => 'manual_review',
                            'manual_review_reason' => 'Retry-After exceeds reservation safety cutoff'
                        ]);
                        continue;
                    }
                    $pdo->prepare(
                        "UPDATE booking_jobs SET status='queued', attempt_count=?, due_at=FROM_UNIXTIME(?), lease_token=NULL, lease_expires_at=NULL, last_error=? WHERE id=?"
                    )->execute([$attemptNumber, $nextDueTs, 'Supplier retryable rate limit', $job['id']]);
                } else {
                    $pdo->prepare(
                        "UPDATE booking_jobs SET status='dead_letter', attempt_count=?, lease_token=NULL, last_error=? WHERE id=?"
                    )->execute([$attemptNumber, $retryable ? 'Retry exhaustion' : 'Definitive supplier rejection', $job['id']]);
                }
                continue;
            }
            if (!empty($apiBookingId)) {
                $bridge->updateLocalBookingWithXS2EventData((int)$booking['id'], $created);
                $repository->update((int)$booking['id'], [
                    'supplier_booking_status' => 'accepted',
                    'next_retry_at' => null
                ]);
                $pdo->prepare(
                    "UPDATE booking_attempts SET finished_at=NOW(), http_status=200, provider_object_ids=?, outcome_classification='success', retryable=0 WHERE id=?"
                )->execute([json_encode(['booking_id' => $apiBookingId]), $attemptId]);
                captureAuthorizedPaymentIfNeeded($pdo, $repository, $logger, $booking);
                $notifications->confirmIfReady((int)$booking['id']);
                $pdo->prepare("UPDATE booking_jobs SET status='completed', attempt_count=?, lease_token=NULL, lease_expires_at=NULL WHERE id=?")
                    ->execute([$attemptNumber, $job['id']]);
            } else {
                throw new RuntimeException('Supplier returned no booking ID');
            }
        } catch (Throwable $e) {
            $repository->update((int)$booking['id'], [
                'supplier_booking_status' => 'outcome_unknown',
                'manual_review_reason' => 'Supplier create outcome requires reconciliation'
            ]);
            $pdo->prepare(
                "UPDATE booking_attempts SET finished_at=NOW(), outcome_classification='unknown', retryable=1, sanitized_error=? WHERE id=?"
            )->execute([substr($e->getMessage(), 0, 500), $attemptId]);

            $offsets = [2 => 120, 3 => 420, 4 => 900];
            $nextOffset = $offsets[$attemptNumber + 1] ?? null;
            if ($attemptNumber < 4 && $nextOffset !== null) {
                $firstEligibleAt = getFirstCreateAttemptTimestamp($pdo, (int)$booking['id'], (string)$job['created_at']);
                $nextDue = $firstEligibleAt + $nextOffset;
                $deadlineTs = \XS2EventProxy\Service\ReservationDeadline::timestamp($deadline);
                if ($deadlineTs !== false && ($firstEligibleAt + $nextOffset) >= ($deadlineTs - 120)) {
                    $pdo->prepare("UPDATE booking_jobs SET status='dead_letter', attempt_count=?, lease_token=NULL, last_error='Next retry exceeds reservation cutoff' WHERE id=?")
                        ->execute([$attemptNumber, $job['id']]);
                    $repository->update((int)$booking['id'], [
                        'reservation_status' => 'expired',
                        'supplier_booking_status' => 'manual_review',
                        'manual_review_reason' => 'Next retry exceeds reservation safety cutoff'
                    ]);
                    continue;
                }
                $pdo->prepare(
                    "UPDATE booking_jobs SET status='queued', attempt_count=?, due_at=FROM_UNIXTIME(?), lease_token=NULL, lease_expires_at=NULL, last_error=? WHERE id=?"
                )->execute([$attemptNumber, $nextDue, 'Unknown outcome; reconciliation required', $job['id']]);
            } else {
                $pdo->prepare("UPDATE booking_jobs SET status='dead_letter', attempt_count=?, lease_token=NULL, last_error='Retry exhaustion' WHERE id=?")
                    ->execute([$attemptNumber, $job['id']]);
            }
        }
    }

    $notifications->notifyFailedBookings();

    // Deliver tickets for confirmed bookings, also when a supplier webhook was missed
    $awaitingTickets = $repository->getBookingsAwaitingTickets();
    if ($awaitingTickets) {
        try {
            (new ETicketService($logger, $repository, $httpClient, $apiBaseUrl, $apiKey))->refreshTickets($awaitingTickets);
        } catch (Throwable $e) {
            $logger->error('Ticket availability sweep failed', ['error' => $e->getMessage()]);
        }
    }

    $notifications->notifyLateTickets();

    $monitor = new WorkerMonitor($pdo);
    try {
        $emailService = new EmailService($logger, new EmailTemplateRepository($database, $logger));
        $monitor->alertIfStopped(
            WorkerMonitor::BOOKING,
            WorkerMonitor::EMAIL,
            static fn(string $key, array $vars): bool => $emailService->sendLifecycleNotification($key, $repository->getStaffAlertEmails(), $vars, 'Rondo Bookings Team')
        );
    } catch (Throwable $e) {
        $logger->error('Worker check failed', ['error' => $e->getMessage()]);
    }
    $monitor->recordSuccess(WorkerMonitor::BOOKING, $batchSize);
    $heartbeat = date('Y-m-d H:i:s');
    echo "booking-reliability-worker processed {$batchSize} max jobs at {$heartbeat}\n";
    exit($exitCode);
} catch (Throwable $e) {
    $logger->critical('Worker systemic failure', ['error' => $e->getMessage()]);
    if (isset($pdo) && $pdo instanceof \PDO) {
        try {
            (new WorkerMonitor($pdo))->recordFailure(WorkerMonitor::BOOKING, $batchSize);
        } catch (Throwable $heartbeatError) {
            // Systemic DB failure already logged; avoid exposing secondary details.
        }
    }
    fwrite(STDERR, "Worker failed: " . $e->getMessage() . PHP_EOL);
    exit(1);
}
