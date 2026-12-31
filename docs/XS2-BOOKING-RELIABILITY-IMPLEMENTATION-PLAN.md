# XS2Event Booking Reliability — Implementation Plan

**Analysis date:** December 1, 2026  
**Status:** Planning only. No application code, database, payment, or supplier changes were made.

## 1. Purpose and recommendation

This plan addresses the paid-order/failed-booking incident and the requested improvements to booking retries, tracking, customer communication, and administrator alerts. It is based on the current PHP/Slim API, MySQL schema, React checkout/admin applications, the incident documents, and the public XS2Event API documentation.

The recommended direction is an incremental change, not a platform rewrite:

1. Create one durable local order with a stable reference before checkout progresses to payment.
2. Keep order, payment, supplier booking, ticket fulfillment, and refund status separate.
3. Use a durable MySQL-backed work queue, processed by a small PHP CLI worker run by the deployment host's scheduler. No Redis or external queue is required for the initial implementation.
4. Make supplier booking attempts sequential, bounded, and recoverable. Never blindly repeat an ambiguous booking-creation request.
5. Where the Stripe account and selected payment method support it, authorize the customer first, secure and verify the XS2Event booking, then capture. Retain a clearly defined recovery path for existing/legacy orders that have already been charged.
6. Persist operational notifications and delivery attempts, expose them in the admin UI, and send customer emails only when the corresponding business state is true.

This reduces the risk of taking a completed payment without supplier tickets, but cannot make Stripe and XS2Event one atomic transaction. A supplier booking may still create a commercial obligation if a later Stripe capture fails; supplier contract terms and cancellation options must be agreed before enabling the new capture gate.

## 2. Current system and confirmed gaps

### Checkout, payment, and supplier booking

- The active checkout creates an XS2Event reservation and submits guest data in `CheckoutGuestDetailsPage.tsx`; the reservation lives in browser checkout state/session storage rather than a durable local order record.
- `CheckoutPaymentPage.tsx` creates the local booking only after the browser reports Stripe payment success. `StripeCheckout.tsx` confirms the PaymentIntent and treats `succeeded` as success. The backend creates PaymentIntents without a manual-capture setting, so the current flow captures automatically.
- The browser then posts payment status and gateway response data to the public local-booking endpoint. The backend does not independently retrieve and verify the PaymentIntent in this booking-creation path.
- `LocalBookingController.php` persists the local row, synchronously calls `XS2EventBookingBridge`, logs supplier failures, and continues. It can return a successful local-booking response and send the existing booking-confirmation email even when XS2Event booking creation failed.
- The Stripe webhook also calls the bridge on payment success. PaymentIntent metadata association depends on `booking_id`, but PaymentIntent creation permits that ID to be absent in the current flow.
- `XS2EventBookingBridge.php` has `MAX_SYNC_ATTEMPTS` and `SYNC_RETRY_DELAY` constants, but no retry loop/worker uses them. It increments a counter and records a last error, but does not keep a per-attempt history or atomically claim a booking before calling XS2Event. A browser request and webhook can therefore reach supplier booking logic close together.
- The shared Guzzle client is configured with `http_errors = false`. Booking creation logs the response and checks for `booking_id`, but does not consistently classify HTTP status, decode/validate all error responses, or distinguish definitive rejection from an unknown outcome.
- The existing bridge stores the complete XS2Event response. The production dump also shows a full Stripe response was stored, including a PaymentIntent client secret. Persist allowlisted, redacted diagnostic data instead of secrets or unnecessary personal/payment data.
- Amounts are converted from floating-point totals to Stripe minor units using an integer cast in the payment controller; the incident analysis found a one-cent discrepancy consistent with truncation. Amounts must be calculated server-side in integer minor units with currency-aware rules.

### Existing persistence and operations

The `bookings` table already has useful identifiers and summary fields: local booking reference, XS2 reservation/booking IDs, Stripe PaymentIntent ID, supplier statuses, response snapshot, sync-attempt count, last error, and refund fields. However:

