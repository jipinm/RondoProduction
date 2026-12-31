# Paid Order Without an XS2Event Booking

**Client incident explanation and proposed corrective plan**  
**December 1, 2026**

## Executive summary

The production data contains one matching local booking for two tickets. It records a successful Stripe payment, but no XS2Event booking ID; the stored XS2Event error is generic and the e-ticket status is pending.

The **confirmed process-level cause** is the order of operations: the customer’s payment was captured before the application finalized and verified the XS2Event booking. When the supplier step failed, the application recorded the error but continued its local booking/confirmation flow. There was no automatic retry or formal administrator alert.

The **precise technical cause of the XS2Event failure is not confirmed**. The supplied dump does not contain the request/response body, production application logs, or supplier-side records. In the inspected code, the same generic error is raised if a decoded response lacks the expected `booking_id`; that is a possible explanation, not a verified incident fact.

## How and why the previous flow was implemented

The checkout first creates an XS2Event reservation and submits guest data. It then captures payment through Stripe. After Stripe reports success, the frontend creates the local booking and the backend calls XS2Event to finalize the reservation.

The approach avoided creating duplicate local rows, but it also meant the payment was already captured before the supplier booking was known to have succeeded.

## Could a unique order ID have avoided this design?

Yes. A stable local order ID, protected by a database uniqueness constraint, can identify one order from checkout through payment and XS2Event booking. The application can create one pending row first and update that same row as payment, reservation, and booking states change. This avoids duplicate local rows without delaying local order creation until after payment.

That ID is useful for correlating records and reconciling outcomes, but it does not automatically make every external request safe to repeat. Stripe and XS2Event each need their own idempotency or duplicate-detection guarantees. The reviewed public XS2Event documentation does not establish that booking creation accepts an idempotency key or guarantees that repeated requests produce only one booking. If a request times out after XS2Event has accepted it, the application must look up the outcome before retrying; a local unique key alone cannot prevent a second supplier booking.

Based on the code comment and history available, the documented reason for the old approach was avoiding duplicate local records. We cannot establish any additional design rationale from the available evidence. Avoiding duplicate rows was a valid concern, but making it the reason to postpone local order tracking—and then capturing payment before supplier confirmation—was not a sufficiently safe trade-off for a financial booking flow. This is a workflow/design shortcoming; correcting it does not require rebuilding the entire system. The proposed change is to retain one durable order and its state transitions, add provider-specific duplicate protection where supported, and handle uncertain outcomes through lookup, reconciliation, and alerts.

## Can XS2Event booking happen before the customer pays?

**The public XS2Event documentation does not show a requirement for the customer’s Stripe payment to be completed before `POST /v1/bookings`.** The documented request is based on an XS2Event reservation and booking information; its `payment_method` must be allowed under our XS2Event contract. That field describes supplier settlement, not the customer’s Stripe status.

Therefore, creating the XS2Event booking before capturing the customer’s payment appears technically possible. However, the supplier may create a financial obligation when that booking is finalized. If the customer’s payment then fails or is abandoned, the business could have a supplier booking without customer funds.

The safer proposal is to authorize the customer’s eligible card first, without capturing it; finalize and verify the XS2Event booking; then capture the card. Stripe supports separate authorization/capture for eligible payment methods, but not all payment methods qualify. This reduces the customer-charge risk while checking that funds are available. It cannot remove every risk: if XS2Event accepts the booking but Stripe capture later fails, the supplier obligation may remain.

## XS2Event API constraints and uncertainties

- **Temporary reservation:** The public booking guide says reservations hold tickets for 30 minutes. The reservation update API includes `valid_until`, but the public documentation does not clearly establish whether the hold can be extended.
- **Reservation is not a completed booking:** The reservation must be finalized with `POST /v1/bookings`; exact ticket rates/currency and event-required guest data must be provided.
- **Booking ID versus ticket confirmation:** The create-booking response provides booking and booking-order IDs, but examples show statuses such as `OPEN` and `PROCESSING`. The public docs do not define one universal status as proof that tickets are accepted and secured for our contract.
- **Supplier terms apply:** The XS2Event `payment_method` must be allowed under our contract. We need to confirm whether finalizing a booking creates an invoice or other obligation and whether it can be canceled if customer payment fails.
- **Timeout recovery:** The public API provides lookup/list endpoints, including lookup by reservation ID, but the reviewed docs do not document booking-creation idempotency guarantees or a booking-status webhook. An uncertain request must be reconciled before retrying to avoid duplicate bookings.
- **No shared transaction:** Stripe and XS2Event cannot commit as one atomic operation. A safe process must track and resolve partial success in either system.

