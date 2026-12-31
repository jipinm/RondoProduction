<?php

declare(strict_types=1);

namespace XS2EventProxy\Controller;

use Psr\Http\Message\ResponseInterface;
use Psr\Http\Message\ServerRequestInterface as Request;
use Slim\Psr7\Response;
use Stripe\Stripe;
use Stripe\Checkout\Session;
use Stripe\Event;
use Stripe\Webhook;
use Stripe\Exception\SignatureVerificationException;
use XS2EventProxy\Exception\PaymentException;
use XS2EventProxy\Repository\BookingRepository;
use XS2EventProxy\Service\BookingNotificationService;
use XS2EventProxy\Service\PriceException;
use XS2EventProxy\Service\TicketPriceService;
use XS2EventProxy\Service\RefundRecorder;
use XS2EventProxy\Service\StripePaymentSync;
use XS2EventProxy\Service\XS2EventBookingBridge;
use Psr\Log\LoggerInterface;

class PaymentController
{
    private BookingRepository $bookingRepository;
    private LoggerInterface $logger;
    private XS2EventBookingBridge $xs2eventBridge;
    private string $stripeSecretKey;
    private string $stripeWebhookSecret;
    private string $stripeCurrency;
    private string $domain;
    private bool $stripeInitialized = false;

    public function __construct(
        BookingRepository $bookingRepository,
        LoggerInterface $logger,
        XS2EventBookingBridge $xs2eventBridge,
        private ?TicketPriceService $priceService = null
    ) {
        $this->bookingRepository = $bookingRepository;
        $this->logger = $logger;
        $this->xs2eventBridge = $xs2eventBridge;
        
        // Initialize Stripe configuration
        $this->stripeSecretKey = $_ENV['STRIPE_SECRET_KEY'] ?? '';
        $this->stripeWebhookSecret = $_ENV['STRIPE_WEBHOOK_SECRET'] ?? '';
        $this->stripeCurrency = $_ENV['STRIPE_CURRENCY'] ?? 'USD';
        $this->domain = $_ENV['DOMAIN'] ?? $_ENV['FRONTEND_URL'] ?? 'https://www.rondosportstravel.com';
        
        // Only initialize Stripe if we have a valid (non-placeholder) secret key
        if (empty($this->stripeSecretKey) || $this->stripeSecretKey === 'sk_test_51234567890abcdefghijklmnopqrstuvwxyz') {
            $this->logger->warning('Stripe not initialized: Invalid or placeholder STRIPE_SECRET_KEY');
            return;
        }
        
        // Set Stripe API key
        Stripe::setApiKey($this->stripeSecretKey);
        $this->stripeInitialized = true;
        
        // Set app info for Stripe
        Stripe::setAppInfo(
            "rondo-sports-booking",
            "1.0.0",
            "https://github.com/rondo-sports/booking-system"
        );
    }