- It has no durable pre-payment order lifecycle in the active checkout flow.
- The single attempt counter and last error cannot show a sequence of requests, response codes, retry decisions, or timestamps.
- Payment status and local `status` do not reliably mean supplier confirmation; the schema has no explicit “supplier outcome unknown” or recovery state.
- The unsynced-booking query filters for `payment_status = 'succeeded'`, while the schema and affected row use `completed`. Paid-but-unsynced bookings can be hidden from the recovery list.
- A manual admin sync route exists, but it does not provide safe reconciliation for an ambiguous prior request. It must not be used as an automatic retry until duplicate protections are added.
- A refund service and admin refund UI exist. Refund processing is not currently connected to the proposed final booking-failure lifecycle as an automatic, tracked process.
- No application-owned scheduler, queue worker, or booking reconciliation job was identified in the reviewed API source or Composer scripts.

### Notifications and templates

- `EmailService` sends existing account emails and a `booking_confirmation` email. The latter is currently called after the supplier attempt even if that attempt failed, so its “Booking Confirmed” wording can be inaccurate.
- The database-backed `email_templates` system and Admin Email Management page can edit existing templates. The seeded booking template is the only inspected booking lifecycle template; its front-end placeholder list covers confirmation details only.
- An `email_logs` table exists in the SQL dump, but no writes to it were found in the reviewed API source. Email delivery failures are logged, not durably queued for retry.
- The admin `NotificationPanel` is a presentational component and is not connected to a persistent notification API in the dashboard layout. It is not currently an operational alert channel.
- No booking-lifecycle customer notification, retry update, final supplier failure, or refund notification workflow was found.

## 3. XS2Event API capabilities and constraints

