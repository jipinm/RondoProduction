<?php

declare(strict_types=1);

namespace XS2EventProxy\Controller;

use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;
use Psr\Log\LoggerInterface;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Service\BookingNotificationService;
use XS2EventProxy\Service\ETicketService;

/**
 * Receives XS2Event webhooks. They only signal that an order changed, so the
 * order is always read back from the API. Repeat deliveries are harmless.
 *
 * @see https://docs.xs2event.com/webhooks.html
 */
class SupplierWebhookController
{
    public function __construct(
        private BookingRepository $bookingRepository,
        private ETicketService $eTicketService,
        private LoggerInterface $logger
    ) {
    }

    public function handle(Request $request, Response $response): Response
    {
        $secret = (string)($_ENV['XS2EVENT_WEBHOOK_SECRET'] ?? '');
        if ($secret === '') {
            $this->logger->error('Supplier webhook received but XS2EVENT_WEBHOOK_SECRET is not set');
            return $this->json($response, ['error' => 'Webhook not configured'], 503);
        }

        $rawBody = (string)$request->getBody();
        $expected = 'sha256=' . hash_hmac('sha256', $rawBody, $secret);
        if (!hash_equals($expected, $request->getHeaderLine('X-XS2Event-Signature'))) {
            return $this->json($response, ['error' => 'Invalid signature'], 401);
        }

        $payload = json_decode($rawBody, true);
        $event = (string)($payload['event'] ?? '');
        $orderId = (string)($payload['resource_id'] ?? '');
        if ($orderId === '' || !in_array($event, ['bookingorder_completed', 'bookingorder_cancelled'], true)) {
            return $this->json($response, ['received' => true, 'ignored' => true]);
        }

        try {
            $apiBookingId = $this->eTicketService->getApiBookingIdForOrder($orderId);
            $booking = $apiBookingId ? $this->bookingRepository->findByApiBookingId($apiBookingId) : null;
            if (!$booking) {
                $this->logger->warning('Supplier webhook for unknown order', ['event' => $event, 'order_id' => $orderId]);
                return $this->json($response, ['received' => true, 'ignored' => true]);
            }

            if ($event === 'bookingorder_cancelled') {
                (new BookingNotificationService($this->bookingRepository))->supplierCancelled((int)$booking['id']);
            } else {
                $this->eTicketService->refreshTickets([$booking]);
            }
            return $this->json($response, ['received' => true]);
        } catch (\Throwable $e) {
            // A non-2xx reply makes the supplier retry the delivery
            $this->logger->error('Supplier webhook processing failed', [
                'event' => $event,
                'order_id' => $orderId,
                'error' => $e->getMessage()
            ]);
            return $this->json($response, ['error' => 'Processing failed'], 500);
        }
    }

    private function json(Response $response, array $body, int $status = 200): Response
    {
        $response->getBody()->write((string)json_encode($body));
        return $response->withHeader('Content-Type', 'application/json')->withStatus($status);
    }
}
