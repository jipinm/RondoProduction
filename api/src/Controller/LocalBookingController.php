<?php

declare(strict_types=1);

namespace XS2EventProxy\Controller;

use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface as Request;
use Slim\Psr7\Response;
use XS2EventProxy\Service\BookingNotificationService;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Repository\CustomerRepository;
use XS2EventProxy\Service\EmailService;
use XS2EventProxy\Service\PriceException;
use XS2EventProxy\Service\TicketPriceService;
use XS2EventProxy\Service\XS2EventBookingBridge;
use Psr\Log\LoggerInterface;
use Exception;

class LocalBookingController
{
    private BookingRepository $bookingRepository;
    private CustomerRepository $customerRepository;
    private EmailService $emailService;
    private XS2EventBookingBridge $xs2eventBridge;
    private LoggerInterface $logger;
    private TicketPriceService $priceService;

    public function __construct(
        BookingRepository $bookingRepository,
        CustomerRepository $customerRepository,
        EmailService $emailService,
        XS2EventBookingBridge $xs2eventBridge,
        LoggerInterface $logger,
        TicketPriceService $priceService
    ) {
        $this->bookingRepository = $bookingRepository;
        $this->customerRepository = $customerRepository;
        $this->emailService = $emailService;
        $this->xs2eventBridge = $xs2eventBridge;
        $this->logger = $logger;
        $this->priceService = $priceService;
    }

