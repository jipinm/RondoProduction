// The API freezes amount and currency per order key, so a changed cart needs a new key.
export const getOrderKey = (
  cartItems: { ticket: { ticket_id: string }; quantity: number }[],
  currency: string,
  total: number
): string => {
  const signature = [currency, total, ...cartItems.map((i) => `${i.ticket.ticket_id}:${i.quantity}`)].join('|');
  const stored = sessionStorage.getItem('checkoutOrderKey');
  if (stored && sessionStorage.getItem('checkoutOrderSignature') === signature) return stored;

  const key = `ord_${crypto.randomUUID?.() || `${Date.now()}_${Math.random().toString(36).slice(2)}`}`;
  sessionStorage.setItem('checkoutOrderKey', key);
  sessionStorage.setItem('checkoutOrderSignature', signature);
  return key;
};
