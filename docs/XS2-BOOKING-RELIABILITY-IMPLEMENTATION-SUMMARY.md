# XS2 Booking Reliability Implementation Summary

## Implemented changes

### Database

Created and applied the local reliability migration:

- `api/migrations/2026_12_booking_reliability.sql`
- `api/migrations/2026_12_booking_lifecycle_email_templates.sql`

Added durability and audit structures:

- `booking_attempts`
- `booking_status_history`
- `booking_jobs`
- `notification_outbox`
- `stripe_webhook_events`

Extended `bookings` with stable order identity, minor-unit amount snapshots, reservation state/deadline, customer payment state, supplier booking state, ticket fulfillment state, manual-review data, retry data, and refund state.

Backfilled existing rows conservatively:

- Rows with an API booking ID become supplier accepted.
- Captured/paid/succeeded/refunded values become customer captured.
- Existing available/processing ticket states are preserved.
- Existing supplier-less bookings remain not confirmed or require reconciliation.

### API

Added a server-owned idempotent pending-order endpoint:

- `POST /api/v1/local-bookings/pending`

Repeated submissions with the same `order_key` reuse the existing local order.

Additional API changes include:

- Integer minor-unit currency handling, including zero- and three-decimal currencies.
- Payment amount/currency validation against the server booking snapshot.
- Stripe PaymentIntent idempotency keys.
- Stripe webhook event deduplication.
- Safe redacted Stripe/XS2 diagnostics instead of full provider payload persistence.
- Payment status updates no longer accept browser-provided payment success as authoritative.
- Supplier create calls removed from browser-facing local booking and webhook paths.
- Added reconciliation and notification API routes.
- Added guarded manual reconciliation that never issues a supplier create when lookup remains unknown.
- Corrected paid-unsynced filtering for `completed`, `paid`, and `succeeded`.
- Restricted CORS request origins through middleware and Apache configuration.

### Worker

Added:

- `api/bin/booking-reliability-worker.php`
- `api/bin/notification-outbox-worker.php`

The worker provides:

- Due-job polling
- Atomic MySQL leases
- Expired lease recovery
- Bounded batch size
- Supplier reconciliation before create
- Reservation deadline and safety-cutoff checks
- Maximum four create attempts
- Manual-review/dead-letter outcomes
- Nonzero exit on systemic database/configuration failure

### Frontend

Updated:

- Checkout to create/reuse a durable pending order before PaymentIntent setup.
- Stripe handling to avoid persisting full provider response objects.
- Payment success page to distinguish payment receipt from supplier booking confirmation.
- Confirmation wording so it does not claim supplier confirmation before server-verified states pass.

### Admin

Updated:

- Booking detail state display for independent payment, reservation, supplier, fulfillment, and refund dimensions.
- Booking service with reconciliation support.
- Persistent notification panel in the dashboard layout.
- Notification polling and read/unread actions.
- Recovery controls with required reason text and reconciliation-first behavior.

Lifecycle notification templates were seeded for:

- Reservation created
- Payment authorized
- Payment received
- Retry update
- Final failure
- Refund initiated/completed/failed
- Admin booking attention

## Validation completed

- PHP syntax checks passed for API and worker files.
- Frontend production build passed.
- Admin production build passed.
- Local MySQL migration passed.
- Verified 5 reliability tables and 8 lifecycle columns in local MySQL.
- Durable pending-order endpoint tested.
- Idempotent pending-order reuse tested.
- Worker executed successfully against the local database.
- Unknown-origin CORS preflight returned `403`.
- Allowed local-origin CORS preflight returned `204` with CORS headers.
- Test pending order was removed after validation.

## Targeted verification fixes

