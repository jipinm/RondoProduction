#!/usr/bin/env php
<?php
declare(strict_types=1);

require_once __DIR__ . '/../vendor/autoload.php';

$dotenv = Dotenv\Dotenv::createImmutable(__DIR__ . '/..');
$dotenv->load();

use Monolog\Logger;
use Monolog\Handler\StreamHandler;
use XS2EventProxy\Service\DatabaseService;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Repository\EmailTemplateRepository;
use XS2EventProxy\Service\WorkerMonitor;
use XS2EventProxy\Service\EmailService;
use XS2EventProxy\Service\BookingNotificationService;

$logger = new Logger('notification-outbox-worker');
$logger->pushHandler(new StreamHandler(__DIR__ . '/../logs/app.log', Logger::INFO));

try {
    $database = new DatabaseService($logger);
    $pdo = $database->getConnection();
    // Overlapping runs would send the same email twice; the lock ends with the connection
    if ((int)$pdo->query("SELECT GET_LOCK('rondo_notification_outbox', 0)")->fetchColumn() !== 1) {
        echo "notification-outbox-worker already running\n";
        exit(0);
    }
    $emailService = new EmailService(
        $logger,
        new EmailTemplateRepository($database, $logger)
    );

    $repository = new BookingRepository($database);
    $alertEmails = $repository->getStaffAlertEmails();
    $monitor = new WorkerMonitor($pdo);
    try {
        $monitor->alertIfStopped(
            WorkerMonitor::EMAIL,
            WorkerMonitor::BOOKING,
            static fn(string $key, array $vars): bool => $emailService->sendLifecycleNotification($key, $alertEmails, $vars, 'Rondo Bookings Team')
        );
    } catch (Throwable $e) {
        $logger->error('Worker check failed', ['error' => $e->getMessage()]);
    }

    $stmt = $pdo->prepare(
        "SELECT * FROM notification_outbox
         WHERE delivery_state IN ('pending','retry')
           AND next_attempt_at <= NOW()
           AND retry_count < 5
         ORDER BY next_attempt_at ASC
         LIMIT 25"
    );
    $stmt->execute();
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

    foreach ($rows as $row) {
        $deliveryState = (string)$row['delivery_state'];
        $payload = json_decode((string)$row['payload_json'], true) ?: [];
        $channel = (string)$row['recipient_channel'];

        // Refunded or cancelled since this was queued; the customer gets those emails instead
        if (in_array((string)$row['event_key'], ['booking_confirmation', 'booking_tickets_ready', 'booking_tickets_external', 'booking_failed_final', 'booking_needs_review'], true)) {
            $closedStmt = $pdo->prepare('SELECT status, payment_status, cancellation_status FROM bookings WHERE id=?');
            $closedStmt->execute([(int)$row['booking_id']]);
            if (BookingNotificationService::isClosed($closedStmt->fetch(PDO::FETCH_ASSOC) ?: [])) {
                $pdo->prepare(
                    "UPDATE notification_outbox SET delivery_state='dead_letter', provider_response_reference='booking-closed' WHERE id=?"
                )->execute([$row['id']]);
                continue;
            }
        }

        if (in_array((string)$row['event_key'], ['booking_confirmation', 'booking_tickets_ready', 'booking_tickets_external'], true) && (int)$row['booking_id'] > 0) {
            $bookingStmt = $pdo->prepare(
                'SELECT supplier_booking_status, customer_payment_status, payment_status
                 FROM bookings WHERE id=? LIMIT 1'
            );
            $bookingStmt->execute([(int)$row['booking_id']]);
            $booking = $bookingStmt->fetch(PDO::FETCH_ASSOC);
            $supplierAccepted = (string)($booking['supplier_booking_status'] ?? '') === 'accepted';
            $paymentCaptured = in_array((string)($booking['customer_payment_status'] ?? ''), ['captured','completed'], true)
                || (string)($booking['payment_status'] ?? '') === 'completed';
            if (!$supplierAccepted || !$paymentCaptured) {
                $defer = $pdo->prepare(
                    "UPDATE notification_outbox
                     SET next_attempt_at=DATE_ADD(NOW(), INTERVAL 5 MINUTE),
                         delivery_state='pending',
                         provider_response_reference='awaiting-supplier-or-payment-gate'
                     WHERE id=?"
                );
                $defer->execute([(int)$row['id']]);
                continue;
            }
        }

        // Someone fixed the booking before a delayed failure email went out
        if (in_array((string)$row['event_key'], ['booking_failed_final', 'booking_needs_review'], true)) {
            $resolved = $pdo->prepare("SELECT 1 FROM bookings WHERE id=? AND status='confirmed' AND supplier_booking_status='accepted'");
            $resolved->execute([(int)$row['booking_id']]);
            if ($resolved->fetchColumn()) {
                $pdo->prepare(
                    "UPDATE notification_outbox SET delivery_state='dead_letter', provider_response_reference='booking-since-confirmed' WHERE id=?"
                )->execute([$row['id']]);
                continue;
            }
        }

        if (in_array($channel, ['admin', 'dashboard'], true)) {
            $update = $pdo->prepare(
                "UPDATE notification_outbox SET delivery_state='sent', sent_at=NOW(), provider_response_reference='durable-dashboard' WHERE id=?"
            );
            $update->execute([$row['id']]);
            continue;
        }
        if (trim((string)$row['recipient']) === '') {
            $update = $pdo->prepare(
                "UPDATE notification_outbox SET delivery_state='dead_letter', retry_count=retry_count+1, next_attempt_at=NOW(), provider_response_reference='missing-recipient' WHERE id=?"
            );
            $update->execute([$row['id']]);
            continue;
        }

        $forStaff = $channel === 'admin_email';
        $sent = $emailService->sendLifecycleNotification(
            (string)$row['event_key'],
            $forStaff ? $alertEmails : (string)$row['recipient'],
            $payload,
            $forStaff ? 'Rondo Bookings Team' : (is_string($payload['customer_name'] ?? null) ? (string)$payload['customer_name'] : 'Valued Customer')
        );

        if ($sent) {
            $update = $pdo->prepare(
                "UPDATE notification_outbox SET delivery_state='sent', sent_at=NOW(), provider_response_reference='sendgrid-accepted' WHERE id=?"
            );
            $update->execute([$row['id']]);
        } else {
            $retryCount = (int)$row['retry_count'] + 1;
            if ($retryCount >= 5) {
                $update = $pdo->prepare(
                    "UPDATE notification_outbox SET delivery_state='dead_letter', retry_count=?, next_attempt_at=NOW() WHERE id=?"
                );
                $update->execute([$retryCount, $row['id']]);
            } else {
                $update = $pdo->prepare(
                    "UPDATE notification_outbox SET delivery_state='retry', retry_count=?, next_attempt_at=DATE_ADD(NOW(), INTERVAL ? MINUTE) WHERE id=?"
                );
                $minutes = [1 => 2, 2 => 5, 3 => 15, 4 => 30, 5 => 60][$retryCount] ?? 60;
                $update->execute([$retryCount, $minutes, $row['id']]);
            }
        }
    }

    (new BookingNotificationService($repository))->notifyUndeliveredEmails();
    $monitor->recordSuccess(WorkerMonitor::EMAIL, 25);

    echo "notification-outbox-worker processed " . count($rows) . " items\n";
    exit(0);
} catch (Throwable $e) {
    $logger->critical('Notification worker systemic failure', ['error' => $e->getMessage()]);
    if (isset($pdo)) {
        try {
            (new WorkerMonitor($pdo))->recordFailure(WorkerMonitor::EMAIL, 25);
        } catch (Throwable $heartbeatError) {
            // Database failure already logged
        }
    }
    fwrite(STDERR, "Notification worker failed: " . $e->getMessage() . PHP_EOL);
    exit(1);
}
