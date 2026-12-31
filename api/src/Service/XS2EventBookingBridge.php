<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

use GuzzleHttp\Client;
use GuzzleHttp\Exception\RequestException;
use Psr\Log\LoggerInterface;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Exception\ApiException;

/**
 * XS2Event Booking Bridge Service
 * 
 * Bridges local bookings with XS2Event API system.
 * Handles the complete flow: Reservation → Guest Data → Booking → Tickets
 */
class XS2EventBookingBridge
{
    private const MAX_SYNC_ATTEMPTS = 3;
    private const SYNC_RETRY_DELAY = 5; // seconds

    public function __construct(
        private LoggerInterface $logger,
        private BookingRepository $bookingRepository,
        private Client $httpClient,
        private string $xs2eventBaseUrl,
        private string $xs2eventApiKey
    ) {
        $this->xs2eventBaseUrl = rtrim($xs2eventBaseUrl, '/');
    }

    /**
     * Main entry point: Process booking after successful payment
     * 
     * @param int $localBookingId Local database booking ID
     * @return array XS2Event booking data
     * @throws ApiException
     */
    public function processBookingAfterPayment(int $localBookingId): array
    {
        $this->logger->info('Starting XS2Event booking process', [
            'booking_id' => $localBookingId
        ]);

        try {
            // Get local booking data
            $booking = $this->bookingRepository->getBookingById($localBookingId);
            
            if (!$booking) {
                throw new ApiException('Booking not found', 404);
            }

            // Check if already synced
            if (!empty($booking['api_booking_id'])) {
                $this->logger->warning('Booking already synced with XS2Event', [
                    'booking_id' => $localBookingId,
                    'api_booking_id' => $booking['api_booking_id']
                ]);
                return ['api_booking_id' => $booking['api_booking_id'], 'status' => 'already_synced'];
            }

            // Update sync attempts
            $syncAttempts = (int)($booking['xs2event_sync_attempts'] ?? 0) + 1;
            $this->bookingRepository->updateXS2EventSyncAttempt($localBookingId, $syncAttempts);

            // Check if reservation was already created during checkout
            $reservationId = $booking['api_reservation_id'] ?? null;
            
            if (!$reservationId) {
                // Fallback: Create XS2Event Reservation (old flow - shouldn't happen normally)
                $this->logger->warning('No reservation ID found, creating new reservation', [
                    'booking_id' => $localBookingId
                ]);
                $reservationData = $this->createXS2EventReservation($booking);
                $reservationId = $reservationData['reservation_id'] ?? null;

                if (!$reservationId) {
                    throw new ApiException('Failed to create XS2Event reservation', 500);
                }

                $this->logger->info('XS2Event reservation created', [
                    'booking_id' => $localBookingId,
                    'reservation_id' => $reservationId
                ]);

                // Submit guest data to XS2Event
                $guestDataResult = $this->submitGuestDataToXS2Event($reservationId, $booking);

                $this->logger->info('Guest data submitted to XS2Event', [
                    'booking_id' => $localBookingId,
                    'reservation_id' => $reservationId
                ]);
            } else {
                $this->logger->info('Using existing reservation ID from checkout', [
                    'booking_id' => $localBookingId,
                    'reservation_id' => $reservationId
                ]);
            }

            // Create XS2Event Booking from reservation
            $xs2eventBooking = $this->createXS2EventBooking($reservationId, $booking);
            $apiBookingId = $xs2eventBooking['booking_id'] ?? null;

            if (!$apiBookingId) {
                throw new ApiException('Failed to create XS2Event booking', 500);
            }

            $this->logger->info('XS2Event booking created successfully', [
                'booking_id' => $localBookingId,
                'api_booking_id' => $apiBookingId
            ]);

            // Step 4: Update local booking with XS2Event data
            $this->updateLocalBookingWithXS2EventData($localBookingId, $xs2eventBooking);

            return [
                'success' => true,
                'api_booking_id' => $apiBookingId,
                'reservation_id' => $reservationId,
                'xs2event_data' => $xs2eventBooking
            ];

        } catch (ApiException $e) {
            $this->logger->error('XS2Event booking process failed', [
                'booking_id' => $localBookingId,
                'error' => $e->getMessage()
            ]);

            // Store error in database
            $this->bookingRepository->updateXS2EventError($localBookingId, $e->getMessage());

            throw $e;
        } catch (\Exception $e) {
            $this->logger->error('Unexpected error in XS2Event booking process', [
                'booking_id' => $localBookingId,
                'error' => $e->getMessage()
            ]);

            $this->bookingRepository->updateXS2EventError($localBookingId, $e->getMessage());

            throw new ApiException('XS2Event booking process failed: ' . $e->getMessage(), 500);
        }
    }

