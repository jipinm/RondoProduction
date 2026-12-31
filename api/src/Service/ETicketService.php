<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use GuzzleHttp\Client;
use GuzzleHttp\Exception\GuzzleException;
use Psr\Log\LoggerInterface;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Exception\ApiException;

/**
 * E-Ticket Service
 * 
 * Handles e-ticket availability checking, downloading, and tracking for customers.
 * Integrates with XS2Event API to fetch ticket URLs and proxy downloads.
 */
class ETicketService
{
    private const TICKET_CHECK_CACHE_TTL = 300; // 5 minutes
    private const MAX_DOWNLOAD_RETRIES = 3;

    private const CLOSED_MESSAGE = 'This booking has been cancelled or refunded, so its tickets are no longer available.';

    private BookingNotificationService $notifications;

    public function __construct(
        private LoggerInterface $logger,
        private BookingRepository $bookingRepository,
        private Client $httpClient,
        private string $xs2eventBaseUrl,
        private string $xs2eventApiKey
    ) {
        $this->xs2eventBaseUrl = rtrim($xs2eventBaseUrl, '/');
        $this->notifications = new BookingNotificationService($bookingRepository);
    }

    /**
     * Get all tickets for a customer by customer ID
     * 
     * @param int $customerId Customer user ID
     * @return array List of bookings with ticket information
     */
    public function getCustomerTickets(int $customerId): array
    {
        try {
            $this->logger->info('Fetching customer tickets', [
                'customer_id' => $customerId
            ]);

            // Get all customer bookings with ticket data
            $sql = "SELECT 
                        b.id,
                        b.booking_reference,
                        b.api_booking_id,
                        b.event_name,
                        b.event_date,
                        b.quantity,
                        b.total_price,
                        b.eticket_status,
                        b.eticket_available_date,
                        b.eticket_urls,
                        b.zip_download_url,
                        b.download_count,
                        b.first_downloaded_at,
                        b.last_download_attempt,
                        b.xs2event_booking_status,
                        b.payment_status
                    FROM bookings b
                    WHERE b.customer_user_id = ?
                      AND b.payment_status = 'succeeded'
                      AND b.status != 'cancelled'
                    ORDER BY b.event_date DESC";

            $stmt = $this->bookingRepository->db->getConnection()->prepare($sql);
            $stmt->execute([$customerId]);
            $bookings = $stmt->fetchAll(\PDO::FETCH_ASSOC);

            // Parse JSON fields
            foreach ($bookings as &$booking) {
                $booking['eticket_urls'] = !empty($booking['eticket_urls']) 
                    ? json_decode($booking['eticket_urls'], true) 
                    : [];
                
                $booking['ticket_available'] = $booking['eticket_status'] === 'available';
            }

            return $bookings;

        } catch (\Exception $e) {
            $this->logger->error('Failed to fetch customer tickets', [
                'customer_id' => $customerId,
                'error' => $e->getMessage()
            ]);

            throw new ApiException('Failed to fetch customer tickets: ' . $e->getMessage(), 500);
        }
    }

    /**
     * Check ticket availability for a specific booking
     * 
     * @param int $bookingId Local booking ID
     * @return array Ticket availability status and URLs
     */
    public function checkTicketAvailability(int $bookingId): array
    {
        try {
            $booking = $this->bookingRepository->getBookingById($bookingId);

            if (!$booking) {
                throw new ApiException('Booking not found', 404);
            }

            if (BookingNotificationService::isClosed($booking)) {
                return [
                    'available' => false,
                    'status' => 'cancelled',
                    'message' => self::CLOSED_MESSAGE,
                    'booking_id' => $bookingId
                ];
            }

            // If no XS2Event booking ID, tickets can't be available
            if (empty($booking['api_booking_id'])) {
                return [
                    'available' => false,
                    'status' => 'pending',
                    'message' => 'Booking not yet synchronized with ticket system',
                    'booking_id' => $bookingId
                ];
            }

            // Check if we already have cached ticket URLs
            if ($booking['eticket_status'] === 'available' && !empty($booking['eticket_urls'])) {
                return [
                    'available' => true,
                    'status' => 'available',
                    'eticket_urls' => json_decode($booking['eticket_urls'], true),
                    'zip_download_url' => $booking['zip_download_url'],
                    'download_count' => (int)$booking['download_count'],
                    'booking_id' => $bookingId
                ];
            }

            if ($booking['eticket_status'] !== 'external') {
                $status = $this->refreshTickets([$booking])[$bookingId];
                $booking = $this->bookingRepository->getBookingById($bookingId);
            } else {
                $status = 'external';
            }

            if ($status === 'available') {
                return [
                    'available' => true,
                    'status' => 'available',
                    'eticket_urls' => json_decode((string)$booking['eticket_urls'], true),
                    'eticket_available_date' => $booking['eticket_available_date'],
                    'download_count' => (int)$booking['download_count'],
                    'booking_id' => $bookingId
                ];
            }

            return [
                'available' => false,
                'status' => $status,
                'message' => $status === 'external'
                    ? 'Your tickets are delivered directly by the event organiser.'
                    : 'Tickets are being processed. We will email you when they are ready.',
                'booking_id' => $bookingId
            ];

        } catch (ApiException $e) {
            throw $e;
        } catch (\Exception $e) {
            $this->logger->error('Failed to check ticket availability', [
                'booking_id' => $bookingId,
                'error' => $e->getMessage()
            ]);

            throw new ApiException('Ticket status is temporarily unavailable. Please try again later.', 500);
        }
    }

