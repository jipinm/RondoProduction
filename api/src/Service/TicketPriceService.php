<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use GuzzleHttp\Client;
use Psr\Log\LoggerInterface;
use XS2EventProxy\Repository\MarkupRuleRepository;

/**
 * Calculates what an order really costs, so that nothing is charged on the browser's word.
 *
 * price per ticket = supplier face value, converted to the order currency, plus markup.
 * The arithmetic follows the ticket page (CartPanel.getTicketFinalPrice); change both together.
 */
class TicketPriceService
{
    private const RATES_URL = 'https://api.frankfurter.app/latest';
    /** Allows for rounding differences between browser and server, nothing more */
    private const TOLERANCE_MINOR_UNITS = 1;

    private const UNAVAILABLE = 'We could not confirm the ticket price just now. Please try again in a moment.';
    private const CHANGED = 'The price of these tickets has changed. Please go back to the event page and add them again.';
    private const BAD_ORDER = 'The tickets in this order could not be verified. Please go back to the event page and add them again.';

    /** @var array<string,float> */
    private array $rates = [];

    public function __construct(
        private Client $httpClient,
        private string $supplierBaseUrl,
        private string $supplierApiKey,
        private MarkupRuleRepository $markupRules,
        private LoggerInterface $logger
    ) {
        $this->supplierBaseUrl = rtrim($supplierBaseUrl, '/');
    }

    /**
     * Price the requested tickets and reject a total that does not match.
     *
     * @param mixed $ticketInfo array (or JSON) of {ticket_id, quantity}
     * @return array{items: array<int,array<string,mixed>>, ticket_count: int} items built from supplier data
     */
    public function verifyTotal(mixed $ticketInfo, string $currency, int $amountMinor): array
    {
        $quantities = $this->quantities($ticketInfo);
        $currency = strtoupper($currency);

        $tickets = [];
        foreach (array_keys($quantities) as $ticketId) {
            $ticket = $this->supplierGet('/v1/tickets/' . rawurlencode((string)$ticketId));
            if (!isset($ticket['face_value'], $ticket['currency_code'], $ticket['event_id']) || $ticket['face_value'] <= 0) {
                throw new PriceException(self::BAD_ORDER, 409);
            }
            $tickets[$ticketId] = $ticket;
        }

        $eventIds = array_unique(array_column($tickets, 'event_id'));
        if (count($eventIds) !== 1) {
            throw new PriceException(self::BAD_ORDER, 409);
        }
        $eventId = (string)reset($eventIds);
        $event = $this->supplierGet('/v1/events/' . rawurlencode($eventId));
        $markups = $this->markupRules->resolveMarkupsForEvent(
            (string)($event['sport_type'] ?? ''),
            $event['tournament_id'] ?? null,
            $event['hometeam_id'] ?? null,
            $eventId,
            array_map('strval', array_keys($quantities))
        );

        $total = 0.0;
        $items = [];
        $count = 0;
        foreach ($quantities as $ticketId => $quantity) {
            $ticket = $tickets[$ticketId];
            $ticketCurrency = strtoupper((string)$ticket['currency_code']);
            $base = ($ticket['face_value'] / 100) * $this->rate($ticketCurrency, $currency);
            $total += ($base + $this->markupAmount($base, $markups[$ticketId] ?? null, $currency)) * $quantity;
            $count += $quantity;
            $items[] = [
                'ticket_id' => (string)$ticketId,
                'quantity' => $quantity,
                'net_rate' => ($ticket['net_rate'] ?? $ticket['face_value']) / 100,
                'currency_code' => $ticketCurrency,
            ];
        }

        // floor(x + 0.5) rounds the same way as the browser's Math.round
        $expected = (int)floor($total * $this->minorUnitsPerUnit($currency) + 0.5);
        if (abs($expected - $amountMinor) > self::TOLERANCE_MINOR_UNITS) {
            $this->logger->warning('Order total does not match the server price', [
                'event_id' => $eventId,
                'currency' => $currency,
                'requested_minor_units' => $amountMinor,
                'server_minor_units' => $expected,
            ]);
            throw new PriceException(self::CHANGED, 409);
        }

        return ['items' => $items, 'ticket_count' => $count];
    }

