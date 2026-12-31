const PAYMENT_LABELS: Record<string, string> = {
  not_started: 'Not paid',
  pending: 'Processing',
  authorized: 'Card authorised, not charged',
  captured: 'Paid',
  completed: 'Paid',
  cancel_pending: 'Being checked',
  cancelled: 'Not charged',
  failed: 'Payment failed',
  refund_pending: 'Refund in progress',
  refunded: 'Refunded',
  partially_refunded: 'Partly refunded',
  refund_failed: 'Refund being arranged',
};

const TICKET_ORDER_LABELS: Record<string, string> = {
  not_started: 'Waiting',
  outcome_unknown: 'Being confirmed',
  accepted: 'Confirmed',
  manual_review: 'Being checked by our team',
  rejected: 'Not available',
  cancelled: 'Cancelled',
};

export const paymentLabel = (status?: string): string =>
  PAYMENT_LABELS[status || 'pending'] ?? 'Processing';

export const ticketOrderLabel = (status?: string): string =>
  TICKET_ORDER_LABELS[status || 'not_started'] ?? 'Being confirmed';