    /**
     * Download a single ticket PDF
     *
     * @param int    $bookingId       Local booking ID
     * @param string $bookingorderId  XS2Event bookingorder_id (NOT the booking_id)
     * @param string $orderItemId     XS2Event orderitem_id
     * @param string $downloadUrl     download_link value from bookingorder items
     * @return array File data (content, filename, mime_type)
     */
    public function downloadSingleTicket(int $bookingId, string $bookingorderId, string $orderItemId, string $downloadUrl): array
    {
        try {
            $booking = $this->bookingRepository->getBookingById($bookingId);

            if (!$booking) {
                throw new ApiException('Booking not found', 404);
            }

            if (BookingNotificationService::isClosed($booking)) {
                throw new ApiException(self::CLOSED_MESSAGE, 403);
            }

            if (empty($booking['api_booking_id'])) {
                throw new ApiException('Tickets not available - booking not synchronized', 400);
            }

            $this->logger->info('Downloading single ticket', [
                'booking_id'       => $bookingId,
                'bookingorder_id'  => $bookingorderId,
                'order_item_id'    => $orderItemId
            ]);

            // Only files that belong to this booking may be downloaded
            $ticket = null;
            foreach (json_decode((string)$booking['eticket_urls'], true) ?: [] as $candidate) {
                if (
                    $candidate['bookingorder_id'] === $bookingorderId
                    && $candidate['orderitem_id'] === $orderItemId
                    && $candidate['download_link'] === $downloadUrl
                ) {
                    $ticket = $candidate;
                    break;
                }
            }
            if ($ticket === null) {
                throw new ApiException('Ticket not found for this booking', 404);
            }

            $fileContent = $this->downloadTicketFile($ticket);
            $filename = "ticket-{$booking['booking_reference']}-{$orderItemId}.pdf";

            // Log successful download
            $this->logDownloadAttempt($bookingId, true);

            return [
                'content' => $fileContent,
                'filename' => $filename,
                'mime_type' => 'application/pdf',
                'size' => strlen($fileContent)
            ];

        } catch (GuzzleException $e) {
            $this->logger->error('Failed to download single ticket', [
                'booking_id' => $bookingId,
                'order_item_id' => $orderItemId,
                'error' => $e->getMessage()
            ]);

            $this->logDownloadAttempt($bookingId, false, $e->getMessage());

            throw new ApiException('Your ticket could not be downloaded right now. Please try again later.', 502);
        }
    }

    /**
     * Download all tickets as a ZIP file
     * 
     * @param int $bookingId Local booking ID
     * @return array File data (content, filename, mime_type)
     */
    public function downloadTicketZip(int $bookingId): array
    {
        try {
            $booking = $this->bookingRepository->getBookingById($bookingId);

            if (!$booking) {
                throw new ApiException('Booking not found', 404);
            }

            if (BookingNotificationService::isClosed($booking)) {
                throw new ApiException(self::CLOSED_MESSAGE, 403);
            }

            if (empty($booking['api_booking_id'])) {
                throw new ApiException('Tickets not available - booking not synchronized', 400);
            }

            if ($booking['eticket_status'] !== 'available') {
                throw new ApiException('Tickets are not yet available for download', 400);
            }

            $this->logger->info('Downloading ticket ZIP', [
                'booking_id' => $bookingId,
                'api_booking_id' => $booking['api_booking_id']
            ]);

            // Tickets can be reissued, so prefer the current files over the stored list
            $orders = $this->fetchBookingOrders([$booking['api_booking_id']]);
            $tickets = $this->summariseOrders($orders[$booking['api_booking_id']] ?? [])['tickets']
                ?: (json_decode((string)$booking['eticket_urls'], true) ?: []);
            if (!$tickets) {
                throw new ApiException('Tickets are not yet available for download', 400);
            }

            $fileContent = $this->buildZip($tickets, (string)$booking['booking_reference']);
            $filename = "tickets-{$booking['booking_reference']}.zip";

            // Log successful download
            $this->logDownloadAttempt($bookingId, true);

            return [
                'content' => $fileContent,
                'filename' => $filename,
                'mime_type' => 'application/zip',
                'size' => strlen($fileContent)
            ];

        } catch (GuzzleException $e) {
            $this->logger->error('Failed to download ticket ZIP', [
                'booking_id' => $bookingId,
                'error' => $e->getMessage()
            ]);

            $this->logDownloadAttempt($bookingId, false, $e->getMessage());

            throw new ApiException('Your tickets could not be downloaded right now. Please try again later.', 502);
        }
    }