- Prevented expired worker leases from being requeued blindly; expired leases now enter manual review/reconciliation.
- Added supplier response classification for definitive 4xx rejection, 429 retryable rate limits, 5xx unknown outcomes, and malformed/empty responses.
- Added a durable worker heartbeat table and successful heartbeat recording.
- Prevented Stripe setup from starting before a pending order exists in the frontend.
- Restricted Stripe success callback handling to succeeded/authorized-capture states rather than treating redirect/action states as confirmed.
- Added server-side `order_key` reuse validation against immutable amount/currency.
- Blocked browser-created completed-booking claims unless a matching server-owned pending order and Stripe PaymentIntent can be verified.
- Added exact decimal-to-minor-unit parsing for supported zero-, two-, and three-decimal currencies.
- Added Stripe Checkout amount/currency verification and webhook event retry/unclaim handling.
- Revised booking-confirmation email wording and prevented confirmation email dispatch until supplier acceptance and payment capture are represented in server state.
- Escaped template variable values for HTML email rendering.
- Added status-history write support and notification outbox enqueue support for reconciliation attention.
- Separated local and production CORS origin handling in Apache and environment configuration.
- Cleaned targeted QA bookings and customer rows after verification.

## Release-audit fixes

- Fixed Checkout Session currency/amount calculation to use the immutable booking snapshot before creating Stripe Checkout.
- Added server-side Checkout Session amount/currency verification for success retrieval.
- Corrected `requires_capture` handling so authorized state is not reported as captured.
- Added authorized PaymentIntent cancel/capture admin API operations with supplier acceptance/cancellation reason guards.
- Added worker-side capture after supplier acceptance for authorized target-flow orders.
- Added charge/refund Stripe webhook state handling and PaymentIntent cancellation/amount-capturable handling.
- Added server-side legacy local-booking creation guard requiring `order_key` and preventing duplicate local rows.
- Added pending-order race recovery for concurrent idempotent submissions.
- Hardened worker retry scheduling from the first create attempt, and prevented `Retry-After` or computed retries from crossing the reservation cutoff.
- Added lookup/create/capture operation attempts and status-history audit records.
- Added a bounded notification outbox delivery worker with retry/dead-letter handling.
- Added reconcile-first notification/dashboard writes for unknown supplier outcomes and supplier-confirmed notifications.
- Added chronological attempts, status history, next retry, and notification delivery to Admin booking details.
- Required a reason in the Admin XS2 reconciliation screen before guarded manual actions.
- Replaced migration column `IF NOT EXISTS` syntax with MySQL/MariaDB-compatible dynamic column checks.
- Removed PII/provider request snapshots and stack traces from relevant operational error paths.

## Application security audit fixes

- Protected numeric local-booking lookup and payment-status routes with customer JWT authentication plus owner-ID enforcement.
- Protected booking lookup by customer email with customer JWT authentication and authenticated-email matching.
- Updated the Frontend booking page and payment-success page to use authenticated customer APIs and bearer tokens.
- Added `admin` and `super_admin` role enforcement to reconciliation, refund, capture, cancel, and sync actions.
- Removed public no-order Stripe PaymentIntent creation; payment intents now require an existing server-created pending booking.
- Added pending-order rate limiting with hashed remote IP and bounded per-hour attempts.
- Added server-side order-key format, email, event-name, and ticket-count validation.
- Added atomic `order_key`, amount snapshot, reservation state, and payment/supplier state insertion in the pending-order create statement to avoid race orphans.
- Fixed JPY and other zero-decimal currency precision handling using value-based currency exponents.
- Replaced floating-point/strict-exponent behavior with exact minor-unit validation.
- Redacted sensitive and PII-bearing log fields including token previews, customer emails, authorization/cookie headers, query strings, stack traces, and supplier response bodies in booking reliability paths.
- Redacted local booking and customer error responses instead of returning raw exception messages.
- Verified invalid webhook signatures return `400`, unknown CORS origins return `403`, allowed local origins return `204`, and unauthenticated admin/customer actions return `401`.
- Verified concurrent repeated order-key submissions produce one local row and tampered amounts/currencies return `409`.
- Added replayed webhook-event table dedupe verification and invalid-signature non-persistence.
- Verified zero synthetic customers, bookings, jobs, attempts, notifications, rate attempts, or webhook test records remain.

## User ticket booking flow audit fixes

