# Preventing Paid Orders Without XS2Event Bookings

**Analysis date:** December 1, 2026  
**Scope:** Read-only review of the current checkout/payment/XS2Event integration, the incident findings, XS2Event's public API documentation, and Stripe's manual authorization/capture documentation. No code, database, payment, or supplier changes were made.

## Executive conclusion

The safest technically feasible flow is:

1. Persist a local pending order.
2. Create and persist an XS2Event reservation.
3. Authorize the customer's payment method without capturing.
4. Finalize the XS2Event reservation into a booking.
5. Verify the supplier booking reaches an XS2Event-approved acceptance state.
6. Capture the Stripe authorization.
7. Mark the order paid/fulfilled and send confirmation only after capture succeeds.

This can substantially reduce the risk of charging customers without tickets, but it cannot create an atomic transaction between Stripe and XS2Event. If XS2Event accepts a booking but Stripe capture fails, the supplier booking may still create a financial obligation. XS2Event must confirm what constitutes accepted/secured tickets and what cancellation or void rights apply before the capture gate is implemented.

## 1. Current application flow

The active routed checkout already creates an XS2Event reservation and submits guest data before payment. The reservation is passed to the payment page. The customer is then charged using a Stripe PaymentIntent. The PaymentIntent is created without a manual capture setting; the frontend confirms the payment and waits for `status === 'succeeded'`. Only after that does the frontend post the booking to the local API.

The local API creates the database row and synchronously calls the XS2Event booking bridge. If XS2Event fails, the controller catches and logs the exception, continues the local booking response, and attempts the customer booking-confirmation email. The local record can therefore be marked confirmed even though no supplier booking exists. The webhook path also catches the supplier error and acknowledges the webhook instead of using it as a durable retry mechanism.

There is an additional payment-association weakness: PaymentIntent creation permits `booking_id` to be absent, leaving `metadata.booking_id` empty. The webhook handler relies on that metadata to associate a PaymentIntent with a booking. The local booking endpoint also accepts payment status and gateway response data supplied by the frontend rather than independently retrieving and verifying the PaymentIntent in this path.

Relevant implementation:

- [CheckoutGuestDetailsPage.tsx](../frontend/src/pages/CheckoutGuestDetailsPage.tsx#L272) creates the reservation and adds guest data before navigating to payment.
- [CheckoutPaymentPage.tsx](../frontend/src/pages/CheckoutPaymentPage.tsx#L120) creates the local booking after Stripe reports success.
- [StripeCheckout.tsx](../frontend/src/components/payment/StripeCheckout.tsx#L85) confirms the payment; its PaymentIntent setup is in the same file.
- [PaymentController.php](../api/src/Controller/PaymentController.php#L177) creates a PaymentIntent without manual capture; the webhook behavior is in the same controller.
- [LocalBookingController.php](../api/src/Controller/LocalBookingController.php#L43) persists the local booking and handles the XS2Event error.
- [XS2EventBookingBridge.php](../api/src/Service/XS2EventBookingBridge.php#L41) creates the XS2Event booking.
- [PAID-ORDERS-XS2-INCIDENT-FINDINGS.md](./PAID-ORDERS-XS2-INCIDENT-FINDINGS.md) contains the production-dump findings.

## 2. XS2Event API capabilities and limits

The official [XS2Event booking flow](https://docs.xs2event.com/booking-flow.html) documents:

- A reservation is a temporary ticket allocation, recommended to ensure tickets are reserved during checkout.
- An uncompleted reservation is voided after 30 minutes.
- The reservation request's `net_rate` and `currency_code` must match the corresponding ticket response.
- Event-specific guest data may be required before finalizing a booking (`pre_checkout`); other guest data may be supplied later (`pre_download`).
- A reservation is finalized into a booking using `POST /v1/bookings`.
- The `payment_method` on that booking must be allowed under the distributor's XS2Event contract.

The [reservation endpoint](https://docs.xs2event.com/operations/reservations_post.html) returns reservation status and `valid_until`. The [booking endpoint](https://docs.xs2event.com/operations/bookings_post.html) returns a booking ID and booking-order IDs. The booking response example includes financial status `OPEN` and logistics status `PROCESSING`; a booking ID alone should therefore not be treated as proof that e-tickets have been delivered or that all fulfillment steps are complete.

The [booking-orders list endpoint](https://docs.xs2event.com/operations/bookingorderslist_get.html) exposes fields including `accepted_gt`, `guestdata_status`, `logistic_status`, and ticket status. These can support post-booking verification, but XS2Event must confirm which combination of statuses constitutes a binding, supplier-accepted booking for our contract. The [OpenAPI specification](https://docs.xs2event.com/assets/openapi.json) documents looking up bookings by reservation ID at `GET /v1/bookings/reservation/{reservation_id}`.

The public documentation reviewed does not establish a separate “check stock and guarantee the final ticket purchase” operation beyond creating the temporary reservation and finalizing it as a booking. It also does not establish idempotency guarantees or a booking-status webhook. Use supplier lookup/polling and reconciliation unless XS2Event confirms additional capabilities.

## 3. Stripe authorization and later capture

Stripe supports separate authorization and capture for eligible payment methods. With a manually captured PaymentIntent, successful authorization normally leaves the PaymentIntent in `requires_capture`; the server later captures it. See Stripe's [manual capture guide](https://docs.stripe.com/payments/place-a-hold-on-a-payment-method) and [PaymentIntent capture API](https://docs.stripe.com/api/payment_intents/capture).

This is technically feasible with the existing Stripe PaymentIntent integration, but requires changes to both the backend and frontend:

- Create PaymentIntents with manual capture for this checkout flow.
- Permit only payment methods that support separate authorization/capture, or explicitly define another safe flow for unsupported methods. The current automatic-payment-method setup may offer methods with different capture support.
- Treat `requires_capture` as **authorized**, not paid.
- Capture through the server only after the agreed XS2Event acceptance condition is met.
- Update the frontend and webhook handlers, which currently treat `succeeded` as the success condition and do not implement an authorization-first state.

Card authorization is a temporary hold on the customer's available funds, not a completed charge. Authorization windows differ by payment method, card brand, and transaction classification; Stripe documents standard online card windows and exceptions. The reservation's 30-minute lifetime is likely the tighter sequencing constraint. If an authorization is canceled or expires, the issuer may take additional time to remove the pending hold from the customer's account.

## 4. Recommended transaction sequence

### A. Persist and reserve

1. Create a durable local order with a unique, stable reference before any payment attempt. Store its status as pending and persist the requested ticket IDs, quantities, event, exact currency/rates, and guest data.
2. Create the XS2Event reservation using the exact ticket rates/currencies returned by XS2Event. Store the reservation ID, status, and `valid_until` server-side; associate it with the local order, preferably using the available external reference field.
3. Check that the reservation is active and contains the requested ticket items. Submit all required `pre_checkout` guest data and validate the response before continuing.

### B. Authorize payment

4. Calculate the final amount on the server from the persisted order, using integer minor units and explicit rounding rules.
5. Create a Stripe PaymentIntent with manual capture and metadata containing the stable local order reference. Verify authorization server-side and persist the PaymentIntent ID and authorization state.
6. Keep the customer informed that the card has been authorized and is temporarily held while ticket confirmation completes. Enforce the XS2Event `valid_until` window and stop if insufficient time remains.

### C. Finalize supplier booking and capture

7. Finalize the reservation with `POST /v1/bookings`, sending the contract-approved XS2Event payment method and stable booking/invoice references. Persist the attempt before making the external request.
8. Persist the full outcome safely (redacted), including HTTP/result classification, XS2Event booking ID, booking-order IDs, and returned statuses. Query by reservation ID or booking ID to verify supplier acceptance according to written XS2Event guidance.
9. Capture the Stripe PaymentIntent on the server only after the agreed acceptance criteria pass. Mark the order paid and fulfilled only after capture is confirmed.
10. Send the final customer confirmation and ticket instructions only after supplier acceptance and successful payment capture.

The XS2Event `payment_method` is the supplier/contract settlement method, not the customer's Stripe method. The current bridge defaults to `invoice`. Confirm that this is valid for the account and whether creating an XS2Event booking before Stripe capture creates an invoice or other payment obligation to XS2Event.

## 5. Failure and uncertain-outcome handling

| Condition | Safe action |
|---|---|
| XS2Event reservation fails or is already expired | Do not authorize or capture. Tell the customer the tickets could not be held and allow a fresh attempt. |
| Stripe authorization fails | Do not finalize the XS2Event booking. Let the reservation expire or void it if XS2Event supports that operation. |
| XS2Event returns a definitive booking rejection | Do not capture. Cancel the uncaptured PaymentIntent, record the rejection, and alert operations/customer as appropriate. |
| XS2Event times out, returns a 5xx, or the response is malformed/uncertain | Mark the order `supplier_outcome_unknown`. Do not blindly repeat `POST /v1/bookings`. Reconcile by reservation ID and booking-order lookup first. If a booking exists, persist it and proceed according to its verified state. Retry creation only after establishing no booking was created. |
| XS2Event confirms the booking but Stripe capture fails | Do not represent the order as paid. Alert operations immediately, use a controlled capture/recovery path, and follow the agreed supplier cancellation/void process if capture cannot be completed. |
| Reservation expires while outcome is unknown | Escalate immediately. Do not create a replacement booking until the original reservation/booking has been reconciled. Resolve the authorization before it expires, taking supplier status and financial obligations into account. |

These are separate external systems and do not support a shared atomic commit. There is an unavoidable case where XS2Event accepts a booking but Stripe cannot capture. The workflow reduces risk; it cannot eliminate this compensation case. Supplier cancellation rights, invoice terms, and payment-method contract terms determine the commercial exposure.

## 6. Tracking, monitoring, and notifications

Use explicit independent order/payment/supplier states, for example:

`order_pending → reservation_active → payment_authorized → supplier_booking_pending → supplier_confirmed → capture_pending → paid_fulfilled`

with exception states such as `reservation_expired`, `payment_authorization_failed`, `supplier_rejected`, `supplier_outcome_unknown`, `capture_failed`, and `manual_review`.

Implement:

- Durable processing (for example, an outbox/queue) so a browser closing or API process failure cannot lose the payment-to-booking work.
- Idempotent event processing and an atomic local claim to prevent concurrent supplier attempts. Confirm XS2Event's idempotency/duplicate behavior; the public docs reviewed do not prove support for an idempotency key.
- Immediate administrator/on-call alerting for supplier rejection, unknown outcomes, capture failures, expiring reservations with work in progress, and orders stuck in intermediate states.
- Customer notifications that distinguish a card authorization from a charge and a supplier booking from ticket delivery. Do not use “Booking Confirmed” before the supplier/payment gates pass.
- Structured logs with local order reference, reservation ID, PaymentIntent ID, supplier booking/order IDs, request/response timestamps, retry count, and error class. Never persist or log Stripe client secrets or unnecessary personal data.
- A reconciliation job that compares local orders, Stripe authorization/capture state, XS2Event bookings, and booking-order status. Alert on any missing or stale relationship.
- A durable notification/audit record and monitoring of notification delivery failures.
- Correction of the existing admin unsynced-booking query, which filters for `succeeded` although the bookings schema and affected row use `completed`.

## 7. Feasibility and risks

**Technically:** feasible with moderate-to-significant changes. The app already creates reservations before payment and uses Stripe PaymentIntents; it already has a bridge that finalizes a reservation into an XS2Event booking. The main changes are to create/persist the local order earlier, use manual capture, validate supplier acceptance, and add durable state transitions, recovery, and alerts.

**Commercially:** not yet confirmed. XS2Event's public docs require a contract-allowed supplier payment method. A supplier booking may create a payable obligation before the customer capture; obtain written confirmation of acceptance semantics, contract settlement consequences, and cancellation/void terms.

**Operationally:** the existing 30-minute reservation window requires a fast, reliable path. Customer authentication, API latency, and retries must fit inside it. If the flow cannot complete in time, release/cancel the authorization where safe and restart only after reconciliation.

**Accounting:** the incident dump showed a one-cent discrepancy between the local order total and Stripe amount, consistent with the code converting a floating-point amount to cents by integer truncation. Use server-calculated integer minor units and test rounding as part of this work.

## 8. Required XS2Event and Stripe confirmations before implementation

Ask XS2Event:

1. Which booking/order response statuses mean the booking is accepted and tickets are secured for our account?
2. Does `POST /v1/bookings` create an immediate supplier purchase/invoice even while logistics are `PROCESSING`?
3. How can we reliably reconcile a request that timed out after XS2Event may have created the booking?
4. Are booking creation or `external_reference_id` / `booking_reference` unique/idempotent? Is there a supported idempotency mechanism?
5. Can reservations be canceled or extended, and is the 30-minute expiry fixed?
6. What are the permitted `payment_method` values for our contract, and what happens financially if customer capture subsequently fails?
7. Is there a webhook/callback for supplier acceptance, rejection, or booking-order status changes?

Confirm with Stripe:

1. Which customer payment methods in the current account and PaymentElement support manual capture for these transactions?
2. Which webhook events/statuses will be used to durably record authorization, capture, cancellation, and failure?
3. The practical authorization windows and customer-facing hold behavior for the selected payment methods.

## 9. Implementation order and verification

1. **Operational stabilization:** reconcile the existing incident and manually review paid-but-unsynced bookings.
2. **State and persistence:** create durable pre-payment order records and separate payment from supplier status.
3. **Manual authorization:** implement an eligible-method authorization path and server-side verification.
4. **Supplier finalization and capture:** add accepted-status validation, safe reconciliation, controlled retries, and capture after approval.
5. **Alerting and reconciliation:** add admin/customer notifications, audit records, monitoring, and scheduled checks.
6. **Rollout:** test in a supplier-approved test environment, deploy gradually, verify operational alerts and reconciliation, and maintain a rollback procedure.

Tests must cover successful reservation/authorization/booking/capture; expired reservations; missing guest data; insufficient time; authorization failures; supplier rejections; malformed responses; timeouts where the booking did and did not succeed; duplicate webhook delivery; concurrent retries; capture failures after supplier acceptance; notification delivery failure; and amount/currency rounding.

## Sources

- [XS2Event booking flow](https://docs.xs2event.com/booking-flow.html)
- [XS2Event create reservation](https://docs.xs2event.com/operations/reservations_post.html)
- [XS2Event create booking](https://docs.xs2event.com/operations/bookings_post.html)
- [XS2Event booking orders list](https://docs.xs2event.com/operations/bookingorderslist_get.html)
- [XS2Event guest data requirements](https://docs.xs2event.com/guest-data.html)
- [XS2Event OpenAPI specification](https://docs.xs2event.com/assets/openapi.json)
- [Stripe place a hold / manual capture](https://docs.stripe.com/payments/place-a-hold-on-a-payment-method)
- [Stripe PaymentIntent capture API](https://docs.stripe.com/api/payment_intents/capture)

---

**No code, database, payment, or supplier changes were made during this analysis.**