    /**
     * Create XS2Event reservation
     * 
     * @param array $bookingData Local booking data
     * @return array Reservation response from XS2Event
     */
    public function createXS2EventReservation(array $bookingData): array
    {
        try {
            $reservationPayload = $this->buildReservationPayload($bookingData);

            $this->logger->debug('Creating XS2Event reservation', [
                'reservation_payload_metadata' => [
                    'ticket_count' => count($reservationPayload['tickets'] ?? []),
                    'currency' => $reservationPayload['currency'] ?? null
                ]
            ]);

            $response = $this->httpClient->post(
                $this->xs2eventBaseUrl . '/v1/reservations',
                [
                    'headers' => $this->getXS2EventHeaders(),
                    'json' => $reservationPayload,
                    'timeout' => 30
                ]
            );

            $responseData = json_decode($response->getBody()->getContents(), true);

            $this->logger->info('XS2Event reservation created', [
                'reservation_id' => $responseData['reservation_id'] ?? 'unknown',
                'response' => $responseData
            ]);

            return $responseData;

        } catch (RequestException $e) {
            $errorBody = $e->hasResponse() ? $e->getResponse()->getBody()->getContents() : '';
            
            $this->logger->error('Failed to create XS2Event reservation', [
                'error' => $e->getMessage(),
                'response_body_present' => $errorBody !== ''
            ]);

            throw new ApiException('XS2Event reservation creation failed: ' . $e->getMessage(), 500);
        }
    }

    /**
     * Submit guest data to XS2Event
     * 
     * @param string $reservationId XS2Event reservation ID
     * @param array $bookingData Local booking data
     * @return array Guest data submission response
     */
    public function submitGuestDataToXS2Event(string $reservationId, array $bookingData): array
    {
        try {
            $guestPayload = $this->buildGuestDataPayload($bookingData);

            $this->logger->debug('Submitting guest data to XS2Event', [
                'reservation_id' => $reservationId,
                'guest_field_count' => count($guestPayload)
            ]);

            $response = $this->httpClient->post(
                $this->xs2eventBaseUrl . '/v1/reservations/' . urlencode($reservationId) . '/guestdata',
                [
                    'headers' => $this->getXS2EventHeaders(),
                    'json' => $guestPayload,
                    'timeout' => 30
                ]
            );

            $responseData = json_decode($response->getBody()->getContents(), true);

            $this->logger->info('Guest data submitted successfully', [
                'reservation_id' => $reservationId
            ]);

            return $responseData;

        } catch (RequestException $e) {
            $errorBody = $e->hasResponse() ? $e->getResponse()->getBody()->getContents() : '';
            
            $this->logger->error('Failed to submit guest data', [
                'reservation_id' => $reservationId,
                'error' => $e->getMessage(),
                'response_body_present' => $errorBody !== ''
            ]);

            throw new ApiException('Guest data submission failed: ' . $e->getMessage(), 500);
        }
    }

