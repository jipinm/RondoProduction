import React, { useState, useEffect } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { User, Mail, Lock, ChefHat } from 'lucide-react';
import { useAuth } from '../services/customerAuth';
import { useBooking } from '../hooks/useBooking';
import DOMPurify from 'dompurify';
import StripeCheckout from '../components/payment/StripeCheckout';

import type { Ticket, Reservation } from '../services/apiRoutes';
import type { GuestFormData } from '../utils/validation';
import styles from './CheckoutPage.module.css';
import { roundToCurrency } from '../utils/money';
import { getOrderKey } from '../utils/orderKey';
import { readSavedCart } from '../utils/cartReturn';
import { getHoldDeadline, isHoldTooClose, HOLD_EXPIRING_MESSAGE } from '../utils/holdDeadline';

// Payment details returned from Stripe
interface StripePaymentDetails {
  payment_intent_id: string;
  payment_method_id: string | null;
  customer_id: string | null;
  amount: number;
  currency: string;
  status: string;
  created: number;
  charge_id: string | null;
}

// Included hospitality info (read-only, no pricing)
interface IncludedHospitality {
  hospitality_id: number;
  name: string;
  description?: string | null;
}

interface CartItem {
  ticket: Ticket;
  quantity: number;
  finalPriceUSD?: number;
  markupAmount?: number;
  includedHospitalities?: IncludedHospitality[];
  totalPricePerTicket?: number;
}

interface CheckoutState {
  cartItems: CartItem[];
  eventData: {
    event_name: string;
    tournament_name: string;
    season: string;
    date_start: string;
    venue_name: string;
    city: string;
  };
  guests: GuestFormData[];
  reservation: Reservation;
  holdDeadline?: number;
  guestRequirements?: import('../services/apiRoutes').EventGuestRequirements | null;
  userInfo?: any;
  markupsData?: Record<string, any>;
  selectedCurrencyCode?: string;
}