- The Guest Details step now creates a durable pending order before XS2Event reservation creation.
- The existing pending order is updated with reservation ID and `valid_until` after guest data succeeds.
- A reservation is rejected before payment when the deadline is missing or within the 2-minute safety cutoff.
- The payment page rechecks the reservation cutoff before creating/reusing the local pending order.
- Stripe setup waits until a server-returned pending `booking_id` exists.
- Stripe requests now include the authenticated customer bearer token and require an owned server booking.
- Payment success uses server-retrieved lifecycle fields instead of treating browser callback status as supplier confirmation.
- Booking confirmation is displayed only when supplier state is `accepted` and customer payment state is `captured/completed`.
- Account bookings now use the authenticated local lifecycle endpoint instead of querying supplier data as the account source.
- Account cards display separate payment, supplier, and e-ticket states.
- Reservation and guest-data mutation routes require customer JWT authentication.
- Reservation/provider payload previews and guest payload data are not written to application logs.
- Notification outbox worker rechecks supplier acceptance and payment capture before sending `booking_confirmation`.

## Server Deployment Manifest

### Database migrations — exact order

1. `api/migrations/2026_12_booking_reliability.sql`
2. `api/migrations/2026_12_booking_lifecycle_email_templates.sql`

Run with MySQL:

```bash
mysql -u <db_user> -p <database_name> < api/migrations/2026_12_booking_reliability.sql
mysql -u <db_user> -p <database_name> < api/migrations/2026_12_booking_lifecycle_email_templates.sql
```

Post-migration verification:

```sql
SHOW TABLES LIKE 'booking_%';
SHOW TABLES LIKE 'notification_outbox';
SHOW TABLES LIKE 'stripe_webhook_events';

SHOW COLUMNS FROM bookings LIKE 'order_key';
SHOW COLUMNS FROM bookings LIKE 'amount_minor_units';
SHOW COLUMNS FROM bookings LIKE 'reservation_status';
SHOW COLUMNS FROM bookings LIKE 'reservation_valid_until';
SHOW COLUMNS FROM bookings LIKE 'customer_payment_status';
SHOW COLUMNS FROM bookings LIKE 'supplier_booking_status';
SHOW COLUMNS FROM bookings LIKE 'ticket_fulfillment_status';
SHOW COLUMNS FROM bookings LIKE 'refund_status';
```

Confirm no duplicate identity values remain:

```sql
SELECT booking_reference, COUNT(*)
FROM bookings
GROUP BY booking_reference
HAVING COUNT(*) > 1;

SELECT order_key, COUNT(*)
FROM bookings
WHERE order_key IS NOT NULL
GROUP BY order_key
HAVING COUNT(*) > 1;
```

### PHP/API files to deploy

- `api/src/Application.php`
- `api/src/Controller/LocalBookingController.php`
- `api/src/Controller/PaymentController.php`
- `api/src/Controller/BookingManagementController.php`
- `api/src/Repository/BookingRepository.php`
- `api/src/Service/XS2EventBookingBridge.php`
- `api/src/Middleware/CorsMiddleware.php`
- `api/public/.htaccess`
- `api/bin/booking-reliability-worker.php`
- `api/migrations/2026_12_booking_reliability.sql`
- `api/migrations/2026_12_booking_lifecycle_email_templates.sql`

Production environment values:

```dotenv
STRIPE_MANUAL_CAPTURE=false
BOOKING_WORKER_BATCH_SIZE=10
BOOKING_WORKER_LEASE_SECONDS=300
```

Keep `STRIPE_MANUAL_CAPTURE=false` until Stripe account eligibility, authorization expiry, capture, cancel, and fallback behavior are confirmed.

### Frontend deployment

Build:

```bash
cd frontend
npm run build
```

Deploy the complete `frontend/dist/` directory.

Changed frontend files:

- `frontend/src/pages/CheckoutPaymentPage.tsx`
- `frontend/src/components/payment/StripeCheckout.tsx`
- `frontend/src/pages/PaymentSuccessPage.tsx`

### Admin deployment

Build:

```bash
cd admin
npm run build
```

Deploy the complete `admin/dist/` directory.

Changed admin files:

- `admin/src/layouts/DashboardLayout.tsx`
- `admin/src/components/NotificationPanel.tsx`
- `admin/src/pages/Bookings.tsx`
- `admin/src/services/booking-service.ts`