    public function reconcileReservation(string $reservationId): array
    {
        $result = [
            'booking_found' => false,
            'booking_id' => null,
            'booking_code' => null,
            'unknown' => false,
            'http_status' => null,
        ];
        try {
            $response = $this->httpClient->get(
                $this->xs2eventBaseUrl . '/v1/bookings?' . http_build_query(['reservation_id' => $reservationId]),
                ['headers' => $this->getXS2EventHeaders(), 'timeout' => 15]
            );
            $result['http_status'] = $response->getStatusCode();
            $rawBody = $response->getBody()->getContents();
            $body = json_decode($rawBody, true);
            if (!is_array($body)) {
                $result['unknown'] = true;
                return $result;
            }
            $items = is_array($body) ? ($body['bookings'] ?? $body['data'] ?? []) : [];
            if (!is_array($items) || (!isset($body['bookings']) && !isset($body['data']) && is_array($body) && isset($body['booking_id']))) {
                $items = isset($body['booking_id']) ? [$body] : [];
            }
            foreach ($items as $item) {
                if (($item['reservation_id'] ?? $reservationId) === $reservationId && !empty($item['booking_id'])) {
                    $result['booking_found'] = true;
                    $result['booking_id'] = (string)$item['booking_id'];
                    $result['booking_code'] = $item['booking_code'] ?? null;
                    return $result;
                }
            }
            if ($result['http_status'] >= 400) {
                $result['unknown'] = true;
            }
        } catch (RequestException $e) {
            $result['unknown'] = true;
            $result['http_status'] = $e->hasResponse() ? $e->getResponse()->getStatusCode() : null;
        } catch (\Throwable $e) {
            $result['unknown'] = true;
        }

        if (!$result['booking_found'] && !$result['unknown']) {
            try {
                $response = $this->httpClient->get(
                    $this->xs2eventBaseUrl . '/v1/bookingorders/list?' . http_build_query([
                        'reservation_id' => $reservationId,
                    ]),
                    ['headers' => $this->getXS2EventHeaders(), 'timeout' => 15]
                );
                if ($response->getStatusCode() >= 400) {
                    $result['unknown'] = true;
                    $result['http_status'] = $response->getStatusCode();
                    return $result;
                }
                $body = json_decode($response->getBody()->getContents(), true);
                if (!is_array($body)) {
                    $result['unknown'] = true;
                    return $result;
                }
                $orders = $body['bookingorders'] ?? $body['data'] ?? [];
                foreach ($orders as $order) {
                    if (!empty($order['booking_id'])) {
                        $result['booking_found'] = true;
                        $result['booking_id'] = (string)$order['booking_id'];
                        $result['booking_code'] = $order['booking_code'] ?? null;
                        return $result;
                    }
                }
            } catch (\Throwable $e) {
                $result['unknown'] = true;
            }
        }
        return $result;
    }

    /**
     * Create XS2Event booking from reservation
     * 
     * @param string $reservationId XS2Event reservation ID
     * @param array $bookingData Local booking data
     * @return array Booking response from XS2Event
     */
    public function createXS2EventBooking(string $reservationId, array $bookingData): array
    {
        try {
            $bookingPayload = $this->buildBookingPayload($reservationId, $bookingData);

            $this->logger->info('Creating XS2Event booking', [
                'reservation_id' => $reservationId,
                'booking_payload_metadata' => [
                    'reservation_id' => $reservationId,
                    'ticket_count' => count($bookingPayload['tickets'] ?? []),
                    'currency' => $bookingPayload['currency'] ?? null
                ]
            ]);

            $response = $this->httpClient->post(
                $this->xs2eventBaseUrl . '/v1/bookings',
                [
                    'headers' => $this->getXS2EventHeaders(),
                    'json' => $bookingPayload,
                    'timeout' => 30
                ]
            );

            $statusCode = $response->getStatusCode();
            $responseBody = $response->getBody()->getContents();
            $responseData = json_decode($responseBody, true);
            if (!is_array($responseData) && $statusCode >= 200 && $statusCode < 300) {
                return [
                    '_http_status' => $statusCode,
                    '_classification' => 'unknown',
                    '_retryable' => false,
                    '_retry_after' => null,
                ];
            }
            if (!is_array($responseData)) {
                $responseData = [];
            }
            $classification = 'unknown';
            $retryable = false;
            if ($statusCode >= 200 && $statusCode < 300) {
                $classification = !empty($responseData['booking_id']) ? 'success' : 'unknown';
            } elseif ($statusCode === 429) {
                $classification = 'definitive_failure';
                $retryable = true;
            } elseif ($statusCode >= 400 && $statusCode < 500) {
                $classification = 'definitive_failure';
                $retryable = false;
            } elseif ($statusCode >= 500) {
                $classification = 'unknown';
                $retryable = true;
            }
            $retryAfter = $response->hasHeader('Retry-After')
                ? (int)$response->getHeaderLine('Retry-After')
                : null;
            $responseData['_http_status'] = $statusCode;
            $responseData['_classification'] = $classification;
            $responseData['_retryable'] = $retryable;
            $responseData['_retry_after'] = $retryAfter;

            $this->logger->info('XS2Event booking API response', [
                'status_code' => $statusCode,
                'booking_id' => $responseData['booking_id'] ?? 'NOT_FOUND',
                'booking_code' => $responseData['booking_code'] ?? 'NOT_FOUND',
                'reservation_id' => $reservationId
            ]);

            return $responseData;

        } catch (RequestException $e) {
            $statusCode = $e->hasResponse() ? $e->getResponse()->getStatusCode() : 'NO_RESPONSE';
            $errorBody = $e->hasResponse() ? $e->getResponse()->getBody()->getContents() : 'No response body';
            
            $this->logger->error('XS2Event booking creation failed', [
                'reservation_id' => $reservationId,
                'status_code' => $statusCode,
                'error_message' => $e->getMessage(),
                'error_response_present' => $errorBody !== ''
            ]);

            throw new ApiException('XS2Event booking creation failed: ' . $e->getMessage(), 500);
        }
    }

