# Paid Order Without XS2Event Booking — Investigation Findings

**Investigation date:** December 1, 2026  
**Scope:** Read-only review of `INSTRUCTIONS.md`, the production SQL dump, the supplied screenshot, and the relevant checkout, payment, booking, XS2Event, repository, and notification code. No code or database changes were made, and no production payment or supplier operations were performed.

## 1. Executive summary

The supplied evidence confirms a local booking with two tickets and a recorded successful Stripe PaymentIntent, but no XS2Event booking ID. The local record contains a generic XS2Event sync error and one sync attempt. The screenshot shows the payment as completed, the same sync failure, and e-tickets still pending.

The application’s failure handling is a confirmed contributor to the operational incident: it logs and stores the sync error, then leaves the local booking confirmed and proceeds with the customer booking-confirmation email path. The inspected code does not perform an automatic retry or send an administrator alert.

The exact trigger is **unresolved**. The dump contains no XS2Event request/response body or supplier-side record. Under the inspected bridge implementation, the exact generic error stored in the row is raised when a decoded XS2Event response has no `booking_id`; if the deployed code matched this version, that is consistent with a response-shape or missing-field problem. It does not prove whether XS2Event rejected the request, returned an unexpected response, or the application mishandled it.

## 2. Affected booking and evidence

The SQL dump contains one matching booking row, reference `BK-2026-915644`, with `ticket_count = 2` and a total of **USD 6,303.73**. This may correspond to the customer’s report of two tickets; the dump does not establish a second distinct booking.

The row records:

- Payment status `completed`; the saved Stripe response reports the PaymentIntent status as `succeeded`.
- A non-empty XS2Event reservation ID, but no XS2Event booking ID.
- Null XS2Event booking/logistic statuses, response data, and sync timestamp.
- One sync attempt and `xs2event_last_error = "Failed to create XS2Event booking"`.
- E-ticket status `pending` and download count zero.
- Local booking status `confirmed`, despite the missing XS2Event booking.