    /**
     * Update ticket status in database
     * 
     * @param int $bookingId Local booking ID
     * @param string $status Ticket status
     * @param array|null $ticketData Optional ticket data to store
     */
    public function updateTicketStatus(int $bookingId, string $status, ?array $ticketData = null): bool
    {
        try {
            if ($ticketData && !empty($ticketData['tickets'])) {
                // Store ticket URLs and metadata
                $this->bookingRepository->updateETicketData($bookingId, [
                    'ticket_urls' => $ticketData['tickets'],
                    'zip_url' => $ticketData['zip_url'] ?? null,
                    'checksums' => $ticketData['checksums'] ?? []
                ]);

                $this->logger->info('Ticket data updated', [
                    'booking_id' => $bookingId,
                    'ticket_count' => count($ticketData['tickets'])
                ]);
            } else {
                // Just update status
                $availableDate = ($status === 'available') ? date('Y-m-d H:i:s') : null;
                $this->bookingRepository->updateETicketStatus($bookingId, $status, $availableDate);
            }

            return true;

        } catch (\Exception $e) {
            $this->logger->error('Failed to update ticket status', [
                'booking_id' => $bookingId,
                'status' => $status,
                'error' => $e->getMessage()
            ]);

            return false;
        }
    }

    /**
     * Log download attempt
     * 
     * @param int $bookingId Local booking ID
     * @param bool $success Whether download was successful
     * @param string|null $errorMessage Error message if failed
     */
    public function logDownloadAttempt(int $bookingId, bool $success, ?string $errorMessage = null): void
    {
        try {
            $this->bookingRepository->logDownloadAttempt($bookingId, $success, $errorMessage);

            $this->logger->info('Download attempt logged', [
                'booking_id' => $bookingId,
                'success' => $success,
                'error' => $errorMessage
            ]);

        } catch (\Exception $e) {
            // Don't throw - logging failures shouldn't break the download
            $this->logger->warning('Failed to log download attempt', [
                'booking_id' => $bookingId,
                'error' => $e->getMessage()
            ]);
        }
    }

    /**
     * Check the supplier for finished tickets, store the result and notify customers.
     *
     * @param array $bookings Bookings with at least id and api_booking_id
     * @return array<int, string> Local booking ID => available | external | processing
     * @throws GuzzleException When the supplier cannot be reached; nothing is changed
     */
    public function refreshTickets(array $bookings): array
    {
        $orders = $this->fetchBookingOrders(array_column($bookings, 'api_booking_id'));
        $results = [];
        foreach ($bookings as $booking) {
            $bookingId = (int)$booking['id'];
            $summary = $this->summariseOrders($orders[$booking['api_booking_id']] ?? []);
            if (!$this->updateTicketStatus($bookingId, $summary['status'], $summary)) {
                // Not stored, so do not tell the customer yet; the next check retries
                $results[$bookingId] = 'processing';
                continue;
            }
            $this->bookingRepository->recordTicketCheck(
                $bookingId,
                $summary['status'],
                $summary['logistic_status'],
                $summary['channel']
            );
            if ($summary['status'] === 'available') {
                $this->notifications->ticketsReady($bookingId);
            } elseif ($summary['status'] === 'external') {
                $this->notifications->ticketsDeliveredExternally($bookingId);
            }
            $results[$bookingId] = $summary['status'];
        }
        return $results;
    }

    /** XS2Event booking ID that a booking order belongs to */
    public function getApiBookingIdForOrder(string $bookingorderId): ?string
    {
        $order = $this->getJson('/v1/bookingorders/' . rawurlencode($bookingorderId));
        return $order['booking_id'] ?? null;
    }