### Confirmation email and ticket delivery

1. Run `api/migrations/2026_12_ticket_delivery_email_templates.sql` after the other December migrations.
2. Keep both cron entries below running every minute. The booking worker checks unpaid-looking orders directly with Stripe, books with the supplier, and checks outstanding tickets every 15 minutes. The notification worker sends the emails.
3. Optional, for faster ticket delivery: set `XS2EVENT_WEBHOOK_SECRET` in `api/.env`, then run `php bin/register-supplier-webhooks.php https://<public API address>` once.

Emails, each sent at most once per booking: `booking_confirmation` (supplier accepted and payment captured), then `booking_tickets_ready` or `booking_tickets_external`.

#### Failed paid bookings

1. Run `api/migrations/2026_12_failed_booking_email_templates.sql`.
2. Set `BOOKING_ALERT_EMAILS` in `api/.env` (comma-separated). If it is empty, every active admin and super admin is emailed.

After each run the booking worker looks for paid bookings from the last 7 days that it gave up on. Customers get `booking_failed_final` when the supplier is known to hold no booking, otherwise `booking_needs_review`. Staff get `admin_booking_attention`, or `admin_supplier_cancelled` when the supplier cancels an order. Refunds are not automatic.

#### Refunds and cancellations

1. Run `api/migrations/2026_12_refund_cancellation_email_templates.sql`.
2. The Stripe webhook must send `charge.refunded`, `refund.updated` and `refund.failed`.

A full refund closes the booking and blocks its tickets; a partial refund leaves it active. An approved cancellation blocks the tickets at once and closes by itself when the approved amount has been refunded, or immediately if nothing is owed. Refunds are started by staff. Supplier orders are not cancelled automatically: staff get `admin_cancel_supplier_order`.

#### Late tickets, undelivered emails and stopped workers

1. Run `api/migrations/2026_12_operations_alert_email_templates.sql`.
2. Point an uptime monitor at `GET /healthz/workers`. It returns 503 when a worker has not finished a run for 15 minutes. The workers also watch each other and email staff, but neither can do so if both stop.

Staff get `admin_tickets_late` three days before the event and again on the last day, `admin_email_failed` when an email runs out of retries, and `admin_worker_stopped` once per outage. The admin panel shows stopped workers live.

When a default template changes, update `api/src/Config/email_template_defaults.php` too: "Reset to default" reads it.

For local testing without cron, run `api/bin/run-workers-local.ps1`.

### Cron/scheduler

Configure a PHP CLI worker once per minute:

```cron
* * * * * /usr/bin/php /absolute/server/path/api/bin/booking-reliability-worker.php >> /absolute/server/path/api/logs/worker.log 2>&1
* * * * * /usr/bin/php /absolute/server/path/api/bin/notification-outbox-worker.php >> /absolute/server/path/api/logs/notification-worker.log 2>&1
```

The cron process must:

- Run once per minute.
- Use the production `.env` and database.
- Have database and log access.
- Alert on worker nonzero exit or heartbeat failure.
- Rely on MySQL leases if two instances execute concurrently.

### CORS and environment notes

- Production CORS must contain only approved frontend/admin origins.
- Keep credentials enabled only with exact origin allowlisting.
- Do not deploy wildcard CORS origins.
- Confirm production-only values for `APP_URL`, `FRONTEND_URL`, Stripe, XS2Event, SendGrid, and database configuration.
- Do not deploy local database credentials or test Stripe keys to production.

### Pre-enable operational gates

Before enabling automatic retries or manual-capture behavior:

1. Obtain supplier-written reservation lifetime and `valid_until` timezone rules.
2. Confirm XS2Event accepted/secured booking status and booking-order fulfillment status.
3. Confirm lookup and timeout consistency.
4. Confirm whether booking creation is idempotent or supplier-payment obligations apply.
5. Confirm Stripe manual-capture eligibility and authorization windows.
6. Confirm approved refund and supplier-cancellation policies.
7. Reconcile existing paid-but-unsynced incident orders with supplier evidence.
8. Confirm cron/CLI reliability and monitoring on the production host.
