import { parseApiDate } from './dateUtils';

// A hold with this much time (or less) left is too close to expiry to take payment
export const HOLD_SAFETY_MARGIN_MS = 120_000;

export const HOLD_EXPIRING_MESSAGE =
  'Your ticket hold is about to expire, so we cannot safely continue. No payment has been taken. Please go back to your cart and select your tickets again.';

/**
 * When the hold ends, in this device's clock time (NaN if unknown).
 * With `requestedAt`, uses the hold's lifetime (valid_until - created), so a wrong
 * device clock or timezone has no effect. Otherwise reads valid_until as UTC.
 */
export const getHoldDeadline = (
  hold: { valid_until?: string; created?: string },
  requestedAt?: number
): number => {
  if (!hold.valid_until) return NaN;
  const validUntil = parseApiDate(hold.valid_until).getTime();
  if (requestedAt === undefined || !hold.created) return validUntil;
  return requestedAt + (validUntil - parseApiDate(hold.created).getTime());
};

export const isHoldTooClose = (deadline: number): boolean =>
  !Number.isFinite(deadline) || deadline - Date.now() <= HOLD_SAFETY_MARGIN_MS;