const CheckoutPaymentPage: React.FC = () => {
  const navigate = useNavigate();
  const location = useLocation();
  const state = location.state as CheckoutState;
  
  // Debug: Log the received state
  if (state) {
  }
  
  const [error, setError] = useState<string | null>(null);
  const [holdExpired, setHoldExpired] = useState(false);
  const [returnEventId] = useState(() => readSavedCart()?.eventId);
  const [pendingBookingId, setPendingBookingId] = useState<number | undefined>();

  const { customer } = useAuth();
  const { error: bookingError } = useBooking();

  // Calculate total amount using pre-calculated final prices
  // Hospitality is now inclusive with ticket price — no separate pricing
  const calculateTotal = (): number => {
    if (!state?.cartItems) return 0;
    return state.cartItems.reduce((total, item) => {
      const price = item.finalPriceUSD !== undefined ? item.finalPriceUSD : item.ticket.face_value;
      return total + (price * item.quantity);
    }, 0);
  };

  const orderTotal = roundToCurrency(calculateTotal(), state?.selectedCurrencyCode || 'USD');

  // Get currency — use the currency selected at checkout time
  const getCurrency = () => {
    return state?.selectedCurrencyCode || 'USD';
  };

  // NOTE: Booking is now created AFTER payment success, not on page load
  // This prevents duplicate bookings (one pending, one confirmed)

  // Redirect if no state
  useEffect(() => {
    if (!state) {
      navigate('/checkout');
    }
  }, [state, navigate]);

  const holdDeadline = state?.holdDeadline ?? (state?.reservation ? getHoldDeadline(state.reservation) : NaN);

  useEffect(() => {
    if (!state) return;
    if (isHoldTooClose(holdDeadline)) {
      setError(HOLD_EXPIRING_MESSAGE);
      setHoldExpired(true);
      return;
    }
    const orderKey = getOrderKey(state.cartItems, state.selectedCurrencyCode || 'USD', orderTotal);
    const createPendingOrder = async () => {
      try {
        const response = await fetch(`${import.meta.env.VITE_CUSTOMER_API_BASE_URL}/api/v1/local-bookings/pending`, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${localStorage.getItem('customer_access_token') || ''}`
          },
          body: JSON.stringify({
            order_key: orderKey,
            customer_email: customer?.email || state.userInfo?.email || 'guest@example.com',
            customer_first_name: customer?.first_name || state.userInfo?.firstName || 'Guest',
            customer_last_name: customer?.last_name || state.userInfo?.lastName || 'Customer',
            event_name: state.eventData.event_name,
            event_id: state.eventData.event_name,
            event_date: state.eventData.date_start,
            venue_name: state.eventData.venue_name,
            sport_type: 'Football',
            tournament_name: state.eventData.tournament_name,
            total_amount: orderTotal,
            currency: getCurrency(),
            ticket_count: state.cartItems.reduce((sum, item) => sum + item.quantity, 0),
            ticket_info: state.cartItems.map((item) => ({
              ticket_id: item.ticket.ticket_id,
              quantity: item.quantity,
              net_rate: item.ticket.net_rate,
              currency_code: item.ticket.currency_code || getCurrency()
            })),
            category_name: state.cartItems[0]?.ticket.ticket_title || 'General',
            reservation_id: state.reservation.reservation_id,
            reservation_valid_until: (state.reservation as any).valid_until ?? null,
            reservation_response: {
              reservation_id: state.reservation.reservation_id,
              valid_until: (state.reservation as any).valid_until ?? null,
              status: 'active'
            }
          })
        });
        const result = await response.json();
        if (response.ok && result.success) {
          setPendingBookingId(Number(result.data.booking_id));
        } else {
          setError(result.error || 'Could not establish a secure pending order');
        }
      } catch {
        setError('Could not establish a secure pending order');
      }
    };
    createPendingOrder();
  }, [state, customer, orderTotal]);

  // Try to recover from session storage if state is missing
  useEffect(() => {
    if (!state) {
      const savedCheckoutState = sessionStorage.getItem('checkoutState');
      if (savedCheckoutState) {
        try {
          JSON.parse(savedCheckoutState);
          // You could potentially restore the state here, but for now just log it
        } catch (error) {
          console.error('Failed to parse saved checkout state:', error);
        }
      }
    }
  }, [state]);

  const handleBackToGuests = () => {
    navigate('/checkout/guest-details', { state });
  };

  const handlePaymentSuccess = async (paymentDetails: StripePaymentDetails) => {
    if (!pendingBookingId) {
      setError('Your pending order could not be established. Please contact support.');
      return;
    }
    sessionStorage.removeItem('checkoutOrderKey');
    navigate('/payment/success', {
      state: {
        paymentIntentId: paymentDetails.payment_intent_id,
        bookingId: pendingBookingId,
        totalAmount: orderTotal,
        currency: getCurrency(),
        paymentStatus: paymentDetails.status,
        eventData: state.eventData,
        customerEmail: customer?.email || state.userInfo?.email
      }
    });
  };

  const handlePaymentError = (error: string) => {
    console.error('Payment error:', error);
  };

  const handlePaymentCancel = () => {
  };

  // Format date for display
  const formatDate = (dateString: string): string => {
    return new Date(dateString).toLocaleDateString('en-US', {
      weekday: 'long',
      year: 'numeric',
      month: 'long',
      day: 'numeric'
    });
  };

  // Format price for display
  const formatPrice = (amount: number): string => {
    const currency = getCurrency();
    try {
      return new Intl.NumberFormat('en-US', {
        style: 'currency',
        currency: currency
      }).format(amount);
    } catch {
      return `${currency} ${amount.toFixed(2)}`;
    }
  };

  // Render order summary (consistent with other checkout pages)
  const renderOrderSummary = () => (
    <div className={styles.orderSummary}>
      <h3>Order overview</h3>
      <div className={styles.eventInfo}>
        <h4>{state.eventData.event_name}</h4>
        <div className={styles.eventDetails}>
          <p>📅 {formatDate(state.eventData.date_start)}</p>
          <p>📍 {state.eventData.venue_name}, {state.eventData.city}</p>
        </div>
      </div>

      <div className={styles.ticketSummary}>
        {state.cartItems.map((item, index) => {
          // Use pre-calculated final price in USD
          const price = item.finalPriceUSD !== undefined ? item.finalPriceUSD : item.ticket.face_value;
          
          return (
            <div key={index} className={styles.ticketItem}>
              <div className={styles.ticketDetails}>
                <span className={styles.ticketName}>{item.ticket.ticket_title}</span>
                <span className={styles.ticketQuantity}>Qty: {item.quantity}</span>
              </div>
              <span className={styles.ticketPrice}>
                {formatPrice(price * item.quantity)}
              </span>
              {item.includedHospitalities && item.includedHospitalities.length > 0 && (
                <div className={styles.hospitalityItems}>
                  {item.includedHospitalities.map((h, hIndex) => (
                    <div key={hIndex} className={styles.hospitalityItem}>
                      <span className={styles.hospitalityName}>
                        <ChefHat size={12} /> {h.name}
                      </span>
                      {h.description && (
                        <div
                          className={styles.hospitalityDescription}
                          dangerouslySetInnerHTML={{ __html: DOMPurify.sanitize(h.description) }}
                        />
                      )}
                      <span className={styles.hospitalityPrice}>
                        Included
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </div>
          );
        })}
      </div>

      <div className={styles.orderTotals}>
        <div className={styles.totalRow}>
          <span>Order total</span>
          <span>{formatPrice(orderTotal)}</span>
        </div>
      </div>

      {/* Guest Information */}
      {state.guests && state.guests.length > 0 && (
        <div className={styles.guestInfo}>
          <h4>Guests ({state.guests.length})</h4>
          {state.guests.map((guest, index) => (
            <div key={index} className={styles.guestSummary}>
              <span>{guest.first_name} {guest.last_name}</span>
            </div>
          ))}
        </div>
      )}
    </div>
  );

  if (!state || !state.reservation) {
    
    return (
      <div className={styles.checkoutPage}>
        <main className={styles.main}>
          <div className={styles.container}>
            <div className={styles.leftColumn}>
              <div className={styles.errorMessage}>
                <h2>Invalid Access</h2>
                <p>Please start the booking process from the beginning.</p>
                <button 
                  className={styles.primaryButton}
                  onClick={() => navigate('/checkout')}
                >
                  Start Booking
                </button>
              </div>
            </div>
          </div>
        </main>
      </div>
    );
  }

  return (
    <div className={styles.checkoutPage}>
      <main className={styles.main}>
        <div className={styles.container}>
          {/* Left column - Payment content */}
          <div className={styles.leftColumn}>
            <div className={styles.stepIndicator}>
              <div className={`${styles.stepItem} ${styles.completed}`}>
                <div className={styles.stepIcon}>
                  <User size={16} />
                </div>
                <span className={styles.stepLabel}>Sign In</span>
              </div>
              <div className={`${styles.stepItem} ${styles.completed}`}>
                <div className={styles.stepIcon}>
                  <Mail size={16} />
                </div>
                <span className={styles.stepLabel}>Guest Info</span>
              </div>
              <div className={`${styles.stepItem} ${styles.active}`}>
                <div className={styles.stepIcon}>
                  <Lock size={16} />
                </div>
                <span className={styles.stepLabel}>Payment</span>
              </div>
            </div>

            <div className={styles.stepContent}>
              <h2>Payment Details</h2>
              <p>Choose your payment method to complete your booking.</p>
              
              <div className={styles.paymentSection}>
                {/* Never unmount a form that is already set up: a payment may be in progress */}
                {(!holdExpired || pendingBookingId) && (
                <StripeCheckout
                  bookingData={{
                    bookingId: pendingBookingId,
                    totalAmount: orderTotal,
                    customerEmail: customer?.email || state.userInfo?.email || (state.guests?.[0]?.contact_email),
                    customerName: state.guests?.[0] ? `${state.guests[0].first_name} ${state.guests[0].last_name}`.trim() : (customer ? `${customer.first_name || ''} ${customer.last_name || ''}`.trim() : ''),
                    customerPhone: state.guests?.[0]?.contact_phone,
                    eventName: state.eventData.event_name,
                    eventDate: formatDate(state.eventData.date_start),
                    currency: getCurrency(),
                    holdDeadline
                  }}
                  onSuccess={handlePaymentSuccess}
                  onError={handlePaymentError}
                  onCancel={handlePaymentCancel}
                />
                )}

                {(bookingError || error) && (
                  <div className={styles.errorMessage}>
                    {error || bookingError}
                    {holdExpired && returnEventId && (
                      <button
                        type="button"
                        className={styles.secondaryButton}
                        onClick={() => navigate(`/events/${returnEventId}/tickets`, { state: { restoreCart: true } })}
                      >
                        Update Cart
                      </button>
                    )}
                  </div>
                )}
              </div>

              <div className={styles.stepActions}>
                <button 
                  className={styles.secondaryButton}
                  onClick={handleBackToGuests}
                >
                  Back to Guest Info
                </button>
              </div>
            </div>
          </div>

          {/* Right column - Order summary */}
          <div className={styles.rightColumn}>
            {renderOrderSummary()}
          </div>
        </div>
      </main>
    </div>
  );
};

export default CheckoutPaymentPage;