    /**
     * Update local booking with XS2Event data
     * 
     * @param int $localBookingId Local booking ID
     * @param array $xs2eventData XS2Event booking response data
     */
    public function updateLocalBookingWithXS2EventData(int $localBookingId, array $xs2eventData): void
    {
        try {
            // Extract fields from XS2Event response (based on official documentation)
            $apiBookingId = $xs2eventData['booking_id'] ?? null;
            $bookingCode = $xs2eventData['booking_code'] ?? null;
            $financialStatus = $xs2eventData['financial_status'] ?? 'OPEN';
            $logisticStatus = $xs2eventData['logistic_status'] ?? null;
            
            // distribution_channel is not in the booking creation response;
            // it is returned in the bookingorders response after fulfillment.
            $distributionChannel = null;

            // Update api_booking_id
            if ($apiBookingId) {
                $this->bookingRepository->updateApiBookingId($localBookingId, $apiBookingId);
            }

            // Update XS2Event status fields
            // Note: Using financial_status as booking_status for compatibility
            $this->bookingRepository->updateXS2EventStatus(
                $localBookingId,
                $financialStatus,  // financial_status from XS2Event (e.g., "OPEN")
                $logisticStatus,   // logistic_status from XS2Event (e.g., "COMPLETED")
                $distributionChannel,
                $bookingCode
            );

            $safeResponse = [
                'booking_id' => $apiBookingId,
                'booking_code' => $bookingCode,
                'financial_status' => $financialStatus,
                'logistic_status' => $logisticStatus
            ];
            $this->bookingRepository->updateXS2EventResponseData(
                $localBookingId,
                json_encode($safeResponse)
            );

            // Mark as synced
            $this->bookingRepository->updateXS2EventSyncedAt($localBookingId);

            $this->logger->info('Local booking updated with XS2Event data', [
                'booking_id' => $localBookingId,
                'api_booking_id' => $apiBookingId,
                'booking_code' => $bookingCode,
                'financial_status' => $financialStatus,
                'logistic_status' => $logisticStatus
            ]);

        } catch (\Exception $e) {
            $this->logger->error('Failed to update local booking', [
                'booking_id' => $localBookingId,
                'error' => $e->getMessage()
            ]);

            throw new ApiException('Failed to update local booking: ' . $e->getMessage(), 500);
        }
    }