The database row and schema are in [`rondosports_db.sql`](../rondosports_db.sql#L240). Sensitive customer and payment identifiers from the dump are intentionally omitted here.

The attached screenshot corroborates the successful payment display, the XS2Event error, one attempt, and pending e-ticket state. It is not evidence of XS2Event’s response.

## 3. Booking flow in the inspected implementation

1. The checkout frontend creates/obtains a reservation and collects payment.
2. After payment, `CheckoutPaymentPage` posts the booking and payment details to the local-bookings endpoint.
3. `LocalBookingController` persists the local booking, including the reservation ID.
4. If payment is marked completed and a reservation ID is present, the controller calls `processBookingAfterPayment`.
5. The bridge checks for an existing XS2Event booking ID, increments the sync-attempt counter, then uses the stored reservation ID to call XS2Event’s booking endpoint.
6. If the bridge throws, the local-booking controller logs the exception and continues instead of failing the local booking response. It then attempts to send a booking-confirmation email.

References: [`CheckoutPaymentPage.tsx`](../frontend/src/pages/CheckoutPaymentPage.tsx#L164), [`LocalBookingController.php`](../api/src/Controller/LocalBookingController.php#L43), [`XS2EventBookingBridge.php`](../api/src/Service/XS2EventBookingBridge.php#L41).

There is also a Stripe webhook path that marks payments and calls the same bridge. The payment-intent handler associates a payment to a booking using `metadata.booking_id`; the PaymentIntent creation code permits a request without a booking ID, in which case that metadata is empty. A payment with no association would only be logged as having no booking ID by that webhook handler. This is a separate resiliency concern; the supplied evidence does not establish that it caused this booking’s XS2Event failure. See [`PaymentController.php`](../api/src/Controller/PaymentController.php#L177) and [`PaymentController.php`](../api/src/Controller/PaymentController.php#L459).

## 4. Reconstructed timeline

All times below are based on the dump’s UTC timestamps and are approximate where noted:

- **November 24, 2026, 15:30 UTC:** The row records payment completion; its stored Stripe response reports a succeeded PaymentIntent.
- **November 24, 2026, about 15:31 UTC:** The local booking is recorded.
- **At or after local booking creation:** The XS2Event bridge is invoked. The dump records one attempt, the generic sync error, and no supplier booking ID. The dump does not give a separate timestamp for the supplier failure.
- **December 1, 2026:** The dump was generated. The screenshot still shows the e-ticket as pending and the XS2 sync error.

No more precise request, response, webhook-delivery, or supplier-side timeline can be reconstructed from the supplied materials.

## 5. Root cause assessment

### Confirmed

- The local application recorded a completed payment and a booking with no XS2Event booking ID.
- The application has a failure path that stores the XS2 error and allows local processing to continue.
- The local order’s `confirmed` status does not mean XS2Event fulfillment was confirmed.
- There is no automatic retry in the inspected bridge. `MAX_SYNC_ATTEMPTS` and `SYNC_RETRY_DELAY` are declared but unused; each invocation increments the counter once.

### Probable, but not verified

In the inspected bridge, the literal error `"Failed to create XS2Event booking"` is thrown when the response is decoded but `booking_id` is missing. A Guzzle request exception is instead wrapped with a more detailed `"XS2Event booking creation failed: ..."` message. If the production deployment used this same code and no other writer set the error, the stored message points toward an unexpected/missing response field rather than a normal HTTP request exception.

### Unresolved

The dump has no XS2Event response body, request log, server application log, or supplier booking history. Therefore it is not possible to determine whether the API rejected the request, returned an unexpected response, the application decoded/mapped it incorrectly, or another production condition intervened. The issue cannot responsibly be attributed solely to XS2Event or solely to application code from this evidence.

## 6. API, payload, and data-mapping observations

- The stored reservation ID indicates the booking flow had a reservation reference before the local XS2 booking creation attempt.
- The bridge’s booking-creation payload includes the reservation ID, booking email, configured XS2 payment method (defaulting to `invoice`), payment reference, and booking reference. Verify this payment-method mapping and the actual production configuration with the XS2Event contract and logs.
- The row’s event metadata is inconsistent: `sport_type` is Football while `tournament_name` is Formula 1. It also stores booking currency USD while ticket information carries EUR. The inspected booking-create payload does not include those fields when reusing an existing reservation, so these discrepancies are data-quality concerns, not a proven cause.
- The explicit `api_booking_id` check prevents another attempt after a booking ID has been saved. No explicit idempotency key or atomic in-progress claim is visible in the bridge; duplicate-request behavior under concurrent/repeated attempts must be verified with XS2Event before retry automation is added.

## 7. Notification and recovery investigation

- The failure path writes application logs and `xs2event_last_error`; it does not send an administrator email or other formal alert in the inspected code.
- The local-booking path attempts a customer email after the XS2 sync attempt, even if the supplier booking failed. The active booking-confirmation template says “Booking Confirmed,” which can overstate fulfillment.
- `email_logs` exists in the schema, but the supplied dump contains no email-log rows. The dump therefore cannot confirm whether a customer email was sent or delivered.
- A manual admin sync endpoint and a dedicated unsynced-bookings page exist.
- The dedicated unsynced-booking query filters on `payment_status = 'succeeded'`, while the bookings schema allows `completed` for a successful payment and the affected row uses `completed`. Consequently, this booking may not appear in that recovery list. A related e-ticket-ready query uses the same `succeeded` filter. Check [`BookingRepository.php`](../api/src/Repository/BookingRepository.php#L923) and the schema at [`rondosports_db.sql`](../rondosports_db.sql#L264).
- No scheduled reconciliation/recovery job was identified in the inspected source paths.

## 8. Additional financial and sensitive-data findings

### One-cent amount discrepancy

The local booking total is USD 6,303.73, while the saved Stripe PaymentIntent amount is 630,372 cents (USD 6,303.72). The ticket prices stored in the row sum to 6,303.725 before currency rounding. The payment code casts `total_amount * 100` to an integer, which truncates rather than rounds; this is consistent with a one-cent undercharge. Confirm against Stripe’s authoritative record and correct amount handling independently of the XS2 incident. See [`PaymentController.php`](../api/src/Controller/PaymentController.php#L225).

### Sensitive payment data in the dump

The dump stores the full Stripe PaymentIntent response in `payment_gateway_response`, including a client secret, as well as customer/payment identifiers. The secret value is deliberately not reproduced in this report. Restrict access to the dump, remove/redact it from shared copies, review its exposure, and change persistence to an allowlist of necessary fields rather than the full gateway response.

## 9. Production risk

**Risk: high until reconciliation and monitoring safeguards are in place.** The same failure path can leave a paid booking locally marked confirmed while supplier fulfillment is absent. The known booking value is USD 6,303.73; the amount of any additional exposure cannot be established from this single matching row. Payment settlement should be confirmed directly with Stripe.

The code’s recovery-list status mismatch may hide paid-but-unsynced bookings. The absence of automatic retries and administrator alerts increases the time before failures are found. Repeated/manual attempts also require duplicate protection to avoid creating multiple supplier bookings.

## 10. Immediate mitigation

1. Reconcile this reservation and payment with Stripe’s authoritative transaction data and XS2Event’s supplier records.
2. Search recent completed payments for bookings with no XS2 booking ID, using the valid payment statuses and checking supplier records as well as local data.
3. Do not retry/create another XS2 booking until XS2Event confirms whether the original request created one. If it did not, manually secure fulfillment or follow the approved refund/customer-recovery process.
4. Until automated detection is deployed, review paid-but-unsynced orders daily and treat payment confirmation separately from supplier confirmation.
5. Keep customer communication factual: payment received does not, by itself, establish supplier fulfillment.

No production reconciliation, booking, payment, or refund action was performed as part of this investigation.

## 11. Permanent corrective plan

### Priority 1 — Correct order state and visibility

- Separate payment state from supplier-booking state (for example: payment complete, supplier pending, supplier confirmed, supplier failed/manual review).
- Do not show or email “Booking Confirmed” until supplier booking is verified. For payment-success/supplier-failure, communicate that payment was received and the order is being urgently resolved.
- Correct the `completed` versus `succeeded` filters and add tests proving paid unsynced orders appear in admin recovery views.

### Priority 2 — Durable orchestration and safe recovery

- Record payment completion and supplier-booking work durably, preferably through a transactional outbox/queue.
- Process supplier booking idempotently; use supplier-supported idempotency/reconciliation and an atomic local claim to prevent concurrent duplicates.
- Retry transient errors with bounded backoff and alert when retry limits are reached. Do not blindly retry ambiguous timeouts until supplier records rule out an already-created booking.
- Add a scheduled reconciliation of completed payments against supplier booking IDs, with a manual fulfillment/refund workflow.

### Priority 3 — Notifications, audit, and observability

- Send an immediate operational alert for any paid booking that remains supplier-pending or failed.
- Include a booking reference, error class, attempt count, and safe correlation identifiers; exclude credentials, client secrets, and unnecessary customer/payment data.
- Persist structured request/response outcomes and alert-delivery outcomes with appropriate redaction and access controls.
- Monitor counts and age of paid-but-unsynced orders; set an escalation threshold.

### Priority 4 — Payment integrity and data correctness

- Ensure payment completion is verified server-side and reliably associated with a local booking, including webhook events.
- Store only required Stripe fields; do not persist a full response containing client secrets.
- Convert amounts to integer minor units with explicit rounding rules and validate that the charged amount matches the final order total.
- Correct event metadata mapping, including the hardcoded Football sport value, and validate currency/payment-method mappings against the supplier contract.

## 12. Implementation phases and testing

1. **Operational stabilization:** reconcile the affected order(s), review other paid unsynced orders, and begin a manual daily check.
2. **Recovery visibility:** correct payment-status filters and add tests for completed paid bookings with no supplier ID.
3. **Orchestration and notifications:** implement durable retries, duplicate protection, and administrator alerting; test provider downtime, timeouts, rejected requests, malformed/empty responses, and ambiguous outcomes.
4. **Payment and data hardening:** verify webhook association, amount rounding, response-field minimization, and event/currency mappings.
5. **Production rollout:** stage-test, deploy with monitoring, verify alerts and reconciliation, and maintain a rollback/operational recovery procedure.

Required tests should cover successful supplier booking, API rejection, network timeout, response without `booking_id`, duplicate webhook delivery, concurrent retries, supplier booking created despite a timeout, retry exhaustion, alert delivery failure, booking-list visibility, and payment amount rounding.

## 13. Client communication summary

“We confirmed a paid booking for two tickets where the local system did not record an XS2Event booking. The application recorded a generic sync failure, but the supplied dump does not contain the supplier response needed to determine the exact cause. The system did not automatically retry or formally alert an administrator. We recommend reconciling the payment and supplier reservation immediately, then adding durable retries, reconciliation, and operational alerts.”

## 14. Evidence limitations

This report is based on the supplied SQL dump, screenshot, and inspected source code. It does not include production application logs, Stripe’s authoritative event/settlement history, XS2Event request/response logs, supplier-side booking records, or confirmation of the exact deployed code version. Root cause attribution and delivery/settlement claims beyond the saved evidence require those records.