## Proposed customer workflow

1. **Create one local pending order** with a stable reference before checkout; update its state rather than creating duplicate pending/confirmed records.
2. **Reserve tickets with XS2Event** and persist the reservation ID, validity time, ticket details, and required guest data.
3. **Authorize the customer’s eligible payment method without capturing it.**
4. **Finalize the XS2Event reservation** and verify the booking/order status using an acceptance rule confirmed by XS2Event.
5. **Capture the payment only after supplier acceptance.**
6. **Mark the order paid/confirmed and notify the customer** only after supplier acceptance and successful capture.

If XS2Event rejects the booking, do not capture; cancel the authorization and notify the customer. If XS2Event times out or the outcome is uncertain, look up the booking by reservation/reference before retrying. If the supplier booking succeeds but capture fails, alert operations immediately and follow the agreed supplier cancellation or manual recovery process.

## Prevention, monitoring, and notifications

The proposed implementation will keep payment status separate from supplier-booking status; persist each transition and API attempt; use safe, bounded retries and duplicate protection; and reconcile local orders against Stripe and XS2Event. An administrator should be alerted immediately to supplier rejection, uncertain outcomes, capture failures, or overdue orders. Customer messages should distinguish a temporary authorization from a charge and must not describe a booking as confirmed until the agreed checks pass.

Logs and alerts should include safe order/reservation/booking references and error details, but exclude payment secrets and unnecessary personal data. The existing unsynced-booking admin filter also needs correction so completed payments are visible for recovery.

## Confirmations required from XS2Event

Before implementation, obtain written confirmation of:

1. **Booking acceptance:** Which create-booking response and booking-order statuses mean tickets are accepted and secured? Are `OPEN` and `PROCESSING` normal interim states?
2. **Reservation hold:** Is the 30-minute expiry fixed? Can reservations be extended, and how should `valid_until` be used?
3. **Payment ordering and obligations:** Can `POST /v1/bookings` be called before customer payment capture? Does finalizing it create an immediate invoice or financial obligation?
4. **Payment reference:** Can the booking request omit the customer’s Stripe reference before capture? Can it be added or updated afterward?
5. **Timeouts and duplicates:** Can a booking be found reliably by reservation/reference after a timeout? Is lookup immediately consistent? Does XS2Event support idempotency or unique external references?
6. **Cancellation:** Can an accepted booking be voided/canceled if customer payment capture fails, and what fees or deadlines apply?
7. **Contract and events:** Which supplier `payment_method` values are permitted? Are booking acceptance/failure webhooks or callbacks available?

## Next steps

Obtain XS2Event’s written answers and confirm Stripe’s eligible payment methods and authorization windows. Then finalize the supplier-acceptance gate and compensation process, implement the revised workflow, and test rejection, timeout/uncertain outcomes, duplicate prevention, capture failure, reconciliation, and notifications before rollout.

## References

- [XS2Event booking flow](https://docs.xs2event.com/booking-flow.html)
- [XS2Event create reservation](https://docs.xs2event.com/operations/reservations_post.html)
- [XS2Event create booking](https://docs.xs2event.com/operations/bookings_post.html)
- [XS2Event booking orders](https://docs.xs2event.com/operations/bookingorderslist_get.html)
- [Stripe authorization and manual capture](https://docs.stripe.com/payments/place-a-hold-on-a-payment-method)
- [Detailed incident findings](./PAID-ORDERS-XS2-INCIDENT-FINDINGS.md)
- [Payment/booking flow analysis](./XS2-PAYMENT-BOOKING-FLOW-ANALYSIS.md)