    /**
     * Check if tickets are available for a booking
     *
     * Calls GET /v1/bookingorders?booking_id=in:[{id}]&logistic_status=completed
     * and returns available bookingorder items for eticket download.
     *
     * @param string $apiBookingId XS2Event booking ID
     * @return array Ticket availability data
     */
    public function checkTicketAvailability(string $apiBookingId): array
    {
        try {
            $this->logger->debug('Checking ticket availability', [
                'api_booking_id' => $apiBookingId
            ]);

            $response = $this->httpClient->get(
                $this->xs2eventBaseUrl . '/v1/bookingorders/list?' . http_build_query([
                    'booking_id'      => 'in:[' . $apiBookingId . ']',
                    'logistic_status' => 'completed',
                ]),
                [
                    'headers' => $this->getXS2EventHeaders(),
                    'timeout' => 15
                ]
            );

            $responseData = json_decode($response->getBody()->getContents(), true);
            $bookingOrders = $responseData['bookingorders'] ?? [];

            if (empty($bookingOrders)) {
                return [
                    'available'    => false,
                    'ticket_count' => 0,
                    'bookingorders' => [],
                ];
            }

            // Collect all downloadable items across all booking orders
            $downloadableItems = [];
            foreach ($bookingOrders as $order) {
                foreach ($order['items'] ?? [] as $item) {
                    if (($item['distribution_channel'] ?? '') === 'xs2event' && !empty($item['download_link'])) {
                        $downloadableItems[] = [
                            'bookingorder_id' => $order['bookingorder_id'],
                            'orderitem_id'    => $item['orderitem_id'],
                            'download_link'   => $item['download_link'],
                            'ticket_sha'      => $item['ticket_sha'] ?? null,
                        ];
                    }
                }
            }

            return [
                'available'      => !empty($downloadableItems),
                'ticket_count'   => count($downloadableItems),
                'tickets'        => $downloadableItems,
                'bookingorders'  => $bookingOrders,
            ];

        } catch (RequestException $e) {
            $this->logger->warning('Ticket availability check failed', [
                'api_booking_id' => $apiBookingId,
                'error' => $e->getMessage()
            ]);

            return [
                'available'    => false,
                'ticket_count' => 0,
                'error'        => $e->getMessage()
            ];
        }
    }

    /**
     * Sync booking status from XS2Event
     * 
     * @param int $localBookingId Local booking ID
     * @return array Updated booking status
     */
    public function syncBookingStatus(int $localBookingId): array
    {
        try {
            $booking = $this->bookingRepository->getBookingById($localBookingId);

            if (!$booking || empty($booking['api_booking_id'])) {
                throw new ApiException('Booking not found or not synced with XS2Event', 404);
            }

            $apiBookingId = $booking['api_booking_id'];

            $this->logger->debug('Syncing booking status', [
                'booking_id' => $localBookingId,
                'api_booking_id' => $apiBookingId
            ]);

            $response = $this->httpClient->get(
                $this->xs2eventBaseUrl . '/v1/bookings/' . urlencode($apiBookingId),
                [
                    'headers' => $this->getXS2EventHeaders(),
                    'timeout' => 15
                ]
            );

            $xs2eventData = json_decode($response->getBody()->getContents(), true);

            // Update local booking with latest data
            $this->updateLocalBookingWithXS2EventData($localBookingId, $xs2eventData);

            return [
                'success' => true,
                'status' => $xs2eventData['status'] ?? 'unknown',
                'logistic_status' => $xs2eventData['logistic_status'] ?? 'unknown'
            ];

        } catch (RequestException $e) {
            $this->logger->error('Booking status sync failed', [
                'booking_id' => $localBookingId,
                'error' => $e->getMessage()
            ]);

            throw new ApiException('Booking status sync failed: ' . $e->getMessage(), 500);
        }
    }