    /**
     * Fetch full booking orders, grouped by XS2Event booking ID.
     * The /v1/bookingorders/list variant is not usable here: it omits download links.
     *
     * @see https://docs.xs2event.com/etickets.html
     */
    private function fetchBookingOrders(array $apiBookingIds): array
    {
        $data = $this->getJson('/v1/bookingorders?' . http_build_query([
            'booking_id' => 'in:[' . implode(',', $apiBookingIds) . ']',
            'page_size' => 500
        ]));
        $grouped = [];
        foreach ($data['bookingorders'] ?? [] as $order) {
            $grouped[$order['booking_id']][] = $order;
        }
        return $grouped;
    }

    /**
     * Tickets count as available only when every order of the booking is complete,
     * so a customer is never told that a partial set is ready.
     */
    private function summariseOrders(array $orders): array
    {
        $summary = [
            'status' => 'processing',
            'tickets' => [],
            'checksums' => [],
            'logistic_status' => $orders[0]['logistic_status'] ?? null,
            'channel' => $orders[0]['items'][0]['distribution_channel'] ?? null
        ];
        $complete = $orders !== [];
        $external = false;
        foreach ($orders as $order) {
            if (strtolower((string)($order['logistic_status'] ?? '')) !== 'completed') {
                $complete = false;
                $summary['logistic_status'] = $order['logistic_status'] ?? null;
            }
            foreach ($order['items'] ?? [] as $item) {
                if (($item['distribution_channel'] ?? '') !== 'xs2event') {
                    $external = true;
                    continue;
                }
                // Usually one PDF per ticket; multi-day events list several download_items
                $files = !empty($item['download_link']) ? [$item] : ($item['download_items'] ?? []);
                $files = array_filter($files, static fn(array $file): bool => !empty($file['download_link']));
                if (!$files) {
                    $complete = false;
                }
                foreach ($files as $file) {
                    $summary['tickets'][] = [
                        'bookingorder_id' => $order['bookingorder_id'],
                        'orderitem_id' => $item['orderitem_id'],
                        'download_link' => $file['download_link'],
                        'ticket_sha' => $file['ticket_sha'] ?? null
                    ];
                    if (!empty($file['ticket_sha'])) {
                        $summary['checksums'][$file['downloaditem_id'] ?? $item['orderitem_id']] = $file['ticket_sha'];
                    }
                }
            }
        }

        if ($complete && $summary['tickets']) {
            $summary['status'] = 'available';
        } else {
            $summary['tickets'] = [];
            if ($complete && $external) {
                $summary['status'] = 'external';
            }
        }
        return $summary;
    }

    /** Download one ticket file and verify it against the supplier's SHA-256 checksum */
    private function downloadTicketFile(array $ticket): string
    {
        $content = $this->httpClient->get(
            $this->xs2eventBaseUrl . '/v1/etickets/download/'
                . rawurlencode($ticket['bookingorder_id']) . '/'
                . rawurlencode($ticket['orderitem_id']) . '/url/'
                . rawurlencode($ticket['download_link']),
            // The shared client ignores HTTP errors; an error page must never be saved as a ticket
            ['headers' => $this->getXS2EventHeaders(), 'timeout' => 60, 'http_errors' => true]
        )->getBody()->getContents();

        $sha = strtolower((string)($ticket['ticket_sha'] ?? ''));
        if (preg_match('/^[0-9a-f]{64}$/', $sha) && !hash_equals($sha, hash('sha256', $content))) {
            $this->logger->error('Ticket checksum mismatch', ['orderitem_id' => $ticket['orderitem_id']]);
            throw new ApiException('A ticket file was damaged during download. Please try again.', 502);
        }
        return $content;
    }

    private function buildZip(array $tickets, string $reference): string
    {
        // PharData writes standard ZIP files without needing the optional zip extension
        $path = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'tickets-' . bin2hex(random_bytes(8)) . '.zip';
        try {
            $zip = new \PharData($path, 0, null, \Phar::ZIP);
            foreach (array_values($tickets) as $index => $ticket) {
                $zip->addFromString(
                    sprintf('ticket-%s-%d.pdf', $reference, $index + 1),
                    $this->downloadTicketFile($ticket)
                );
            }
            unset($zip);
            return (string)file_get_contents($path);
        } finally {
            unset($zip);
            if (is_file($path)) {
                unlink($path);
            }
        }
    }

    private function getJson(string $path): array
    {
        $response = $this->httpClient->get($this->xs2eventBaseUrl . $path, [
            'headers' => $this->getXS2EventHeaders(),
            'timeout' => 30,
            'http_errors' => true
        ]);
        return json_decode($response->getBody()->getContents(), true, 512, JSON_THROW_ON_ERROR);
    }

    /**
     * Get headers for XS2Event API requests
     */
    private function getXS2EventHeaders(): array
    {
        return [
            'X-Api-Key' => $this->xs2eventApiKey,
            'Content-Type' => 'application/json',
            'Accept' => 'application/json'
        ];
    }
}
