// A copy of the cart taken at checkout, so "Update Cart" can bring the shopper back to it.
const KEY = 'cartReturn';

export const saveCartForReturn = <T>(eventId: string, cartItems: T[]): void => {
  sessionStorage.setItem(KEY, JSON.stringify({ eventId, cartItems }));
};

export const readSavedCart = <T>(): { eventId: string; cartItems: T[] } | null => {
  try {
    return JSON.parse(sessionStorage.getItem(KEY) || 'null');
  } catch {
    return null;
  }
};
