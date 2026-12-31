#!/usr/bin/env php
<?php
declare(strict_types=1);

/**
 * Register our webhook endpoint with XS2Event for order completion and cancellation.
 * Run once per environment, after setting XS2EVENT_WEBHOOK_SECRET in .env:
 *   php bin/register-supplier-webhooks.php https://api.example.com
 */

require_once __DIR__ . '/../vendor/autoload.php';

Dotenv\Dotenv::createImmutable(__DIR__ . '/..')->load();

$apiUrl = rtrim((string)($argv[1] ?? ''), '/');
$secret = (string)($_ENV['XS2EVENT_WEBHOOK_SECRET'] ?? '');
if (!str_starts_with($apiUrl, 'https://') || strlen($secret) < 8 || strlen($secret) > 128) {
    fwrite(STDERR, "Usage: php bin/register-supplier-webhooks.php https://<public API address>\n"
        . "XS2EVENT_WEBHOOK_SECRET must be set in .env (8-128 characters).\n");
    exit(1);
}

$endpoint = $apiUrl . '/api/v1/webhooks/xs2event';
$client = new GuzzleHttp\Client([
    'base_uri' => rtrim((string)$_ENV['API_BASE_URL'], '/') . '/',
    'headers' => ['X-Api-Key' => (string)$_ENV['API_KEY'], 'Accept' => 'application/json'],
    'timeout' => 30,
]);

$existing = json_decode((string)$client->get('v1/webhooks')->getBody(), true)['webhooks'] ?? [];
foreach (['bookingorder_completed', 'bookingorder_cancelled'] as $event) {
    foreach ($existing as $webhook) {
        if ($webhook['event_type'] === $event && $webhook['endpoint'] === $endpoint) {
            echo "{$event}: already registered\n";
            continue 2;
        }
    }
    $client->post('v1/webhooks', ['json' => ['event_type' => $event, 'endpoint' => $endpoint, 'secret' => $secret]]);
    echo "{$event}: registered\n";
}
