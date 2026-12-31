import { useState } from 'react';
import { customerApiClient } from '../services/customerApiClient';
import { API_ENDPOINTS, type Reservation, type Guest } from '../services/apiRoutes';

const describeReservationError = (err: any): string => {
  const itemError = err?.responseData?.items?.find((item: any) => item?.error)?.error;
  if (itemError?.type === '/errors/limited-stock') {
    return `The ticket seller only allows ${itemError.available} of this ticket to be booked at a time, but your cart has ${itemError.quantity}. Please change the quantity in your cart and try again.`;
  }
  return itemError?.detail || err?.message || 'We could not reserve these tickets. Please try again.';
};

interface CreateReservationData {
  items: Array<{
    ticket_id: string;
    quantity: number;
    net_rate: number; // Must be integer in cents (e.g., 263962 for $2639.62)
    currency_code: string;
  }>;
}

interface CartItemForGuests {
  ticket_id: string;
  quantity: number;
}

interface UseReservationResult {
  reservation: Reservation | null;
  loading: boolean;
  error: string | null;
  createReservation: (data: CreateReservationData) => Promise<Reservation | null>;
  addGuestData: (reservationId: string, guests: Guest[], cartItems: CartItemForGuests[]) => Promise<boolean>;
  clearReservation: () => void;
}

export const useReservation = (): UseReservationResult => {
  const [reservation, setReservation] = useState<Reservation | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const createReservation = async (data: CreateReservationData): Promise<Reservation | null> => {
    try {
      setLoading(true);
      setError(null);
      
      const response = await customerApiClient.post<Reservation>(API_ENDPOINTS.RESERVATIONS, data);
      const newReservation = response.data;
      setReservation(newReservation);
      return newReservation;
    } catch (err: any) {
      const errorMessage = describeReservationError(err);
      setError(errorMessage);
      return null;
    } finally {
      setLoading(false);
    }
  };

  const addGuestData = async (reservationId: string, guests: Guest[], cartItems: CartItemForGuests[]): Promise<boolean> => {
    try {
      setLoading(true);
      setError(null);
      
      // Build XS2Event-format items array: distribute guests across ticket items by quantity
      let guestIndex = 0;
      const items = cartItems.map(item => {
        const itemGuests = guests.slice(guestIndex, guestIndex + item.quantity);
        guestIndex += item.quantity;
        return {
          ticket_id: item.ticket_id,
          quantity: item.quantity,
          guests: itemGuests
        };
      });
      
      await customerApiClient.post(`${API_ENDPOINTS.RESERVATIONS}/${reservationId}/guestdata`, { items });
      return true;
    } catch (err: any) {
      const errorMessage = err?.message || 'Failed to add guest data';
      setError(errorMessage);
      return false;
    } finally {
      setLoading(false);
    }
  };

  const clearReservation = () => {
    setReservation(null);
    setError(null);
  };

  return {
    reservation,
    loading,
    error,
    createReservation,
    addGuestData,
    clearReservation,
  };
};
