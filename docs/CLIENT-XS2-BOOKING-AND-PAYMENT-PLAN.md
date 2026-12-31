# Booking and Payment Flow: Findings and Proposed Improvement

**Client summary | December 1, 2026**

## Summary

Our review found that the current checkout can capture a customer's payment before the final XS2Event booking is created. If that supplier step then fails or has an uncertain result, the customer may have been charged without a confirmed supplier booking. The application records the error, but does not automatically retry or formally alert an administrator; its customer confirmation flow can also continue after the supplier error.

The supplied incident evidence confirms a successful payment record and a missing XS2Event booking ID. It does not include XS2Event's response or supplier logs, so the precise cause of that individual failure remains unverified.

## How the current flow works—and why

The application first creates an XS2Event reservation and submits guest details. It then takes payment through Stripe. After Stripe reports the payment as successful, the application creates its local booking and asks XS2Event to finalize the reservation.

The code comment explains that local booking creation was moved until after payment to avoid duplicate local records—one pending record and another confirmed record. This was intended to prevent duplicate bookings in the application. However, the result is that Stripe can capture payment before the final XS2Event booking request succeeds. The XS2Event documentation does not require this payment-first ordering.

When the XS2Event request fails, the application saves/logs the error but continues the local flow. There is no formal administrator alert or automatic retry.

## What XS2Event and Stripe allow

XS2Event documents a reservation as a temporary ticket allocation, recommended during checkout. The documented hold is **30 minutes**; the reservation must be finalized within that period. Required guest details and the exact ticket price/currency must also be supplied. Finalizing a reservation uses `POST /v1/bookings`.

The booking response provides booking and booking-order IDs, but documentation examples also show statuses such as `OPEN` and `PROCESSING`. Therefore, receiving a booking ID may not mean tickets have been delivered or every supplier-fulfillment step is complete. XS2Event should confirm which status means tickets are accepted and secured under our contract.

Stripe supports authorization followed by separate capture for eligible payment methods. The customer’s card can be authorized (held) first, with capture performed later. This does not work for every payment method, and an authorization expires if not captured within its permitted window.

## Current XS2Event API limitations

These are limitations or uncertainties in the public API documentation reviewed—not proof that XS2Event has no private or contract-specific capability:

- **Short-lived allocation:** A reservation holds tickets for 30 minutes. The reservation update schema includes `valid_until`, but the documentation does not clearly state whether the hold can be extended or under what conditions.
- **Reservation is not a completed purchase:** The hold is temporary. `POST /v1/bookings` finalizes it and creates a booking. That call may create a supplier/payment obligation under our XS2 contract.
- **Booking ID is not a clear delivery guarantee:** The create-booking response includes booking identifiers, while example status values include `OPEN` and `PROCESSING`. Public docs do not define one universal status as “tickets are irrevocably secured and ready for customer confirmation.”
- **Guest and price requirements vary:** Exact ticket rate/currency must match XS2Event's ticket data, and event-specific guest fields may be mandatory before finalizing (`pre_checkout`). Other data may be required before ticket download (`pre_download`).
- **Contract controls supplier payment method:** The `payment_method` in the XS2Event booking request must be permitted by our supplier contract. It is not the customer's Stripe payment method.
- **Uncertain request outcomes need reconciliation:** The public reference includes lookup/list endpoints, including lookup by reservation ID, but does not document booking-create idempotency guarantees or a booking-status webhook. After a timeout, retrying blindly could create a duplicate.
- **No shared payment/supplier transaction:** XS2Event and Stripe cannot atomically commit together. Authorization-then-capture reduces customer risk, but a supplier booking may exist even if later Stripe capture fails.

## What we can say about the original implementation

The code history shows the checkout flow and its rationale in the initial production commit dated **March 3, 2026**. Its code comment says the local booking was created after payment to avoid duplicate local records (“one pending, one confirmed”). This appears to be an application design choice—not an XS2Event requirement. The current documented XS2Event flow supports reserving tickets before payment and finalizing that reservation later.

