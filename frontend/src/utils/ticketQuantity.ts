import type { Ticket } from '../services/apiRoutes';

// XS2Event rejects a reservation (422) whose quantity breaks these ticket rules.
const isAllowed = (ticket: Ticket, quantity: number): boolean => {
  const flags: string[] = ticket.flags || [];
  if (quantity < 1 || quantity > ticket.stock) return false;
  if ((ticket.options?.pairs_only || flags.includes('pairs_only')) && quantity % 2 !== 0) return false;
  if (flags.includes('no_max_minus_1') && quantity === ticket.stock - 1) return false;
  return flags.every((flag) => {
    const limit = /^max_(\d+)_sale$/.exec(flag);
    return !limit || quantity <= Number(limit[1]);
  });
};

/** Next permitted quantity above (step 1) or below (step -1) the current one, or null. */
export const nextQuantity = (ticket: Ticket, current: number, step: 1 | -1): number | null => {
  for (let q = current + step; q >= 1 && q <= ticket.stock; q += step) {
    if (isAllowed(ticket, q)) return q;
  }
  return null;
};