    /**
     * Create a Stripe Checkout Session for booking payment
     */
    public function createCheckoutSession(Request $request, Response $response): ResponseInterface
    {
        if (!$this->stripeInitialized) {
            return $this->errorResponse($response, 'Payment system not configured. Please contact support.', 503);
        }
        
        try {
            $data = $request->getParsedBody();
            
            // Validate required fields
            if (!isset($data['booking_id']) || !isset($data['total_amount'])) {
                return $this->errorResponse($response, 'Missing required fields: booking_id, total_amount', 400);
            }

            $bookingId = (int)$data['booking_id'];
            $totalAmount = (float)$data['total_amount'];
            $customerEmail = $data['customer_email'] ?? null;

            // Validate booking exists and is in correct state
            $booking = $this->bookingRepository->findById($bookingId);
            if (!$booking) {
                return $this->errorResponse($response, 'Booking not found', 404);
            }
            $customerId = (int)($request->getAttribute('customer_id') ?? 0);
            if ($customerId <= 0 || (int)$booking['customer_user_id'] !== $customerId) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }

            if ($booking['payment_status'] === 'paid') {
                return $this->errorResponse($response, 'Booking already paid', 400);
            }

            if (empty($booking['currency'])) {
                return $this->errorResponse($response, 'Booking currency is required', 400);
            }
            $currency = strtoupper((string)$booking['currency']);
            $amountInCents = $this->amountToMinorUnits($totalAmount, $currency);

            if ((int)($booking['amount_minor_units'] ?? 0) !== $amountInCents) {
                return $this->errorResponse($response, 'Payment amount does not match the server booking snapshot', 409);
            }
            $this->requireVerifiedPrice($booking);

            $this->logger->info('Creating checkout session with currency', [
                'booking_id' => $bookingId,
                'currency_from_booking' => $booking['currency'],
                'currency_used' => $currency
            ]);

            // Create line items for the booking
            $lineItems = [[
                'price_data' => [
                    'currency' => strtolower($currency),
                    'product_data' => [
                        'name' => "Sports Event Booking #{$bookingId}",
                        'description' => $this->getBookingDescription($booking),
                    ],
                    'unit_amount' => $amountInCents,
                ],
                'quantity' => 1,
            ]];

            // Create Stripe Checkout Session
            $sessionData = [
                'payment_method_types' => ['card'],
                'line_items' => $lineItems,
                'mode' => 'payment',
                'success_url' => $this->domain . '/payment/success?session_id={CHECKOUT_SESSION_ID}',
                'cancel_url' => $this->domain . '/payment/cancel?booking_id=' . $bookingId,
                'metadata' => [
                    'booking_id' => (string)$bookingId,
                    'customer_id' => (string)$booking['customer_id'],
                ],
                'expires_at' => time() + 1800, // 30 minutes expiration
            ];
            if (filter_var($_ENV['STRIPE_MANUAL_CAPTURE'] ?? false, FILTER_VALIDATE_BOOLEAN)) {
                $sessionData['payment_intent_data'] = ['capture_method' => 'manual'];
            }

            // Add customer email if provided
            if ($customerEmail) {
                $sessionData['customer_email'] = $customerEmail;
            }

            // Create the session
            $checkoutSession = Session::create($sessionData);

            // Update booking with Stripe session ID
            $this->bookingRepository->update($bookingId, [
                'stripe_session_id' => $checkoutSession->id,
                'payment_status' => 'pending',
                'updated_at' => date('Y-m-d H:i:s')
            ]);

            $this->logger->info('Stripe checkout session created', [
                'booking_id' => $bookingId,
                'session_id' => $checkoutSession->id,
                'amount' => $totalAmount
            ]);

            // Return the session URL
            $response->getBody()->write(json_encode([
                'success' => true,
                'data' => [
                    'checkout_url' => $checkoutSession->url,
                    'session_id' => $checkoutSession->id
                ]
            ], JSON_PRETTY_PRINT));

            return $response->withHeader('Content-Type', 'application/json');

        } catch (PriceException $e) {
            return $this->errorResponse($response, $e->getMessage(), $e->getCode());
        } catch (\InvalidArgumentException $e) {
            return $this->errorResponse($response, $e->getMessage(), 400);
        } catch (\Exception $e) {
            return $this->handleException($response, $e, 'Failed to create checkout session');
        }
    }

    /**
     * Create a Stripe Payment Intent for embedded iframe payments
     */
    public function createPaymentIntent(Request $request, Response $response): ResponseInterface
    {
        if (!$this->stripeInitialized) {
            return $this->errorResponse($response, 'Payment system not configured. Please contact support.', 503);
        }
        
        try {
            $data = $request->getParsedBody();
            
            // Payment must always point to a server-created pending order.
            if (!isset($data['booking_id']) || !isset($data['total_amount'])) {
                return $this->errorResponse($response, 'Missing required fields: booking_id, total_amount', 400);
            }

            $bookingId = isset($data['booking_id']) ? (int)$data['booking_id'] : null;
            $totalAmount = (float)$data['total_amount'];
            $customerEmail = $data['customer_email'] ?? null;
            $currency = $data['currency'] ?? null; // Accept currency from request

            // Only validate booking if booking_id is provided
            $booking = null;
            if ($bookingId) {
                $booking = $this->bookingRepository->findById($bookingId);
                
                if (!$booking) {
                    return $this->errorResponse($response, 'Booking not found', 404);
                }
                $customerId = (int)($request->getAttribute('customer_id') ?? 0);
                if ($customerId <= 0 || (int)$booking['customer_user_id'] !== $customerId) {
                    return $this->errorResponse($response, 'Forbidden', 403);
                }

                // Check if already paid
                if ($booking['payment_status'] === 'completed') {
                    return $this->errorResponse($response, 'Booking already paid', 400);
                }
                
                // Use currency from booking if not provided in request
                if (!$currency) {
                    if (empty($booking['currency'])) {
                        return $this->errorResponse($response, 'Booking currency is required', 400);
                    }
                    $currency = $booking['currency'];
                }
            } else {
                return $this->errorResponse($response, 'A server-created pending booking is required', 400);
            }

            $currency = strtoupper($currency);
            $amountInCents = $this->amountToMinorUnits($totalAmount, $currency);
            if ($booking && !empty($booking['amount_minor_units'])) {
                if ((int)$booking['amount_minor_units'] !== $amountInCents) {
                    return $this->errorResponse($response, 'Payment amount does not match the server booking snapshot', 409);
                }
                if (strtoupper((string)$booking['currency']) !== $currency) {
                    return $this->errorResponse($response, 'Payment currency does not match the server booking snapshot', 409);
                }
            }

            $this->requireVerifiedPrice($booking);

            $this->logger->info('Creating payment intent', [
                'booking_id' => $bookingId ?? 'not_yet_created',
                'currency_from_booking' => $booking['currency'] ?? 'not_available',
                'currency_from_request' => $data['currency'] ?? 'not_provided',
                'currency_used' => $currency
            ]);

            // Create Payment Intent data
            $paymentIntentData = [
                'amount' => $amountInCents,
                'currency' => strtolower($currency),
                'metadata' => [],
                'description' => "Sports Event Booking" . ($bookingId ? " #{$bookingId}" : ""),
            ];
            if (($this->stripeSecretKey !== '') && filter_var($_ENV['STRIPE_MANUAL_CAPTURE'] ?? false, FILTER_VALIDATE_BOOLEAN)) {
                $paymentIntentData['capture_method'] = 'manual';
            }
            $paymentIntentData['payment_method_types'] = ['card'];

            // Add booking metadata if available
            if ($booking) {
                $paymentIntentData['metadata'] = [
                    'booking_id' => (string)$bookingId,
                    'customer_id' => (string)$booking['customer_user_id'],
                ];
                $paymentIntentData['description'] = "Sports Event Booking #{$bookingId}: " . $this->getBookingDescription($booking);
            }

            // Add customer email if provided
            if ($customerEmail) {
                $paymentIntentData['receipt_email'] = $customerEmail;
            }

            // Create the Payment Intent
            $idempotencyKey = $bookingId
                ? 'pi_booking_' . $bookingId . '_' . hash('sha256', $amountInCents . ':' . strtolower($currency))
                : null;
            $paymentIntent = $idempotencyKey
                ? \Stripe\PaymentIntent::create($paymentIntentData, ['idempotency_key' => $idempotencyKey])
                : \Stripe\PaymentIntent::create($paymentIntentData);

            // Only update booking if booking_id was provided
            if ($bookingId && $booking) {
                $this->bookingRepository->update($bookingId, [
                    'payment_intent_id' => $paymentIntent->id,
                    'payment_status' => 'pending',
                    'updated_at' => date('Y-m-d H:i:s')
                ]);
            }

            $this->logger->info('Stripe payment intent created', [
                'booking_id' => $bookingId ?? 'not_yet_created',
                'payment_intent_id' => $paymentIntent->id,
                'amount' => $totalAmount,
                'currency' => $currency
            ]);

            // Return the client secret
            $response->getBody()->write(json_encode([
                'success' => true,
                'data' => [
                    'client_secret' => $paymentIntent->client_secret,
                    'payment_intent_id' => $paymentIntent->id
                ]
            ], JSON_PRETTY_PRINT));

            return $response->withHeader('Content-Type', 'application/json');

        } catch (PriceException $e) {
            return $this->errorResponse($response, $e->getMessage(), $e->getCode());
        } catch (\InvalidArgumentException $e) {
            return $this->errorResponse($response, $e->getMessage(), 400);
        } catch (\Exception $e) {
            return $this->handleException($response, $e, 'Failed to create payment intent');
        }
    }

    /**
     * Retrieve Stripe Checkout Session details
     */
    public function getCheckoutSession(Request $request, Response $response, array $args): ResponseInterface
    {
        if (!$this->stripeInitialized) {
            return $this->errorResponse($response, 'Payment system not configured. Please contact support.', 503);
        }
        
        try {
            $sessionId = $args['session_id'] ?? '';
            
            if (empty($sessionId)) {
                return $this->errorResponse($response, 'Session ID is required', 400);
            }

            // Retrieve session from Stripe
            $session = Session::retrieve($sessionId);
            
            // Get booking ID from metadata
            $bookingId = $session->metadata['booking_id'] ?? null;
            
            if (!$bookingId) {
                return $this->errorResponse($response, 'Invalid session metadata', 400);
            }
            $booking = $this->bookingRepository->findById((int)$bookingId);
            if (!$booking) {
                return $this->errorResponse($response, 'Booking not found', 404);
            }
            $customerId = (int)($request->getAttribute('customer_id') ?? 0);
            if ($customerId <= 0 || (int)$booking['customer_user_id'] !== $customerId) {
                return $this->errorResponse($response, 'Forbidden', 403);
            }
            if (!empty($booking['amount_minor_units'])) {
                if (
                    (int)$session->amount_total !== (int)$booking['amount_minor_units']
                    || strtolower((string)$session->currency) !== strtolower((string)$booking['currency'])
                ) {
                    return $this->errorResponse($response, 'Checkout session does not match the server booking snapshot', 409);
                }
            }

            // Update booking status based on payment status
            if ($session->payment_status === 'paid') {
                $this->bookingRepository->update((int)$bookingId, [
                    'payment_status' => 'completed',
                    'customer_payment_status' => 'captured',
                    'payment_intent_id' => $session->payment_intent,
                    'updated_at' => date('Y-m-d H:i:s')
                ]);
            } elseif ($session->payment_status === 'unpaid') {
                $this->bookingRepository->update((int)$bookingId, [
                    'customer_payment_status' => 'authorized',
                    'payment_status' => 'pending',
                    'payment_intent_id' => $session->payment_intent,
                    'updated_at' => date('Y-m-d H:i:s')
                ]);
            }

            $response->getBody()->write(json_encode([
                'success' => true,
                'data' => [
                    'session_id' => $session->id,
                    'payment_status' => $session->payment_status,
                    'booking_id' => $bookingId,
                    'amount_total' => $session->amount_total,
                    'currency' => $session->currency,
                    'customer_email' => $session->customer_details->email ?? null
                ]
            ], JSON_PRETTY_PRINT));

            return $response->withHeader('Content-Type', 'application/json');

        } catch (\Exception $e) {
            return $this->handleException($response, $e, 'Failed to retrieve session');
        }
    }

    /**
     * Handle Stripe webhook events
     */
    public function handleWebhook(Request $request, Response $response): ResponseInterface
    {
        if (!$this->stripeInitialized) {
            return $this->errorResponse($response, 'Payment system not configured. Please contact support.', 503);
        }
        
        try {
            $payload = $request->getBody()->getContents();
            $sigHeader = $request->getHeaderLine('Stripe-Signature');

            // Verify webhook signature
            try {
                $event = Webhook::constructEvent(
                    $payload,
                    $sigHeader,
                    $this->stripeWebhookSecret
                );
            } catch (SignatureVerificationException $e) {
                $this->logger->error('Webhook signature verification failed', [
                    'error' => $e->getMessage()
                ]);
                return $this->errorResponse($response, 'Webhook signature verification failed', 400);
            }

            if (!$this->bookingRepository->claimWebhookEvent($event->id, $event->type)) {
                $response->getBody()->write(json_encode(['received' => true, 'duplicate' => true]));
                return $response->withStatus(200)->withHeader('Content-Type', 'application/json');
            }

            $this->logger->info('Webhook received', [
                'event_type' => $event->type,
                'event_id' => $event->id
            ]);

            // Handle the event
            switch ($event->type) {
                case 'checkout.session.completed':
                    $this->handleCheckoutSessionCompleted($event->data->object);
                    break;
                
                case 'payment_intent.succeeded':
                case 'payment_intent.amount_capturable_updated':
                    (new StripePaymentSync($this->bookingRepository, $this->logger))->applyIntent($event->data->object);
                    break;
                case 'payment_intent.canceled':
                    $this->handlePaymentIntentCanceled($event->data->object);
                    break;
                
                case 'payment_intent.payment_failed':
                    $this->handlePaymentIntentFailed($event->data->object);
                    break;
                case 'charge.refunded':
                    $this->handleChargeRefunded($event->data->object);
                    break;
                case 'refund.updated':
                case 'refund.failed':
                    $this->handleRefundUpdated($event->data->object);
                    break;
                
                default:
                    $this->logger->info('Unhandled webhook event', [
                        'event_type' => $event->type
                    ]);
            }

            $response->getBody()->write(json_encode(['received' => true]));
            return $response->withStatus(200)->withHeader('Content-Type', 'application/json');

        } catch (\Exception $e) {
            if (isset($event) && is_object($event) && !empty($event->id)) {
                $this->bookingRepository->unclaimWebhookEvent((string)$event->id);
            }
            return $this->handleException($response, $e, 'Webhook handling failed');
        }
    }

    /**
     * Handle successful checkout session completion
     */
    private function handleCheckoutSessionCompleted($session): void
    {
        $bookingId = $session->metadata['booking_id'] ?? null;
        
        if (!$bookingId) {
            $this->logger->warning('Checkout session completed without booking_id', [
                'session_id' => $session->id
            ]);
            return;
        }
        $booking = $this->bookingRepository->findById((int)$bookingId);
        if (!$booking) {
            $this->logger->warning('Checkout session booking not found', ['booking_id' => $bookingId]);
            return;
        }
        if (!empty($booking['amount_minor_units'])) {
            $expectedMinor = (int)$booking['amount_minor_units'];
            $actualMinor = (int)$session->amount_total;
            $currencyMatches = strtolower((string)$session->currency) === strtolower((string)$booking['currency']);
            if ($actualMinor !== $expectedMinor || !$currencyMatches) {
                $this->logger->critical('Stripe Checkout amount/currency mismatch', [
                    'booking_id' => $bookingId,
                    'expected_minor' => $expectedMinor,
                    'actual_minor' => $actualMinor
                ]);
                return;
            }
        }

        // Update payment gateway data
        $paymentGatewayData = [
            'stripe_payment_method_id' => $session->payment_method ?? null,
            'stripe_customer_id' => $session->customer ?? null,
            'stripe_charge_id' => null, // Will be populated in payment_intent.succeeded
            'payment_gateway_response' => json_encode([
                'session_id' => $session->id,
                'payment_intent_id' => $session->payment_intent,
                'payment_status' => $session->payment_status,
                'amount_total' => $session->amount_total,
                'currency' => $session->currency
            ]),
            'payment_gateway_fee' => null, // Can be calculated if needed
            'payment_completed_at' => date('Y-m-d H:i:s', $session->created ?? time())
        ];
        
        $this->bookingRepository->updatePaymentGatewayData((int)$bookingId, $paymentGatewayData);

        if ($session->payment_status === 'paid') {
            $this->bookingRepository->update((int)$bookingId, [
                'payment_status' => 'completed',
                'customer_payment_status' => 'captured',
                'payment_intent_id' => $session->payment_intent,
                'stripe_session_id' => $session->id,
                'updated_at' => date('Y-m-d H:i:s')
            ]);
        } else {
            $this->bookingRepository->update((int)$bookingId, [
                'payment_status' => 'pending',
                'customer_payment_status' => 'authorized',
                'payment_intent_id' => $session->payment_intent,
                'stripe_session_id' => $session->id,
                'updated_at' => date('Y-m-d H:i:s')
            ]);
        }

        $this->logger->info('Booking payment completed', [
            'booking_id' => $bookingId,
            'session_id' => $session->id,
            'amount' => $session->amount_total / 100
        ]);

    }

    private function handlePaymentIntentCanceled($paymentIntent): void
    {
        $bookingId = $paymentIntent->metadata['booking_id'] ?? null;
        if (!$bookingId) return;
        $this->bookingRepository->update((int)$bookingId, [
            'customer_payment_status' => 'cancelled',
            'payment_status' => 'pending',
            'payment_intent_id' => $paymentIntent->id,
            'updated_at' => date('Y-m-d H:i:s')
        ]);
        $this->bookingRepository->recordStatusHistory(
            (int)$bookingId,
            'customer_payment',
            'authorized',
            'cancelled',
            'stripe_webhook',
            'PaymentIntent authorization canceled'
        );
    }

    private function handleChargeRefunded($charge): void
    {
        $paymentIntentId = is_string($charge->payment_intent ?? null)
            ? $charge->payment_intent
            : null;
        if (!$paymentIntentId) return;
        $booking = $this->bookingRepository->findByPaymentIntentId($paymentIntentId);
        if (!$booking) return;
        // amount_refunded is the running total, so partial refunds stay partial
        $charged = (int)$charge->amount;
        if ($charged > 0) {
            (new RefundRecorder($this->bookingRepository))->recordTotal(
                (int)$booking['id'],
                (float)$booking['total_amount'] * (int)$charge->amount_refunded / $charged
            );
        }
    }

    private function handleRefundUpdated($refund): void
    {
        $chargeId = is_string($refund->charge ?? null) ? $refund->charge : null;
        $paymentIntentId = is_string($refund->payment_intent ?? null) ? $refund->payment_intent : null;
        $booking = ($chargeId ? $this->bookingRepository->findByStripeChargeId($chargeId) : null)
            ?? ($paymentIntentId ? $this->bookingRepository->findByPaymentIntentId($paymentIntentId) : null);
        if (!$booking) return;
        if (in_array((string)$refund->status, ['failed', 'canceled'], true)) {
            (new RefundRecorder($this->bookingRepository))->recordFailure(
                (int)$booking['id'],
                (string)$refund->id,
                (int)$refund->amount
            );
            return;
        }
        $this->bookingRepository->update((int)$booking['id'], [
            'refund_status' => (string)$refund->status === 'succeeded' ? 'refunded' : 'refund_pending',
            'refund_id' => (string)$refund->id
        ]);
    }

    /**
     * Handle failed payment intent
     */
    private function handlePaymentIntentFailed($paymentIntent): void
    {
        $bookingId = $paymentIntent->metadata['booking_id'] ?? null;
        
        if ($bookingId) {
            // Update booking payment status to failed
            $this->bookingRepository->update((int)$bookingId, [
                'payment_status' => 'failed',
                'customer_payment_status' => 'failed',
                'updated_at' => date('Y-m-d H:i:s')
            ]);
            
            $this->logger->warning('Booking payment failed via webhook', [
                'booking_id' => $bookingId,
                'payment_intent_id' => $paymentIntent->id,
                'failure_reason' => $paymentIntent->last_payment_error->message ?? 'Unknown'
            ]);
        } else {
            $this->logger->warning('Payment intent failed but no booking ID in metadata', [
                'payment_intent_id' => $paymentIntent->id
            ]);
        }
    }

    public function captureAuthorizedPaymentIntent(Request $request, Response $response, array $args): ResponseInterface
    {
        if (!$this->stripeInitialized) {
            return $this->errorResponse($response, 'Payment system not configured', 503);
        }
        $bookingId = (int)$args['id'];
        $booking = $this->bookingRepository->findById($bookingId);
        if (!$booking) return $this->errorResponse($response, 'Booking not found', 404);
        if (($booking['supplier_booking_status'] ?? '') !== 'accepted') {
            return $this->errorResponse($response, 'Payment capture requires supplier acceptance', 409);
        }
        $paymentIntentId = (string)($booking['payment_intent_id'] ?? '');
        if ($paymentIntentId === '') return $this->errorResponse($response, 'PaymentIntent is unavailable', 409);
        try {
            $intent = \Stripe\PaymentIntent::retrieve($paymentIntentId);
            if (
                (string)$intent->status !== 'requires_capture'
                || (int)$intent->amount !== (int)($booking['amount_minor_units'] ?? $intent->amount)
                || strtolower((string)$intent->currency) !== strtolower((string)$booking['currency'])
            ) {
                return $this->errorResponse($response, 'PaymentIntent does not match the supplier-accepted order', 409);
            }
            $captured = $intent->capture([], ['idempotency_key' => 'capture_booking_' . $bookingId]);
            if ((string)$captured->status !== 'succeeded') {
                return $this->errorResponse($response, 'Stripe capture did not complete', 502);
            }
            $this->bookingRepository->update($bookingId, [
                'payment_status' => 'completed',
                'customer_payment_status' => 'captured',
                'payment_completed_at' => date('Y-m-d H:i:s'),
                'updated_at' => date('Y-m-d H:i:s')
            ]);
            $this->bookingRepository->recordStatusHistory(
                $bookingId,
                'customer_payment',
                'authorized',
                'captured',
                'admin',
                'Payment captured after supplier acceptance'
            );
            (new BookingNotificationService($this->bookingRepository))->confirmIfReady($bookingId);
            $response->getBody()->write(json_encode(['success' => true, 'data' => ['capture_status' => 'captured']]));
            return $response->withHeader('Content-Type', 'application/json');
        } catch (\Throwable $e) {
            $this->logger->error('Authorized PaymentIntent capture failed', ['booking_id' => $bookingId]);
            return $this->errorResponse($response, 'Stripe capture failed', 502);
        }
    }

    public function cancelAuthorizedPaymentIntent(Request $request, Response $response, array $args): ResponseInterface
    {
        if (!$this->stripeInitialized) {
            return $this->errorResponse($response, 'Payment system not configured', 503);
        }
        $bookingId = (int)$args['id'];
        $booking = $this->bookingRepository->findById($bookingId);
        if (!$booking) return $this->errorResponse($response, 'Booking not found', 404);
        $body = $request->getParsedBody();
        $reason = trim((string)($body['reason'] ?? ''));
        if ($reason === '') return $this->errorResponse($response, 'A cancellation reason is required', 400);
        $paymentIntentId = (string)($booking['payment_intent_id'] ?? '');
        if ($paymentIntentId === '') return $this->errorResponse($response, 'PaymentIntent is unavailable', 409);
        try {
            $intent = \Stripe\PaymentIntent::retrieve($paymentIntentId);
            if ((string)$intent->status !== 'requires_capture') {
                return $this->errorResponse($response, 'PaymentIntent is not cancellable from its current state', 409);
            }
            $canceled = $intent->cancel([], ['idempotency_key' => 'cancel_booking_' . $bookingId]);
            if ((string)$canceled->status !== 'canceled') {
                return $this->errorResponse($response, 'Stripe cancellation did not complete', 502);
            }
            $this->bookingRepository->update($bookingId, [
                'customer_payment_status' => 'cancelled',
                'payment_status' => 'cancelled',
                'updated_at' => date('Y-m-d H:i:s')
            ]);
            $this->bookingRepository->recordStatusHistory(
                $bookingId,
                'customer_payment',
                'authorized',
                'cancelled',
                'admin',
                $reason
            );
            $response->getBody()->write(json_encode(['success' => true, 'data' => ['cancel_status' => 'cancelled']]));
            return $response->withHeader('Content-Type', 'application/json');
        } catch (\Throwable $e) {
            $this->logger->error('Authorized PaymentIntent cancellation failed', ['booking_id' => $bookingId]);
            return $this->errorResponse($response, 'Stripe cancellation failed', 502);
        }
    }

    private function amountToMinorUnits(float|string|int $majorAmount, string $currency): int
    {
        $zeroDecimal = ['JPY', 'KRW', 'VND', 'XAF', 'XOF', 'XPF'];
        $threeDecimal = ['BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND'];
        $currency = strtoupper($currency);
        $exponent = in_array($currency, $threeDecimal, true) ? 3
            : (in_array($currency, $zeroDecimal, true) ? 0 : 2);
        $normalized = is_float($majorAmount)
            ? rtrim(rtrim(sprintf('%.6F', $majorAmount), '0'), '.')
            : trim((string)$majorAmount);
        if (!preg_match('/^(?:0|[1-9]\d*)(?:\.\d+)?$/', $normalized)) {
            throw new \InvalidArgumentException('Invalid decimal amount');
        }
        $parts = array_pad(explode('.', $normalized, 2), 2, '');
        $whole = $parts[0];
        $fraction = $parts[1];
        if (strlen($fraction) > $exponent) {
            throw new \InvalidArgumentException('Amount exceeds currency precision');
        }
        $fraction = str_pad(substr($fraction, 0, $exponent), $exponent, '0');
        return ((int)$whole * (10 ** $exponent)) + ($exponent > 0 ? (int)$fraction : 0);
    }

    /**
     * Get booking description for Stripe
     */
    private function getBookingDescription($booking): string
    {
        // You can customize this based on your booking data structure
        return "Sports event booking for {$booking['event_name']} on {$booking['event_date']}";
    }

    /**
     * Handle exceptions
     */
    private function handleException(Response $response, \Exception $e, string $context): ResponseInterface
    {
        $this->logger->error($context, [
            'error' => $e->getMessage()
        ]);

        return $this->errorResponse($response, 'Internal server error', 500);
    }

    /** Never ask Stripe for money until the server has re-priced the order. */
    private function requireVerifiedPrice(array $booking): void
    {
        if ($this->priceService === null) {
            throw new PriceException('Payment is not available here. Please try again.', 503);
        }
        $this->priceService->verifyPayableBooking($booking);
    }

    /**
     * Return error response
     */
    private function errorResponse(Response $response, string $message, int $statusCode): ResponseInterface
    {
        $response->getBody()->write(json_encode([
            'success' => false,
            'error' => $message,
            'code' => $statusCode
        ], JSON_PRETTY_PRINT));

        return $response->withStatus($statusCode)->withHeader('Content-Type', 'application/json');
    }
}