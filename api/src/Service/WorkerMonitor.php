<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use PDO;

/**
 * Notices when a background worker stops. The two workers watch each other;
 * if both stop, the admin panel and GET /healthz/workers still show it.
 */
class WorkerMonitor
{
    public const BOOKING = 'booking-reliability-worker';
    public const EMAIL = 'notification-outbox-worker';

    private const STOPPED_AFTER_MINUTES = 15;
    private const EFFECTS = [
        self::BOOKING => ['Booking worker', 'Paid bookings are not being placed with the supplier, and tickets are not being checked.'],
        self::EMAIL => ['Email worker', 'Booking emails to customers and staff are not being sent.']
    ];

    public function __construct(private PDO $pdo)
    {
    }

    /** Call when a run has finished without a systemic error. */
    public function recordSuccess(string $worker, int $batchSize): void
    {
        $this->pdo->prepare(
            "INSERT INTO booking_worker_heartbeat (worker_name, last_heartbeat_at, batch_size, result)
             VALUES (?, NOW(), ?, 'success')
             ON DUPLICATE KEY UPDATE last_heartbeat_at = NOW(), batch_size = VALUES(batch_size), result = 'success'"
        )->execute([$worker, $batchSize]);
    }

    /** Keeps the time of the last success, so a worker that fails on every run counts as stopped. */
    public function recordFailure(string $worker, int $batchSize): void
    {
        $this->pdo->prepare(
            "INSERT INTO booking_worker_heartbeat (worker_name, last_heartbeat_at, batch_size, result)
             VALUES (?, NOW(), ?, 'failure')
             ON DUPLICATE KEY UPDATE result = 'failure'"
        )->execute([$worker, $batchSize]);
    }

    /** @return array<int, array{worker: string, label: string, effect: string, last_run: ?string, stopped_for: string}> */
    public function getStopped(): array
    {
        $rows = $this->pdo->query(
            'SELECT worker_name, last_heartbeat_at, TIMESTAMPDIFF(MINUTE, last_heartbeat_at, NOW()) AS minutes
             FROM booking_worker_heartbeat'
        )->fetchAll(PDO::FETCH_ASSOC);
        $seen = array_column($rows, null, 'worker_name');
        $stopped = [];
        foreach (self::EFFECTS as $worker => [$label, $effect]) {
            $minutes = isset($seen[$worker]) ? (int)$seen[$worker]['minutes'] : null;
            if ($minutes !== null && $minutes < self::STOPPED_AFTER_MINUTES) {
                continue;
            }
            $stopped[] = [
                'worker' => $worker,
                'label' => $label,
                'effect' => $effect,
                'last_run' => $seen[$worker]['last_heartbeat_at'] ?? null,
                'stopped_for' => match (true) {
                    $minutes === null => 'It has never run',
                    $minutes < 120 => "{$minutes} minutes",
                    $minutes < 2880 => intdiv($minutes, 60) . ' hours',
                    default => intdiv($minutes, 1440) . ' days'
                }
            ];
        }
        return $stopped;
    }

    /**
     * Email staff once per outage if the other worker has stopped. Call before recordSuccess().
     * The email is sent directly, because the email queue may be what has stopped.
     *
     * @param callable(string, array): bool $send Receives the template key and its values
     */
    public function alertIfStopped(string $self, string $other, callable $send): void
    {
        // First run ever: start the other worker's clock instead of alerting during a deployment
        $this->pdo->prepare(
            "INSERT IGNORE INTO booking_worker_heartbeat (worker_name, last_heartbeat_at, result) VALUES (?, NOW(), 'waiting for first run')"
        )->execute([$other]);

        // After a server restart both look stopped, so first give the other worker time to run
        $own = $this->pdo->prepare(
            'SELECT 1 FROM booking_worker_heartbeat WHERE worker_name = ? AND last_heartbeat_at >= DATE_SUB(NOW(), INTERVAL 5 MINUTE)'
        );
        $own->execute([$self]);
        if (!$own->fetchColumn()) {
            return;
        }

        foreach ($this->getStopped() as $stopped) {
            if ($stopped['worker'] !== $other) {
                continue;
            }
            $key = 'worker_stopped_' . $other . '_' . $stopped['last_run'];
            $payload = [
                'worker_label' => $stopped['label'],
                'worker_effect' => $stopped['effect'],
                'stopped_for' => $stopped['stopped_for'],
                'worker_name' => $other
            ];
            $this->pdo->prepare(
                "INSERT IGNORE INTO notification_outbox
                 (event_key, recipient_channel, recipient, dedupe_key, payload_json, delivery_state, next_attempt_at)
                 VALUES ('admin_worker_stopped', 'admin_email', 'admin', ?, ?, 'sending_directly', NOW())"
            )->execute([$key, json_encode($payload)]);
            $state = $this->pdo->prepare('SELECT delivery_state FROM notification_outbox WHERE dedupe_key = ?');
            $state->execute([$key]);
            if ($state->fetchColumn() === 'sending_directly' && $send('admin_worker_stopped', $payload)) {
                $this->pdo->prepare("UPDATE notification_outbox SET delivery_state = 'sent', sent_at = NOW() WHERE dedupe_key = ?")
                    ->execute([$key]);
            }
        }
    }
}