    /**
     * Build reservation payload for XS2Event API
     * @see https://docs.xs2event.com/operations/reservations_post.html
     */
    private function buildReservationPayload(array $bookingData): array
    {
        $ticketInfo = $bookingData['ticket_info'] ?? null;
        if (is_string($ticketInfo)) {
            $ticketInfo = json_decode($ticketInfo, true) ?: [];
        }

        $items = [];
        if (!empty($ticketInfo)) {
            foreach ($ticketInfo as $item) {
                if (empty($item['ticket_id'])) {
                    continue;
                }
                $items[] = [
                    'ticket_id'     => $item['ticket_id'],
                    'quantity'      => (int)($item['quantity'] ?? 1),
                    'net_rate'      => (float)($item['net_rate'] ?? $item['price'] ?? 0),
                    'currency_code' => $item['currency_code'] ?? $bookingData['currency'] ?? 'GBP',
                ];
            }
        }

        if (empty($items)) {
            throw new ApiException(
                'Cannot create XS2Event reservation: ticket_info is missing ticket_id fields. ' .
                'Ensure ticket_id, net_rate, and currency_code are stored in ticket_info when creating the booking.',
                422
            );
        }

        return [
            'items'                => $items,
            'booking_email'        => $bookingData['customer_email'] ?? $bookingData['email'] ?? '',
            'external_reference_id' => $bookingData['booking_reference'] ?? null,
        ];
    }

    /**
     * Build guest data payload for XS2Event API
     * @see https://docs.xs2event.com/operations/reservations__reservation_id__guestdata_post.html
     */
    private function buildGuestDataPayload(array $bookingData): array
    {
        // Parse stored ticket_info to get per-ticket data
        $ticketInfo = $bookingData['ticket_info'] ?? null;
        if (is_string($ticketInfo)) {
            $ticketInfo = json_decode($ticketInfo, true) ?: [];
        }

        // Parse existing guest details if stored
        $guestDetails = $bookingData['guest_details'] ?? [];
        if (is_string($guestDetails)) {
            $guestDetails = json_decode($guestDetails, true) ?: [];
        }

        // Build lead guest from customer info
        $fullName = $bookingData['customer_name'] ?? $bookingData['name'] ?? '';
        $nameParts = explode(' ', trim($fullName), 2);
        $leadGuest = [
            'first_name' => $nameParts[0] ?? '',
            'last_name'  => $nameParts[1] ?? '',
            'lead_guest' => true,
        ];

        // Add additional guests from guest_details if available
        $additionalGuests = [];
        foreach ($guestDetails as $guest) {
            $additionalGuests[] = [
                'first_name' => $guest['first_name'] ?? '',
                'last_name'  => $guest['last_name'] ?? '',
                'lead_guest' => false,
            ];
        }

        $allGuests = array_merge([$leadGuest], $additionalGuests);

        // Build items array — one entry per ticket type
        $items = [];
        if (!empty($ticketInfo)) {
            foreach ($ticketInfo as $item) {
                $ticketId  = $item['ticket_id'] ?? null;
                $quantity  = (int)($item['quantity'] ?? 1);
                $itemEntry = [
                    'quantity' => $quantity,
                    'guests'   => array_slice($allGuests, 0, $quantity),
                ];
                if ($ticketId !== null) {
                    $itemEntry['ticket_id'] = $ticketId;
                }
                $items[] = $itemEntry;
            }
        }

        // Fallback: single item with all guests if no ticket_info
        if (empty($items)) {
            $items[] = [
                'quantity' => (int)($bookingData['ticket_count'] ?? 1),
                'guests'   => $allGuests,
            ];
        }

        return ['items' => $items];
    }

    /**
     * Build booking payload for XS2Event API
     * 
     * @see https://docs.xs2event.com/operations/bookings_post.html
     */
    private function buildBookingPayload(string $reservationId, array $bookingData): array
    {
        // Use payment_intent_id as payment_reference (Stripe PI is the reference)
        $paymentReference = $bookingData['payment_intent_id'] 
                         ?? $bookingData['payment_reference'] 
                         ?? '';
        
        return [
            // REQUIRED FIELDS per XS2Event API spec
            'reservation_id' => $reservationId,
            'booking_email' => $bookingData['customer_email'] ?? $bookingData['email'] ?? '',
            'payment_method' => getenv('XS2EVENT_PAYMENT_METHOD') ?: 'invoice',
            
            // OPTIONAL FIELDS
            'payment_reference' => $paymentReference,
            'booking_reference' => $bookingData['booking_reference'] ?? null,
            'invoice_reference' => $bookingData['booking_reference'] ?? null,
            'is_test_booking' => false
        ];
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