    /**
     * Create or retrieve one durable pending order before checkout/payment.
     * POST /api/v1/local-bookings/pending
     */
    public function createPendingOrder(Request $request, Response $response): ResponseInterface
    {
        try {
            $data = $request->getParsedBody();
            $orderKey = trim((string)($data['order_key'] ?? ''));
            $required = ['customer_email', 'event_name', 'event_date', 'total_amount', 'currency', 'ticket_count'];
            foreach ($required as $field) {
                if (!array_key_exists($field, $data) || $data[$field] === null || $data[$field] === '') {
                    return $this->errorResponse($response, "Missing required field: {$field}", 400);
                }
            }
            if ($orderKey === '') {
                $orderKey = 'ord_' . bin2hex(random_bytes(16));
            }
            if (!preg_match('/^(ord_[A-Za-z0-9_-]+|[A-Za-z0-9_-]{8,64})$/', $orderKey)) {
                return $this->errorResponse($response, 'Invalid order_key format', 400);
            }
            $customerEmail = trim((string)$data['customer_email']);
            if (!filter_var($customerEmail, FILTER_VALIDATE_EMAIL) || strlen($customerEmail) > 254) {
                return $this->errorResponse($response, 'Invalid customer email', 400);
            }
            $ticketCount = (int)$data['ticket_count'];
            if ($ticketCount < 1 || $ticketCount > 100) {
                return $this->errorResponse($response, 'Invalid ticket count', 400);
            }
            if (strlen((string)$data['event_name']) > 255) {
                return $this->errorResponse($response, 'Invalid event name', 400);
            }
            $serverParams = $request->getServerParams();
            $remoteAddress = trim((string)($serverParams['REMOTE_ADDR'] ?? '127.0.0.1'));
            $ipHash = hash('sha256', $remoteAddress);
            if (!$this->bookingRepository->checkPendingOrderRateLimit($ipHash, 30)) {
                return $this->errorResponse($response, 'Too many pending order requests', 429);
            }
            $this->bookingRepository->recordPendingOrderAttempt($ipHash, $orderKey);

            $existing = $this->bookingRepository->findByOrderKey($orderKey);
            if ($existing) {
                $currency = strtoupper(trim((string)$data['currency']));
                $amountMinor = $this->amountToMinorUnits((string)$data['total_amount'], $currency);
                $customerId = (int)($request->getAttribute('customer_id') ?? 0);
                if (
                    $customerId <= 0
                    || (int)$existing['customer_user_id'] !== $customerId
                ) {
                    return $this->errorResponse($response, 'Forbidden', 403);
                }
                if (
                    strtoupper((string)$existing['currency']) !== $currency
                    || (int)($existing['amount_minor_units'] ?? 0) !== $amountMinor
                ) {
                    return $this->errorResponse($response, 'Order key already exists with a different immutable amount or currency', 409);
                }
                $reservationUpdate = [];
                if (!empty($data['reservation_id'])) {
                    $this->priceService->verifyReservation((string)$data['reservation_id'], $existing['ticket_info']);
                    $reservationUpdate = [
                        'api_reservation_id' => (string)$data['reservation_id'],
                        'reservation_status' => 'active',
                        'reservation_valid_until' => $data['reservation_valid_until'] ?? null,
                        'reservation_response' => isset($data['reservation_response']) && is_array($data['reservation_response'])
                            ? json_encode([
                                'reservation_id' => $data['reservation_response']['reservation_id'] ?? $data['reservation_id'],
                                'valid_until' => $data['reservation_response']['valid_until'] ?? ($data['reservation_valid_until'] ?? null),
                                'status' => $data['reservation_response']['status'] ?? 'active'
                            ])
                            : null
                    ];
                    $this->bookingRepository->update((int)$existing['id'], $reservationUpdate);
                }
                $response->getBody()->write(json_encode([
                    'success' => true,
                    'data' => [
                        'booking_id' => (int)$existing['id'],
                        'booking_reference' => $existing['booking_reference'],
                        'order_key' => $orderKey,
                        'status' => $existing['status'],
                        'payment_status' => $existing['payment_status'],
                        'supplier_booking_status' => $existing['supplier_booking_status'] ?? 'not_started',
                        'idempotent_reuse' => true
                    ]
                ]));
                return $response->withHeader('Content-Type', 'application/json');
            }

            $customerEmail = trim((string)$data['customer_email']);
            $customerIdFromAuth = (int)($request->getAttribute('customer_id') ?? 0);
            $authenticatedEmail = strtolower(trim((string)($request->getAttribute('customer_email') ?? '')));
            if (
                $customerIdFromAuth <= 0
                || $authenticatedEmail !== strtolower($customerEmail)
            ) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }
            $customer = $this->customerRepository->findByEmail($customerEmail);
            if (!$customer) {
                $customerId = $this->customerRepository->create([
                    'first_name' => $data['customer_first_name'] ?? 'Guest',
                    'last_name' => $data['customer_last_name'] ?? 'Customer',
                    'email' => $customerEmail,
                    'phone' => $data['customer_phone'] ?? '',
                    'password_hash' => '',
                    'status' => 'active',
                    'email_verified' => true
                ]);
            } else {
                $customerId = (int)$customer['id'];
            }

            $currency = strtoupper(trim((string)$data['currency']));
            $amountMinor = $this->amountToMinorUnits((string)$data['total_amount'], $currency);
            // The browser's total is only accepted if it matches the price worked out here
            $priced = $this->priceService->verifyTotal($data['ticket_info'] ?? null, $currency, $amountMinor);
            if (!empty($data['reservation_id'])) {
                $this->priceService->verifyReservation((string)$data['reservation_id'], $priced['items']);
            }
            $bookingReference = 'BK-' . date('Y') . '-' . strtoupper(bin2hex(random_bytes(4)));
            $bookingId = $this->bookingRepository->create([
                'booking_reference' => $bookingReference,
                'api_reservation_id' => $data['reservation_id'] ?? null,
                'customer_user_id' => $customerId,
                'event_name' => $data['event_name'],
                'event_id' => $data['event_id'] ?? null,
                'event_date' => $data['event_date'],
                'venue_name' => $data['venue_name'] ?? null,
                'venue_id' => $data['venue_id'] ?? null,
                'sport_type' => $data['sport_type'] ?? null,
                'tournament_name' => $data['tournament_name'] ?? null,
                'total_amount' => round($amountMinor / $this->currencyExponentDivisor($currency), 2),
                'currency' => $currency,
                'ticket_count' => $priced['ticket_count'],
                'seat_info' => $data['seat_info'] ?? null,
                'ticket_info' => $priced['items'],
                'category_name' => $data['category_name'] ?? null,
                'event_start_time' => $data['event_start_time'] ?? $data['event_date'],
                'customer_notes' => $data['customer_notes'] ?? null,
                'source' => 'website',
                'payment_status' => 'pending',
                'status' => 'pending',
                'payment_completed_at' => null,
                'hospitality_total' => 0,
                'order_key' => $orderKey,
                'amount_minor_units' => $amountMinor,
                'reservation_status' => !empty($data['reservation_id']) ? 'active' : 'not_created',
                'reservation_valid_until' => $data['reservation_valid_until'] ?? null,
                'reservation_response' => isset($data['reservation_response']) && is_array($data['reservation_response'])
                    ? json_encode([
                        'reservation_id' => $data['reservation_response']['reservation_id'] ?? ($data['reservation_id'] ?? null),
                        'valid_until' => $data['reservation_response']['valid_until'] ?? ($data['reservation_valid_until'] ?? null),
                        'status' => $data['reservation_response']['status'] ?? null
                    ])
                    : null,
                'customer_payment_status' => 'not_started',
                'supplier_booking_status' => 'not_started',
                'ticket_fulfillment_status' => 'pending'
            ]);

            $response->getBody()->write(json_encode([
                'success' => true,
                'data' => [
                    'booking_id' => $bookingId,
                    'booking_reference' => $bookingReference,
                    'order_key' => $orderKey,
                    'status' => 'pending',
                    'payment_status' => 'pending',
                    'supplier_booking_status' => 'not_started',
                    'idempotent_reuse' => false
                ]
            ]));
            return $response->withHeader('Content-Type', 'application/json')->withStatus(201);
        } catch (PriceException $e) {
            return $this->errorResponse($response, $e->getMessage(), $e->getCode());
        } catch (\InvalidArgumentException $e) {
            return $this->errorResponse($response, $e->getMessage(), 400);
        } catch (\Throwable $e) {
            if (isset($orderKey) && $orderKey !== '') {
                $existing = $this->bookingRepository->findByOrderKey($orderKey);
                if ($existing) {
                    $customerId = (int)($request->getAttribute('customer_id') ?? 0);
                    if ($customerId <= 0 || (int)$existing['customer_user_id'] !== $customerId) {
                        return $this->errorResponse($response, 'Forbidden', 403);
                    }
                    $currency = strtoupper(trim((string)($data['currency'] ?? '')));
                    $amountMinor = $this->amountToMinorUnits((string)($data['total_amount'] ?? '0'), $currency);
                    if (
                        $currency !== strtoupper((string)$existing['currency'])
                        || $amountMinor !== (int)($existing['amount_minor_units'] ?? 0)
                    ) {
                        return $this->errorResponse($response, 'Order key already exists with a different immutable amount or currency', 409);
                    }
                    $response->getBody()->write(json_encode([
                        'success' => true,
                        'data' => [
                            'booking_id' => (int)$existing['id'],
                            'booking_reference' => $existing['booking_reference'],
                            'order_key' => $orderKey,
                            'status' => $existing['status'],
                            'payment_status' => $existing['payment_status'],
                            'supplier_booking_status' => $existing['supplier_booking_status'] ?? 'not_started',
                            'idempotent_reuse' => true
                        ]
                    ]));
                    return $response->withHeader('Content-Type', 'application/json');
                }
            }
            $this->logger->error('Failed to create pending order', ['error' => $e->getMessage()]);
            return $this->errorResponse($response, 'Failed to create pending order', 500);
        }
    }

    private function currencyExponentDivisor(string $currency): float
    {
        $zeroDecimal = ['JPY', 'KRW', 'VND', 'XAF', 'XOF', 'XPF'];
        $threeDecimal = ['BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND'];
        if (in_array($currency, $zeroDecimal, true)) return 1;
        if (in_array($currency, $threeDecimal, true)) return 1000;
        return 100;
    }

    private function amountToMinorUnits(string $amount, string $currency): int
    {
        $divisor = $this->currencyExponentDivisor($currency);
        $normalized = trim($amount);
        if (!preg_match('/^(?:0|[1-9]\d*)(?:\.\d+)?$/', $normalized)) {
            throw new \InvalidArgumentException('Invalid decimal amount');
        }
        $parts = array_pad(explode('.', $normalized, 2), 2, '');
        $whole = $parts[0];
        $fraction = $parts[1];
        $exponent = $divisor == 1 ? 0 : ($divisor == 1000 ? 3 : 2);
        if (strlen($fraction) > $exponent) {
            throw new \InvalidArgumentException('Amount exceeds currency precision');
        }
        $fraction = str_pad(substr($fraction, 0, $exponent), $exponent, '0');
        return ((int)$whole * (10 ** $exponent)) + ($exponent > 0 ? (int)$fraction : 0);
    }

    /**
     * Create a booking in local database
     * POST /api/v1/local-bookings
     */
    public function createBooking(Request $request, Response $response): ResponseInterface
    {
        try {
            $data = $request->getParsedBody();
            $claimedCompleted = in_array((string)($data['payment_status'] ?? ''), ['completed', 'succeeded', 'paid'], true);
            if ($claimedCompleted) {
                $orderKey = trim((string)($data['order_key'] ?? ''));
                $paymentIntentId = trim((string)($data['payment_intent_id'] ?? ''));
                if ($orderKey === '' || $paymentIntentId === '') {
                    return $this->errorResponse(
                        $response,
                        'Payment success must be established from the server-owned pending order and Stripe webhook',
                        409
                    );
                }
                $existing = $this->bookingRepository->findByOrderKey($orderKey);
                if (!$existing) {
                    return $this->errorResponse($response, 'Pending order not found', 404);
                }
                $secret = $_ENV['STRIPE_SECRET_KEY'] ?? '';
                if ($secret === '') {
                    return $this->errorResponse($response, 'Stripe verification is not configured', 503);
                }
                \Stripe\Stripe::setApiKey($secret);
                try {
                    $intent = \Stripe\PaymentIntent::retrieve($paymentIntentId);
                } catch (\Throwable $e) {
                    $this->logger->warning('Stripe PaymentIntent verification failed', [
                        'booking_id' => $existing['id'],
                        'payment_intent_id' => $paymentIntentId
                    ]);
                    return $this->errorResponse($response, 'Payment could not be verified', 409);
                }
                $intentBookingId = (string)($intent->metadata['booking_id'] ?? '');
                if (
                    $intentBookingId !== (string)$existing['id']
                    || (int)$intent->amount !== (int)($existing['amount_minor_units'] ?? $intent->amount)
                    || strtolower((string)$intent->currency) !== strtolower((string)$existing['currency'])
                    || !in_array((string)$intent->status, ['succeeded', 'requires_capture'], true)
                ) {
                    return $this->errorResponse($response, 'Stripe PaymentIntent does not match the pending order', 409);
                }
                $this->bookingRepository->update((int)$existing['id'], [
                    'payment_intent_id' => $paymentIntentId,
                    'payment_reference' => $paymentIntentId,
                    'customer_payment_status' => $intent->status === 'requires_capture' ? 'authorized' : 'captured',
                    'payment_status' => $intent->status === 'succeeded' ? 'completed' : 'pending',
                    'payment_completed_at' => $intent->status === 'succeeded' ? date('Y-m-d H:i:s') : null,
                    'updated_at' => date('Y-m-d H:i:s')
                ]);
                $response->getBody()->write(json_encode([
                    'success' => true,
                    'data' => [
                        'booking_id' => (int)$existing['id'],
                        'booking_reference' => $existing['booking_reference'],
                        'payment_status' => $intent->status === 'succeeded' ? 'completed' : 'pending',
                        'customer_payment_status' => $intent->status === 'requires_capture' ? 'authorized' : 'captured',
                        'supplier_booking_status' => $existing['supplier_booking_status'] ?? 'not_started'
                    ]
                ]));
                return $response->withHeader('Content-Type', 'application/json')->withStatus(200);
            }

            $orderKey = trim((string)($data['order_key'] ?? ''));
            if ($orderKey === '') {
                return $this->errorResponse(
                    $response,
                    'A server-created order_key is required; do not create legacy duplicate bookings',
                    409
                );
            }
            $existing = $this->bookingRepository->findByOrderKey($orderKey);
            if ($existing) {
                $response->getBody()->write(json_encode([
                    'success' => true,
                    'data' => [
                        'booking_id' => (int)$existing['id'],
                        'booking_reference' => $existing['booking_reference'],
                        'api_reservation_id' => $existing['api_reservation_id'],
                        'status' => $existing['status'],
                        'payment_status' => $existing['payment_status'],
                        'supplier_booking_status' => $existing['supplier_booking_status'] ?? 'not_started',
                        'idempotent_reuse' => true
                    ]
                ]));
                return $response->withHeader('Content-Type', 'application/json');
            }
            
            // Validate required fields
            $requiredFields = [
                'customer_email',
                'event_name', 
                'event_date',
                'total_amount',
                'ticket_count'
            ];
            
            foreach ($requiredFields as $field) {
                if (!isset($data[$field]) || empty($data[$field])) {
                    return $this->errorResponse($response, "Missing required field: $field", 400);
                }
            }

            // Find or create customer
            $customerEmail = $data['customer_email'];
            $customer = $this->customerRepository->findByEmail($customerEmail);
            
            if (!$customer) {
                // Create a guest customer account
                $customerId = $this->customerRepository->create([
                    'first_name' => $data['customer_first_name'] ?? 'Guest',
                    'last_name' => $data['customer_last_name'] ?? 'Customer', 
                    'email' => $customerEmail,
                    'phone' => $data['customer_phone'] ?? '',
                    'password_hash' => '', // Empty for guest accounts
                    'status' => 'active',
                    'email_verified' => true
                ]);
            } else {
                $customerId = $customer['id'];
            }

            // Generate booking reference
            $bookingReference = 'BK-' . date('Y') . '-' . str_pad((string)rand(1, 999999), 6, '0', STR_PAD_LEFT);

            // Prepare booking data
            $bookingData = [
                'booking_reference' => $bookingReference,
                'api_reservation_id' => $data['reservation_id'] ?? null,
                'customer_user_id' => $customerId,
                'event_name' => $data['event_name'],
                'event_id' => $data['event_id'] ?? null,
                'event_date' => $data['event_date'],
                'venue_name' => $data['venue_name'] ?? null,
                'venue_id' => $data['venue_id'] ?? null,
                'sport_type' => $data['sport_type'] ?? null,
                'tournament_name' => $data['tournament_name'] ?? null,
                'total_amount' => (float)$data['total_amount'],
                'currency' => $data['currency'] ?? 'USD',
                'ticket_count' => (int)$data['ticket_count'],
                'seat_info' => $data['seat_info'] ?? null,
                'ticket_info' => $data['ticket_info'] ?? null,
                'category_name' => $data['category_name'] ?? null,
                'event_start_time' => $data['event_start_time'] ?? $data['event_date'],
                'customer_notes' => $data['customer_notes'] ?? null,
                'source' => 'website',
                // Payment fields
                'payment_method' => $data['payment_method'] ?? null,
                'payment_reference' => $data['payment_reference'] ?? null,
                'payment_intent_id' => $data['payment_intent_id'] ?? null,
                'stripe_payment_method_id' => $data['stripe_payment_method_id'] ?? null,
                'stripe_customer_id' => $data['stripe_customer_id'] ?? null,
                'stripe_charge_id' => $data['stripe_charge_id'] ?? null,
                'payment_gateway_response' => $this->safePaymentGatewaySnapshot($data),
                'payment_gateway_fee' => isset($data['payment_gateway_fee']) ? (float)$data['payment_gateway_fee'] : null,
                'payment_status' => $data['payment_status'] ?? 'pending',
                'status' => 'pending',
                'payment_completed_at' => $this->convertToMySQLDateTime($data['payment_completed_at'] ?? null) ?? 
                                        (($data['payment_status'] ?? 'pending') === 'completed' ? date('Y-m-d H:i:s') : null),
                'hospitality_total' => isset($data['hospitality_total']) ? (float)$data['hospitality_total'] : 0.00
            ];

            // Create the booking
            $bookingId = $this->bookingRepository->create($bookingData);

            // Save hospitality services if provided
            $hospitalitiesData = $data['hospitalities'] ?? [];
            if (!empty($hospitalitiesData)) {
                $this->bookingRepository->saveBookingHospitalities($bookingId, $hospitalitiesData);
                $this->logger->info('Booking hospitalities saved', [
                    'booking_id' => $bookingId,
                    'hospitality_count' => count($hospitalitiesData),
                    'hospitality_total' => $bookingData['hospitality_total']
                ]);
            }

            $this->logger->info('Local booking created successfully', [
                'booking_id' => $bookingId,
                'booking_reference' => $bookingReference,
                'customer_email' => $customerEmail,
                'total_amount' => $bookingData['total_amount'],
                'hospitality_total' => $bookingData['hospitality_total'],
                'payment_status' => $bookingData['payment_status'],
                'status' => $bookingData['status'],
                'payment_reference' => $bookingData['payment_reference'] ?? null,
                'payment_intent_id' => $bookingData['payment_intent_id'] ?? null,
                'stripe_payment_method_id' => $bookingData['stripe_payment_method_id'] ?? null,
                'stripe_customer_id' => $bookingData['stripe_customer_id'] ?? null,
                'stripe_charge_id' => $bookingData['stripe_charge_id'] ?? null,
                'payment_completed_at' => $bookingData['payment_completed_at'] ?? null
            ]);

            $responseData = [
                'success' => true,
                'data' => [
                    'booking_id' => $bookingId,
                    'booking_reference' => $bookingReference,
                    'api_reservation_id' => $bookingData['api_reservation_id'],
                    'customer_id' => $customerId,
                    'status' => $bookingData['status'],
                    'payment_status' => $bookingData['payment_status'],
                    'payment_reference' => $bookingData['payment_reference'],
                    'payment_intent_id' => $bookingData['payment_intent_id'],
                    'payment_method' => $bookingData['payment_method'],
                    'total_amount' => $bookingData['total_amount'],
                    'currency' => $bookingData['currency'],
                    'event_name' => $bookingData['event_name']
                ]
            ];

            $response->getBody()->write(json_encode($responseData));
            return $response
                ->withHeader('Content-Type', 'application/json')
                ->withStatus(201);

        } catch (Exception $e) {
            $this->logger->error('Failed to create local booking', [
                'error' => $e->getMessage(),
                'booking_reference_present' => isset($bookingReference),
                'order_key_present' => isset($orderKey)
            ]);

            return $this->errorResponse($response, 'Unable to create booking', 500);
        }
    }

    /**
     * Update booking payment status
     * PUT /api/v1/local-bookings/{id}/payment-status
     */
    public function updatePaymentStatus(Request $request, Response $response, array $args): ResponseInterface
    {
        try {
            $bookingId = (int)$args['id'];
            $data = $request->getParsedBody();
            $booking = $this->bookingRepository->findById($bookingId);
            if (!$booking) {
                return $this->errorResponse($response, 'Booking not found', 404);
            }
            $customerId = (int)($request->getAttribute('customer_id') ?? 0);
            if ($customerId <= 0 || (int)$booking['customer_user_id'] !== $customerId) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }
            $response->getBody()->write(json_encode([
                'success' => true,
                'data' => [
                    'booking_id' => $bookingId,
                    'payment_status' => $booking['payment_status'],
                    'booking_status' => $booking['status'],
                    'supplier_booking_status' => $booking['supplier_booking_status'] ?? 'not_started',
                    'message' => 'Payment state is server-verified through Stripe webhooks.'
                ]
            ]));
            return $response
                ->withHeader('Content-Type', 'application/json')
                ->withStatus(200);

        } catch (Exception $e) {
            $this->logger->error('Failed to update booking payment status', [
                'booking_id' => $bookingId ?? null,
                'error' => $e->getMessage()
            ]);

            return $this->errorResponse($response, 'Unable to update booking payment state', 500);
        }
    }

    /**
     * Get booking details
     * GET /api/v1/local-bookings/{id}
     */
    public function getBooking(Request $request, Response $response, array $args): ResponseInterface
    {
        try {
            $bookingId = (int)$args['id'];
            
            $booking = $this->bookingRepository->findById($bookingId);
            if (!$booking) {
                return $this->errorResponse($response, 'Booking not found', 404);
            }
            $customerId = (int)($request->getAttribute('customer_id') ?? 0);
            if ($customerId <= 0 || (int)$booking['customer_user_id'] !== $customerId) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }

            // Get hospitalities for this booking
            $hospitalities = $this->bookingRepository->getBookingHospitalities($bookingId);
            $booking['hospitalities'] = $hospitalities;
            $booking['customer_state'] = (new BookingNotificationService($this->bookingRepository))->customerState($booking);
            // Internal to staff
            foreach (['admin_notes', 'manual_review_reason', 'modified_by', 'commission_amount', 'xs2event_last_error',
                'xs2event_response_data', 'payment_gateway_response', 'payment_gateway_fee'] as $internal) {
                unset($booking[$internal]);
            }

            $responseData = [
                'success' => true,
                'data' => $booking
            ];

            $response->getBody()->write(json_encode($responseData));
            return $response
                ->withHeader('Content-Type', 'application/json')
                ->withStatus(200);

        } catch (Exception $e) {
            $this->logger->error('Failed to get booking', [
                'booking_id' => $bookingId ?? null,
                'error' => $e->getMessage()
            ]);

            return $this->errorResponse($response, 'Unable to retrieve booking', 500);
        }
    }

    public function getAuthenticatedCustomerBookings(Request $request, Response $response): ResponseInterface
    {
        try {
            $customerId = (int)($request->getAttribute('customer_id') ?? 0);
            if ($customerId <= 0) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }
            $queryParams = $request->getQueryParams();
            $page = max(1, (int)($queryParams['page'] ?? 1));
            $limit = min(50, max(1, (int)($queryParams['limit'] ?? 10)));
            $status = isset($queryParams['status']) ? (string)$queryParams['status'] : null;
            $bookings = $this->bookingRepository->findByCustomerId($customerId, [
                'page' => $page,
                'limit' => $limit,
                'status' => $status
            ]);
            foreach ($bookings as &$booking) {
                $booking['eticket_available'] = ($booking['eticket_status'] ?? 'pending') === 'available'
                    && !BookingNotificationService::isClosed($booking);
            }
            unset($booking);
            $response->getBody()->write(json_encode([
                'success' => true,
                'data' => $bookings,
                'pagination' => [
                    'page' => $page,
                    'limit' => $limit,
                    'total' => count($bookings)
                ]
            ]));
            return $response->withHeader('Content-Type', 'application/json');
        } catch (\Throwable $e) {
            $this->logger->error('Failed to retrieve authenticated customer bookings');
            return $this->errorResponse($response, 'Unable to retrieve bookings', 500);
        }
    }

    /**
     * Get customer bookings from local database
     * GET /api/v1/local-bookings/customer/{customer_email}
     */
    public function getCustomerBookings(Request $request, Response $response, array $args): ResponseInterface
    {
        try {
            $customerEmail = $args['customer_email'] ?? null;
            
            if (!$customerEmail) {
                return $this->errorResponse($response, 'Customer email is required', 400);
            }
            $authenticatedEmail = strtolower(trim((string)($request->getAttribute('customer_email') ?? '')));
            if ($authenticatedEmail === '' || $authenticatedEmail !== strtolower(trim((string)$customerEmail))) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }

            // Find customer first
            $customer = $this->customerRepository->findByEmail($customerEmail);
            if (!$customer) {
                return $this->errorResponse($response, 'Customer not found', 404);
            }

            // Get query parameters for filtering and pagination
            $queryParams = $request->getQueryParams();
            $page = max(1, (int)($queryParams['page'] ?? 1));
            $limit = min(50, max(1, (int)($queryParams['limit'] ?? 10)));
            $status = $queryParams['status'] ?? null;
            
            // Get bookings for this customer
            $bookings = $this->bookingRepository->findByCustomerId($customer['id'], [
                'page' => $page,
                'limit' => $limit,
                'status' => $status
            ]);

            // Format the bookings for frontend consumption
            $formattedBookings = [];
            foreach ($bookings as $booking) {
                // Get hospitalities for this booking
                $hospitalities = $this->bookingRepository->getBookingHospitalities((int)$booking['id']);
                
                $formattedBookings[] = [
                    'id' => $booking['id'],
                    'booking_id' => $booking['booking_reference'],
                    'booking_reference' => $booking['booking_reference'],
                    'api_booking_id' => $booking['api_booking_id'],
                    'api_reservation_id' => $booking['api_reservation_id'],
                    'event_name' => $booking['event_name'],
                    'event_date' => $booking['event_date'],
                    'venue' => $booking['venue_name'] ?? 'TBD',
                    'venue_name' => $booking['venue_name'],
                    'seat_type' => $booking['category_name'] ?? 'General',
                    'category_name' => $booking['category_name'],
                    'quantity' => $booking['ticket_count'],
                    'ticket_count' => $booking['ticket_count'],
                    'total_amount' => (float)$booking['total_amount'],
                    'hospitality_total' => (float)($booking['hospitality_total'] ?? 0),
                    'currency' => $booking['currency'],
                    'status' => $booking['status'],
                    'payment_status' => $booking['payment_status'],
                    'payment_method' => $booking['payment_method'],
                    'payment_reference' => $booking['payment_reference'],
                    'sport_type' => $booking['sport_type'],
                    'tournament_name' => $booking['tournament_name'],
                    'booking_date' => $booking['booking_date'],
                    'confirmed_at' => $booking['confirmed_at'],
                    'cancelled_at' => $booking['cancelled_at'],
                    'customer_notes' => $booking['customer_notes'],
                    'seat_info' => $booking['seat_info'] ? json_decode($booking['seat_info'], true) : null,
                    'ticket_info' => $booking['ticket_info'] ? json_decode($booking['ticket_info'], true) : null,
                    // Hospitality services
                    'hospitalities' => $hospitalities,
                    // E-Ticket fields
                    'eticket_status' => $booking['eticket_status'] ?? 'pending',
                    'eticket_available' => ($booking['eticket_status'] ?? 'pending') === 'available'
                        && !BookingNotificationService::isClosed($booking),
                    'eticket_available_date' => $booking['eticket_available_date'] ?? null,
                    'download_count' => (int)($booking['download_count'] ?? 0),
                    'xs2event_booking_status' => $booking['xs2event_booking_status'] ?? null,
                    'xs2event_booking_code' => $booking['xs2event_booking_code'] ?? null,
                    // Cancellation fields - include for all cancellation request statuses
                    'cancellation_status' => $booking['cancellation_request_status'] ?? $booking['cancellation_status'] ?? null,
                    'cancellation_date' => $booking['cancellation_date'] ?? null,
                    'cancellation_request_id' => $booking['cancellation_request_id'] ?? null,
                    'cancellation_request_date' => $booking['cancellation_request_date'] ?? null,
                    'cancellation_reason' => $booking['cancellation_reason'] ?? null
                ];
            }

            $responseData = [
                'success' => true,
                'data' => $formattedBookings,
                'pagination' => [
                    'page' => $page,
                    'limit' => $limit,
                    'total' => count($formattedBookings)
                ],
                'customer' => [
                    'id' => $customer['id'],
                    'email' => $customer['email'],
                    'first_name' => $customer['first_name'],
                    'last_name' => $customer['last_name']
                ]
            ];

            $response->getBody()->write(json_encode($responseData));
            return $response
                ->withHeader('Content-Type', 'application/json')
                ->withStatus(200);

        } catch (Exception $e) {
            $this->logger->error('Failed to get customer bookings', [
                'error' => $e->getMessage()
            ]);

            return $this->errorResponse($response, 'Unable to retrieve booking data', 500);
        }
    }

    /**
     * Convert ISO 8601 datetime to MySQL datetime format
     * @param string|null $datetime ISO 8601 datetime string (e.g., '2025-10-20T22:05:17.000Z')
     * @return string|null MySQL datetime format (e.g., '2025-10-20 22:05:17') or null
     */
    private function safePaymentGatewaySnapshot(array $data): string
    {
        $snapshot = [
            'payment_intent_id' => is_string($data['payment_intent_id'] ?? null) ? $data['payment_intent_id'] : null,
            'status' => is_string($data['payment_status'] ?? null) ? $data['payment_status'] : null,
            'currency' => is_string($data['currency'] ?? null) ? strtoupper($data['currency']) : null,
            'amount_present' => isset($data['total_amount'])
        ];
        return json_encode($snapshot, JSON_UNESCAPED_SLASHES);
    }

    private function convertToMySQLDateTime(?string $datetime): ?string
    {
        if (empty($datetime)) {
            return null;
        }

        try {
            // Parse ISO 8601 datetime and convert to MySQL format
            $dateTime = new \DateTime($datetime);
            return $dateTime->format('Y-m-d H:i:s');
        } catch (\Exception $e) {
            $this->logger->warning('Failed to convert datetime format', [
                'input' => $datetime,
                'error' => $e->getMessage()
            ]);
            return null;
        }
    }

    private function errorResponse(Response $response, string $message, int $statusCode): ResponseInterface
    {
        $errorData = [
            'success' => false,
            'error' => $message,
            'code' => $statusCode
        ];

        $response->getBody()->write(json_encode($errorData));
        return $response
            ->withHeader('Content-Type', 'application/json')
            ->withStatus($statusCode);
    }
}