The current public [XS2Event booking flow](https://docs.xs2event.com/booking-flow.html) says a reservation holds the selected tickets for **30 minutes**, then is voided; the response includes `valid_until`. The repository copy [`xs2event_api_documentation.md`](../xs2event_api_documentation.md) instead says **10 minutes** in several places. This source mismatch must be resolved with XS2Event and the live account response before configuration or customer messaging is finalized. At runtime, use the reservation response's `valid_until` as the authoritative deadline and apply a safety margin; do not hard-code either value as a substitute.

Published documentation supports this general sequence:

1. Create a reservation with the XS2 ticket IDs, quantity, and exact `net_rate`/currency returned for those tickets.
2. Submit any required pre-checkout guest data.
3. Finalize the reservation using `POST /v1/bookings`. When booking from a reservation, the ticket details are already stored; booking metadata includes `reservation_id`, `booking_email`, and a supplier `payment_method` allowed by the contract.
4. Store the returned `booking_id`, `bookingorder_ids`, and `booking_code`. Fetch booking orders to track fulfillment.

The XS2Event `payment_method` is the supplier/distributor settlement method; it is not the customer's Stripe payment status. The public booking request does not show a required Stripe/customer-payment field. A successful create-booking response gives IDs, but booking-order examples can have `logistic_status = PROCESSING`; a booking ID or response alone must not be assumed to mean tickets are delivered. XS2Event must confirm what constitutes an accepted/secured supplier booking for this account.

Useful documented lookup/reconciliation surfaces include the booking-by-reservation operation listed in the [OpenAPI documentation](https://docs.xs2event.com/assets/openapi.json) and the [booking-orders list](https://docs.xs2event.com/operations/bookingorderslist_get.html), which supports filtering by `reservation_id` and exposes booking/order/logistic/guest-data fields. The docs reviewed do **not** establish booking-creation idempotency, the consistency delay for lookups after a timeout, or a booking-status webhook. A local unique order key is necessary for local consistency, but cannot by itself prevent a second XS2Event booking.

The booking guide says that after a reservation expires, the distributor can try creating a new reservation with the same ticket IDs. That is a new availability check, not an extension or guarantee of the previous hold; price, availability, and supplier obligation must be revalidated.

## 4. Proposed domain states and workflow

Do not overload the existing generic booking `status`. Track at least these independent dimensions:

| Dimension | Suggested states |
|---|---|
| Order | `pending`, `in_progress`, `completed`, `manual_review`, `failed`, `cancelled` |
| Reservation | `not_created`, `active`, `expired`, `voided`, `unknown` |
| Customer payment | `not_started`, `requires_action`, `authorized`, `captured`, `failed`, `cancel_pending`, `cancelled`, `refund_pending`, `refunded`, `refund_failed` |
| XS2Event booking | `not_started`, `pending`, `accepted`, `rejected`, `outcome_unknown`, `manual_review` |
| Ticket fulfillment | `pending`, `processing`, `available`, `failed` |

Use explicit transition rules and persist every transition with timestamp, source (webhook, worker, admin), and safe reason. “Payment captured,” “supplier booking accepted,” and “e-tickets available” are different facts and should be displayed and communicated as such.

### Target flow for new orders

1. The backend creates a local pending order with an unguessable/stable unique reference and server-calculated amount/currency. Store the selected XS2 ticket IDs, quantities, event/category, price snapshot, customer/guest data, and customer contact. Do not accept client-declared payment success as authoritative.
2. Create the XS2Event reservation and persist its ID, status, returned `valid_until`, and safe response fields immediately. Submit and validate required guest data before proceeding.
3. Create a Stripe PaymentIntent associated with that local order and a stable Stripe idempotency key. For eligible card payments, request manual capture. Verify the PaymentIntent server-side and store only its ID, state, amount, currency, and required references. Enforce payment-method eligibility; do not offer unsupported methods in this workflow.
4. Finalize the XS2Event reservation. Persist the attempt before making the external request. Validate the HTTP response, JSON shape, required booking IDs, and supplier-approved acceptance criteria. For a response that is still in an interim status, query the documented status surfaces rather than marking it confirmed.
5. Only after supplier acceptance, capture the authorized PaymentIntent from the server. Mark customer payment captured only after Stripe confirms it. If supplier booking is rejected, cancel the uncaptured authorization. If supplier acceptance succeeds but Stripe capture fails, alert operations immediately and follow a pre-agreed supplier cancellation/manual payment procedure.
6. Send a final “booking confirmed” notification only after both supplier acceptance and payment capture. Send a separate ticket-availability notification if ticket delivery happens later.

Stripe manual capture is supported only for eligible payment methods and has authorization expiry windows. The existing Payment Element/automatic payment-method setup is not sufficient as-is: confirm account eligibility, restrict methods appropriately, and implement server-side authorization/capture/cancel plus webhook reconciliation.

### Recovery for already-captured/legacy orders

The retry requirement applies directly to the current failure mode, where payment may already be captured. For these orders:

1. Preserve the existing local order and successful payment; do not create a second customer charge or a duplicate local order.
2. Reconcile XS2Event by reservation/reference and booking-order lookup before any new booking POST. If a supplier booking exists, store its IDs and continue based on verified status.
3. If XS2Event definitively confirms there is no booking and the reservation is still active, allow a safe, bounded retry under the schedule below.
4. If the reservation expired, do not retry that expired reservation. A new reservation may be attempted only as a distinct recovery action after checking current availability and price, confirming financial/contract risk, and following an approved policy. Do not promise the same ticket category until XS2Event confirms it is available and the replacement booking is accepted.
5. If final recovery fails and no supplier booking exists, initiate the agreed refund process and track Stripe’s result. Notify the customer that a refund has been initiated only after Stripe accepts the refund request; communicate that the bank/provider posting time can vary. If the supplier outcome is still uncertain, escalate rather than falsely mark the booking failed/refunded.

## 5. Retry and ambiguous-outcome policy

Use no more than **four create-booking attempts total** during the active reservation window (the initial call plus up to three retries), scheduled from the first eligible failure:

| Attempt | Earliest target time |
|---|---:|
| 1 | Immediately |
| 2 | 2 minutes after attempt 1 |
| 3 | 7 minutes after attempt 1 |
| 4 | 15 minutes after attempt 1 |

Every attempt is gated by `valid_until`, remaining time, current supplier state, and a configurable safety cutoff before expiry (initial proposal: stop creating bookings at `valid_until - 2 minutes`; confirm adequate margin against observed API latency). The worker's one-minute polling interval can make a scheduled attempt slightly later. Never start or continue a create attempt after the cutoff or after reservation expiry.

Retries are **not** unconditional:

- Retry only transient, definitive failures where XS2Event has established that no booking was created and the reservation remains valid. Honor `Retry-After` for rate limits if it fits within the cutoff.
- Do not retry validation errors (invalid ticket/rate/currency, missing guest data, invalid email, disallowed payment method), expired reservation, or other permanent rejection. Record the actionable error and alert operations/customer as appropriate.
- Treat timeouts, connection resets after request transmission, malformed responses, HTTP 5xx, and missing booking IDs as `outcome_unknown` unless supplier evidence proves no booking was created. Query by reservation ID and booking-order list first. Do not repeat `POST /v1/bookings` merely because no ID was saved locally.
- If XS2Event lookup is not immediately consistent or cannot establish absence safely, keep the order in `manual_review`; contact XS2Event rather than risk a duplicate.
- Do not run supplier create calls concurrently. Claim a single booking job atomically in MySQL with a lease; release the database transaction before network calls; persist the result afterward.
- Make retry exhaustion explicit. For the auth-first target flow, cancel/release the Stripe authorization if no accepted booking exists. For legacy captured payments, run the approved refund/recovery process only after supplier absence is established.

The schedule is an initial operational proposal, not an XS2Event guarantee. Validate it in staging against actual API response times, the confirmed reservation lifetime, rate limits, and supplier support guidance.

## 6. Persistence, API, worker, and admin changes

### Database migrations

Keep the existing `bookings` row as the order's primary local record where feasible, and add narrowly scoped tables:

- **`booking_attempts`**: one immutable row per create, lookup, guest-data, capture/cancel, or other recovery operation. Include local booking ID, operation, attempt number, correlation ID, started/finished timestamps, HTTP status, provider object IDs, outcome classification (`success`, `definitive_failure`, `unknown`), retryability, sanitized error, and redacted request/response metadata. Do not duplicate raw guest data or store secrets.
- **`booking_status_history`**: old/new state, timestamp, actor/source, and reason. This provides a timeline even if current summary columns are updated.
- **`booking_jobs`** (or one equivalent MySQL outbox/work table): job type, local order ID, due time, attempt count, reservation deadline, status, lease/lock expiry, and deduplication key. Add indexes for due jobs and unique keys preventing duplicate active work for the same order/action.
- **`notification_outbox`**: notification event, recipient/channel, stable dedupe key, safe payload/template variables, delivery state, retry count, next attempt, sent/provider response reference, and timestamps. Admin dashboard notifications can be read from this durable store; email delivery is retried independently.

Add a unique constraint to the stable local order reference after checking and cleaning existing duplicates. Add provider-ID indexes/uniqueness where data permits. Extend the existing refund records/statuses rather than creating a parallel refund system. Migrations must be additive, reversible where practical, and include a backfill/default strategy for existing bookings.

### API/service changes

- Add a server-owned “create pending order” endpoint before checkout's external payment/supplier steps. Use it as the stable correlation point in local DB, Stripe metadata/idempotency, XS2Event `external_reference_id`, and support logs. Do not assume XS2Event treats that reference as unique unless confirmed.
- Add a dedicated booking orchestrator/state transition service. Controllers should validate/authenticate, persist commands, and return status; they should not perform an unbounded supplier workflow synchronously.
- Verify Stripe PaymentIntents server-side (amount, currency, order reference, state) before recording payment changes. Persist and deduplicate Stripe webhook event IDs; enqueue follow-up work transactionally so a webhook acknowledgement cannot lose the job.
- Implement server-side capture/cancel for eligible authorized PaymentIntents. Do not trust browser-submitted `payment_status`, `payment_gateway_response`, or amount as proof of payment.
- Add strict XS2 response handling: check status codes despite shared `http_errors=false`, parse JSON safely, validate expected fields, record response classification, and preserve unknown outcomes for reconciliation.
- Use Stripe's idempotency keys for PaymentIntent creation/capture/refund where supported. For XS2Event, use an idempotency mechanism only if the supplier confirms it. A local unique order ID and atomic worker claim protect local work but cannot substitute for supplier-side idempotency.
- Treat payment and booking currency/amount as immutable server snapshots; use integer minor units and explicit currency exponent/rounding rules.
- Correct the `completed`/`succeeded` mismatch in unsynced and ticket-ready filters. Make paid-but-unconfirmed and unknown-outcome bookings visible and searchable.

### Worker and scheduler

No queue/scheduler framework is currently part of the API project. Start with a PHP CLI worker that claims due `booking_jobs` in small batches and is invoked every minute by the production host's cron/scheduler. Use a separate periodic reconciliation command (for example, every 5–15 minutes for in-flight orders, plus a daily wider audit); choose frequencies based on load and supplier rate limits.

Requirements:

- Worker health/last-run heartbeat, bounded batch size, per-job lease, dead-letter/manual-review state, structured logs, and nonzero process exit on systemic DB/config failure.
- No DB transaction held open during Stripe/XS2Event/SendGrid calls.
- Recover expired worker leases safely; a lease recovery must first inspect the persisted operation state and must never blindly replay an ambiguous supplier POST.
- The deployment plan must confirm that the hosting environment can run cron/CLI reliably. If not, choose a managed scheduler/queue already approved by operations; do not silently rely on a browser request or web-server traffic.

### Admin/customer UI

- Admin booking detail: show order/payment/reservation/XS2/fulfillment states separately; reservation deadline; safe provider identifiers; chronological attempts/status history; next retry; refund status; and notification delivery status.
- Admin recovery view: include `payment_status = completed` as well as any legitimate legacy paid value; filter supplier-pending, failed, unknown, and expired orders. Provide a guarded “reconcile now” action. Allow manual retry only after reconciliation says no supplier booking exists; capture actor, reason, and result.
- Integrate a persistent notification list into the existing admin dashboard `NotificationPanel`; poll at a modest interval or refresh on navigation. No WebSocket service is required initially. Add role-based access and read/unread state if requested.
- Customer booking/account view and payment-success page should show truthful states (“payment received; tickets being confirmed,” “booking confirmed,” or “we could not confirm and are processing the stated recovery/refund action”). Never show success solely because the browser reached a success URL.
- Keep operational errors and provider payloads out of public customer responses.

## 7. Notification and email-template plan

Use the existing `email_templates` admin management feature for editable email content, and add event-specific seeds, default/reset content, `EmailService` dispatch methods, and admin UI placeholder definitions. Template availability alone is not delivery: persist each notification event in the outbox and retry provider failures with a bounded policy.

| Lifecycle event | Customer channel/message | Admin channel/message |
|---|---|---|
| Reservation created | Checkout/account status and optional “tickets temporarily held; complete payment by …” email. Clearly say this is not yet a confirmed booking. | Persistent dashboard event; email only if operationally useful, avoid routine noise. |
| Payment authorized (target flow) | Explain temporary card authorization/hold, not a completed charge. | Dashboard event; alert if authorization is not followed by supplier processing promptly. |
| Payment captured/received | Receipt/status from verified Stripe state; for legacy orders, say supplier confirmation is still in progress when applicable. | Dashboard event with amount, currency, order reference, and payment reference. |
| XS2Event booking confirmed | Send booking confirmation only after supplier acceptance and required payment gate. Distinguish ticket delivery if tickets are not yet available. | Dashboard and configured critical email alert. |
| Booking attempt/retry | Avoid one email per low-level attempt. Send a meaningful “still confirming” update when delay exceeds a threshold; account page shows attempt progress. | Immediate dashboard event for failure/unknown; one email on first actionable failure and/or escalation, deduplicated. |
| Final booking failure / expiry | Explain that tickets were not confirmed. For captured payment, state refund status accurately and provide the approved expected processing guidance. For an uncaptured authorization, say it is being canceled/released, not refunded. | High-priority persistent alert with order reference, attempt count, deadline, supplier/payment states, and next action. |
| Refund initiated/completed/failed | Notify on Stripe-confirmed status changes; distinguish request accepted from money visible in the customer's bank. | Dashboard and critical email if refund fails or remains pending beyond threshold. |

Suggested template event keys:

- `booking_reservation_created`
- `booking_payment_authorized`
- `booking_payment_received` (legacy/captured-payment wording only)
- `booking_confirmation` (revise so it cannot imply tickets are confirmed before the supplier gate)
- `booking_retry_update` (optional; use only for meaningful customer updates)
- `booking_failed_final`
- `booking_refund_initiated`
- `booking_refund_completed`
- `booking_refund_failed`
- `admin_booking_attention` (or use a non-editable internal alert format if less risky)

Shared placeholders should include customer name, local booking reference, event/date/venue/category, quantity, amount/currency, payment state, supplier state, safe reservation/booking reference, attempt number/max, next update/deadline, refund status/amount, and support contact. Never include full card data, PaymentIntent client secret, API keys, raw guest data, or internal stack traces. Escape variable values for HTML; current template interpolation is direct string replacement and should not be assumed safe for arbitrary content.

Admin recipients and escalation addresses should be configuration-managed and validated. Notification delivery must be separately observable from booking processing; a failed email must not roll back a confirmed supplier booking.

## 8. Logs, audit, retention, and monitoring

Use structured application logs for operational diagnosis and relational history/attempt tables as the durable audit record. Log, where applicable:

- local order ID/reference and correlation ID; XS2 reservation, booking, and booking-order IDs; Stripe PaymentIntent/refund IDs; worker/job IDs;
- operation, attempt number, start/end timestamps, duration, HTTP status, provider request ID/correlation header if supplied, outcome category, retry decision, next attempt, and reservation time remaining;
- sanitized request summary (ticket IDs, quantities, amount/currency, endpoint/operation) and redacted response/error fields;
- state transition, webhook event ID/type/processing result, notification template/event/delivery result, and refund lifecycle.

Do not log authorization headers/API keys, Stripe client secrets, card data, full PaymentIntent objects, or unnecessary guest/customer personal data. Apply role-based access, transport security, database/log backups, and access auditing. Propose 90 days for detailed operational payload metadata and longer retention only for minimal financial/audit records under the client's legal/accounting policy; confirm retention and deletion rules before deployment.

Monitor and alert on: any captured payment without supplier acceptance; unknown supplier outcomes; reservation deadline approaching with unfinished work; retry exhaustion; worker/cron heartbeat missing; queue age/backlog; capture/cancel/refund failures; email provider rejection; reconciliation discrepancies; and repeated provider 4xx/5xx/timeouts. Provide a daily report of paid-but-unconfirmed, supplier-booked-but-uncaptured, refund-pending, and ticket-delivery-pending orders.

## 9. Implementation phases, dependencies, and priorities

### Phase 0 — Operational stabilization (P0)

- Reconcile the incident and other paid orders with Stripe and XS2Event; do not issue blind retries.
- Correct the paid-unsynced admin query and begin a temporary manual review until automation is live.
- Redact/restrict the SQL dump and stop persisting/logging full payment responses.
- Confirm current production reservation expiry from `valid_until`; raise the 10-versus-30-minute documentation discrepancy with XS2Event.

### Phase 1 — State, order identity, and payment trust (P1)

- Add a stable server-created local order before payment/reservation processing; link all provider calls to it.
- Add explicit independent lifecycle states and transition history; backfill current rows conservatively (unknown supplier status must not be promoted to confirmed).
- Verify Stripe state and amount server-side; persist only required fields; fix amount rounding and webhook/event deduplication.
- Update customer/admin screens to show paid-but-unconfirmed accurately.

### Phase 2 — Durable attempts and safe recovery (P1)

- Add attempt/job/outbox persistence and the PHP CLI worker with leases, bounded processing, and reconciliation.
- Implement the initial 4-total-attempt schedule within `valid_until`, classify errors, and safely reconcile before any retry after an ambiguous response.
- Implement legacy paid-order recovery/refund escalation separately from the target authorization-first path.
- Add runbook/admin tools and audit controls before enabling automatic create retries in production.

### Phase 3 — Authorization-before-booking and capture gate (P1, dependent on confirmations)

- Confirm with XS2Event the accepted/secured state, supplier obligation, permitted payment method, cancellation rights, and timeout lookup behavior.
- Confirm Stripe methods, capture windows, and account eligibility. Restrict checkout to eligible methods or document a safe fallback.
- Implement authorize → supplier acceptance → capture; implement cancel/release on definitive supplier rejection and manual compensation when supplier accepts but capture fails.

### Phase 4 — Notification lifecycle and escalation (P1/P2)

- Seed lifecycle templates and placeholder definitions; revise confirmation wording.
- Add durable email/admin notification outbox, send-result audit, bounded delivery retry, persistent admin dashboard notifications, and customer account status updates.
- Add deduplication/escalation rules so retries do not spam customers or administrators.

### Phase 5 — Verification, staged rollout, and operations (P1)

- Run integration tests in a supplier-approved test environment; deploy behind a feature flag or controlled percentage.
- Reconcile all in-flight orders during rollout, monitor alerts/worker health daily, document manual recovery/refund playbooks, and define rollback behavior.
- Remove obsolete synchronous checkout assumptions only after old and new order paths are reconciled and stable.

## 10. Required confirmations and operational decisions

### XS2Event

1. Is the reservation expiry 30 minutes for this account and endpoint? How should `valid_until` and any timezone be interpreted? Why does our copied reference state 10 minutes?
2. Which create-booking response and booking-order statuses establish a binding supplier acceptance/secured inventory? Are `OPEN` financial status and `PROCESSING` logistics status normal?
3. Can we call `POST /v1/bookings` before capturing the customer's Stripe payment? Does this create an invoice or immediate payment obligation, and what are the amount/fee terms?
4. Is booking creation idempotent? Is there an idempotency header or uniqueness guarantee for `external_reference_id`, `booking_reference`, or reservation ID?
5. After a timeout, which lookup should be used, how quickly is it consistent, and can it prove no booking exists before another create request?
6. Are booking status callbacks/webhooks available? What are retry behavior and signature/security requirements?
7. Can a reservation be deleted/voided/extended? After expiry, can we safely create another reservation for the same items, and is the price/availability revalidated?
8. Which supplier `payment_method` is permitted for our contract? Can an accepted booking be cancelled or voided if customer capture fails, and what fees/deadlines apply?
9. What are the API rate limits, retry guidance, maintenance behavior, and recommended request timeout?

### Stripe, client, and hosting

- Which current payment methods support manual capture for this Stripe account and transaction type? What authorization windows and customer-facing hold behavior apply?
- Should final supplier failure automatically initiate a full refund, or require operations approval? What refund timeline language is approved? Who handles refunds that Stripe rejects or leaves pending?
- What are the approved admin alert recipients, customer communication cadence, escalation SLA, support hours, and data/log retention requirements?
- Does production hosting support a PHP CLI cron/scheduler with reliable minute-level execution, process monitoring, and access to the same database/configuration?

## 11. Testing and acceptance criteria

### Automated tests

- Order/reference uniqueness, repeated checkout submit, duplicate browser request, duplicate Stripe webhook, and concurrent worker claims.
- Correct server-side amount/currency validation and rounding, invalid client payment-status claims, PaymentIntent mismatch, and missing order metadata.
- Reservation success/failure, exact ticket rate/currency validation, guest-data validation, `valid_until` cutoff, expiry, and clock/timezone boundaries.
- Supplier success; permanent rejection; retryable definitive failure; 429 with `Retry-After`; 5xx; malformed/empty response; timeout before/after supplier creation; lookup finds booking; lookup is inconclusive; and prevention of a duplicate booking.
- Maximum four total attempts; schedule respects the reservation cutoff; no retry after expiry; no concurrent create calls; worker crash/lease recovery does not replay an unknown POST.
- Manual authorization, capture after acceptance only, cancel authorization after supplier rejection, capture failure after supplier acceptance, and the documented compensation path.
- Refund request idempotency, pending/succeeded/failed refund webhook updates, notification send failure and retry, notification deduplication, and no false “confirmed” email/status.
- Admin view exposes paid-unsynced `completed` rows, unknown outcomes, attempts, deadlines, refund state, and safe manual recovery controls.

### Acceptance gates for production

- Every order can be traced from local reference to reservation, payment, supplier booking/orders, ticket fulfillment, and any refund.
- No supplier create request is automatically repeated while its previous outcome is unknown.
- No customer-facing booking confirmation is sent until the supplier acceptance and required payment gates pass.
- No captured payment without supplier confirmation remains unalerted beyond the agreed operational SLA.
- Every retry, notification, capture/cancel, and refund action has a durable outcome record; secrets and unnecessary personal/payment data are absent from logs.
- Reservation retry jobs demonstrably stop at the provider's `valid_until` safety cutoff, and failed legacy paid orders enter a visible, monitored recovery/refund path.

## 12. References reviewed

- Existing incident evidence: [`PAID-ORDERS-XS2-INCIDENT-FINDINGS.md`](./PAID-ORDERS-XS2-INCIDENT-FINDINGS.md)
- Previous implementation/API analysis: [`XS2-PAYMENT-BOOKING-FLOW-ANALYSIS.md`](./XS2-PAYMENT-BOOKING-FLOW-ANALYSIS.md)
- Client incident report: [`CLIENT-PAID-ORDER-XS2-INCIDENT-REPORT.md`](./CLIENT-PAID-ORDER-XS2-INCIDENT-REPORT.md)
- Checkout/payment: [`CheckoutGuestDetailsPage.tsx`](../frontend/src/pages/CheckoutGuestDetailsPage.tsx), [`CheckoutPaymentPage.tsx`](../frontend/src/pages/CheckoutPaymentPage.tsx), [`StripeCheckout.tsx`](../frontend/src/components/payment/StripeCheckout.tsx)
- Backend flow: [`LocalBookingController.php`](../api/src/Controller/LocalBookingController.php), [`PaymentController.php`](../api/src/Controller/PaymentController.php), [`XS2EventBookingBridge.php`](../api/src/Service/XS2EventBookingBridge.php), [`BookingRepository.php`](../api/src/Repository/BookingRepository.php)
- Emails/admin: [`EmailService.php`](../api/src/Service/EmailService.php), [`EmailTemplateController.php`](../api/src/Controller/EmailTemplateController.php), [`create_email_templates_table.sql`](../api/migrations/create_email_templates_table.sql), [`EmailManagement.tsx`](../admin/src/pages/EmailManagement.tsx), [`NotificationPanel.tsx`](../admin/src/components/NotificationPanel.tsx)
- Schema snapshot: [`rondosports_db.sql`](../rondosports_db.sql)
- XS2Event [booking flow](https://docs.xs2event.com/booking-flow.html), [create reservation](https://docs.xs2event.com/operations/reservations_post.html), [create booking](https://docs.xs2event.com/operations/bookings_post.html), [booking orders list](https://docs.xs2event.com/operations/bookingorderslist_get.html), and [OpenAPI specification](https://docs.xs2event.com/assets/openapi.json)
- Stripe [manual capture / place a hold](https://docs.stripe.com/payments/place-a-hold-on-a-payment-method) and [PaymentIntent capture API](https://docs.stripe.com/api/payment_intents/capture)

**Analysis caveat:** Public API documentation and the supplied SQL/code snapshot cannot establish the exact production XS2Event contract, live reservation policy, booking acceptance criteria, or whether the incident request created a supplier booking. Obtain supplier-side evidence and written answers before enabling automatic retries or changing payment sequencing.