    /**
     * The reservation is what gets booked, so it must hold exactly the tickets that were priced.
     */
    public function verifyReservation(string $reservationId, mixed $ticketInfo): void
    {
        $reservation = $this->supplierGet('/v1/reservations/' . rawurlencode($reservationId));
        $reserved = $this->quantities($reservation['items'] ?? null);
        $ordered = $this->quantities($ticketInfo);
        ksort($reserved);
        ksort($ordered);
        if ($reserved !== $ordered) {
            $this->logger->warning('Reservation does not match the order', ['reservation_id' => $reservationId]);
            throw new PriceException(
                'Your reservation does not match the tickets in this order. Please go back to the event page and add them again.',
                409
            );
        }
    }

    /** Last check before any money is requested for a booking. */
    public function verifyPayableBooking(array $booking): void
    {
        $amountMinor = (int)($booking['amount_minor_units'] ?? 0);
        $reservationId = (string)($booking['api_reservation_id'] ?? '');
        if ($amountMinor <= 0 || $reservationId === '') {
            throw new PriceException(self::BAD_ORDER, 409);
        }
        $this->verifyTotal($booking['ticket_info'] ?? null, (string)$booking['currency'], $amountMinor);
        $this->verifyReservation($reservationId, $booking['ticket_info']);
    }

    /** @return array<string,int> quantity by ticket id */
    private function quantities(mixed $items): array
    {
        if (is_string($items)) {
            $items = json_decode($items, true);
        }
        if (!is_array($items) || $items === [] || count($items) > 20) {
            throw new PriceException(self::BAD_ORDER, 400);
        }
        $quantities = [];
        foreach ($items as $item) {
            $ticketId = is_array($item) ? (string)($item['ticket_id'] ?? '') : '';
            $quantity = is_array($item) ? filter_var($item['quantity'] ?? null, FILTER_VALIDATE_INT) : false;
            if (!preg_match('/^[A-Za-z0-9_-]{1,80}$/', $ticketId) || $quantity === false || $quantity < 1 || $quantity > 100) {
                throw new PriceException(self::BAD_ORDER, 400);
            }
            $quantities[$ticketId] = ($quantities[$ticketId] ?? 0) + $quantity;
        }
        return $quantities;
    }

    private function markupAmount(float $base, ?array $markup, string $currency): float
    {
        if (!$markup) {
            return 0.0;
        }
        if ($markup['markup_type'] === 'percentage') {
            return $base * (($markup['markup_percentage'] ?? $markup['markup_amount'] ?? 0) / 100);
        }
        // Fixed markups are held in USD
        return ($markup['markup_price_usd'] ?? $markup['markup_amount'] ?? 0) * $this->rate('USD', $currency);
    }

    private function rate(string $from, string $to): float
    {
        if ($from === $to) {
            return 1.0;
        }
        $key = "{$from}_{$to}";
        if (!isset($this->rates[$key])) {
            $data = $this->getJson(self::RATES_URL, ['query' => ['from' => $from, 'to' => $to]]);
            $rate = (float)($data['rates'][$to] ?? 0);
            if ($rate <= 0) {
                throw new PriceException(self::UNAVAILABLE, 503);
            }
            $this->rates[$key] = $rate;
        }
        return $this->rates[$key];
    }

    private function minorUnitsPerUnit(string $currency): int
    {
        if (in_array($currency, ['JPY', 'KRW', 'VND', 'XAF', 'XOF', 'XPF'], true)) {
            return 1;
        }
        return in_array($currency, ['BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND'], true) ? 1000 : 100;
    }

    private function supplierGet(string $path): array
    {
        return $this->getJson($this->supplierBaseUrl . $path, [
            'headers' => ['X-Api-Key' => $this->supplierApiKey, 'Accept' => 'application/json'],
        ]);
    }

    private function getJson(string $url, array $options): array
    {
        try {
            $response = $this->httpClient->get($url, $options + ['timeout' => 15]);
            $data = json_decode((string)$response->getBody(), true);
        } catch (\Throwable $e) {
            $this->logger->error('Price check lookup failed', ['url' => $url, 'error' => $e->getMessage()]);
            throw new PriceException(self::UNAVAILABLE, 503);
        }
        if (!is_array($data)) {
            throw new PriceException(self::UNAVAILABLE, 503);
        }
        return $data;
    }
}