The implementation did account for some API constraints: it creates an XS2Event reservation before payment, supplies guest data, and later finalizes the reservation using `POST /v1/bookings`. But it captures the customer's Stripe payment before that final supplier call, and it does not durably record the local order before payment, automatically retry/reconcile supplier outcomes, or notify an administrator of failure.

The public XS2Event documentation is not versioned in the materials reviewed, and no archived copy from March 2026 was available. Therefore, we cannot verify whether every current API rule—such as the 30-minute hold period or current response/status fields—was identical when the implementation was first committed. The source establishes the code's stated rationale; it does not establish what the implementer knew or which historical documentation version they consulted.

## Proposed safer flow

1. Save a local pending order and its unique reference before taking payment.
2. Reserve the exact tickets with XS2Event and store the reservation ID and expiry time.
3. Authorize the customer’s eligible payment method without capturing it.
4. Finalize the reservation with XS2Event and verify the booking and supplier acceptance using the status agreed with XS2Event.
5. Capture the payment only after that acceptance condition is met.
6. Confirm the order to the customer only after the supplier booking is accepted and payment capture succeeds.

If XS2Event definitively rejects a booking, cancel the uncaptured payment authorization and notify the customer. If XS2Event times out or the result is uncertain, first look up the booking using its reservation/reference; do not blindly submit another booking request, since the first request may have succeeded. If the supplier booking succeeds but Stripe capture fails, alert operations immediately and follow an agreed supplier cancellation or manual recovery process.

## Safeguards and limitations

- **Reservation time limit:** The flow must complete within XS2Event’s 30-minute reservation window.
- **Supplier confirmation:** XS2Event must define the booking/order status that constitutes accepted, secured tickets; a booking ID alone may not prove ticket delivery.
- **Payment method eligibility:** Stripe manual capture is only available for eligible methods. XS2Event’s `payment_method` is governed by the supplier contract and is separate from the customer’s Stripe method.
- **No shared transaction:** Stripe and XS2Event cannot commit as one atomic operation. If XS2Event accepts a booking but Stripe capture fails, supplier costs may still arise. Contractual cancellation and payment terms must be confirmed.
- **Failure visibility:** Add immediate administrator alerts, clear customer status messages, durable error/audit records, safe retries, and scheduled reconciliation of payments against supplier bookings.

## Recommendation and next steps

Proceed with an authorization → XS2Event booking and acceptance check → Stripe capture workflow, subject to XS2Event confirming acceptance statuses and cancellation/payment terms, and Stripe confirming eligible payment methods. Add persistent order tracking, reconciliation, and immediate failure alerts as part of the change.

Before implementation, confirm with XS2Event:

1. Which create-booking response and booking-order status(es) mean the supplier has accepted the booking and tickets are secured? Are `OPEN` and `PROCESSING` expected interim values?
2. Is the 30-minute reservation expiry fixed? Can a reservation be extended, and how should its `valid_until` value be interpreted?
3. After a timeout, can XS2Event reliably find a booking by reservation ID/reference, and is that lookup immediately consistent?
4. Does XS2Event support idempotency or uniqueness for booking creation, `booking_reference`, or `external_reference_id`?
5. What supplier invoice/payment obligation is created by finalizing a booking, and can it be canceled/voided if Stripe capture fails?
6. Which `payment_method` values are allowed under our contract?
7. Are booking acceptance/failure webhooks or other callbacks available?

No code or production changes have been made. The findings and recommendations are based on the current implementation and the public documentation reviewed; final workflow gates depend on XS2Event and Stripe account/contract confirmation.

## References

- [XS2Event booking flow](https://docs.xs2event.com/booking-flow.html)
- [XS2Event create reservation](https://docs.xs2event.com/operations/reservations_post.html)
- [XS2Event create booking](https://docs.xs2event.com/operations/bookings_post.html)
- [XS2Event booking orders](https://docs.xs2event.com/operations/bookingorderslist_get.html)
- [Stripe authorization and manual capture](https://docs.stripe.com/payments/place-a-hold-on-a-payment-method)
- [Detailed incident findings](./PAID-ORDERS-XS2-INCIDENT-FINDINGS.md)
- [Detailed booking/payment analysis](./XS2-PAYMENT-BOOKING-FLOW-ANALYSIS.md)
