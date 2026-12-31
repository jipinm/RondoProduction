-- Booking lifecycle notification templates.
-- Safe default wording; placeholder values must be escaped by EmailService.

INSERT IGNORE INTO email_templates (event_key, event_label, subject, body_html, body_text) VALUES
('booking_reservation_created', 'Booking Reservation Created', 'Tickets temporarily held — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>We have created a temporary ticket reservation for {{event_name}}. This is not yet a confirmed booking. Complete payment and keep this reference: <strong>{{booking_reference}}</strong>.</p><p>Reservation held until {{reservation_deadline}}.</p>',
 'Hi {{customer_name}}, Tickets are temporarily held for {{event_name}}. This is not a confirmed booking. Reservation held until {{reservation_deadline}}. Reference: {{booking_reference}}'),
('booking_payment_authorized', 'Payment Authorized', 'Payment authorization received — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>Your card authorization for {{amount_currency}} is in place. It is not yet a completed charge. Supplier confirmation is still in progress.</p>',
 'Hi {{customer_name}}, Your card authorization for {{amount_currency}} is in place. Supplier confirmation is still in progress. Reference: {{booking_reference}}'),
('booking_payment_received', 'Payment Received', 'Payment received — supplier confirmation pending — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>We received/verified payment of {{amount_currency}}. Supplier confirmation is still in progress.</p>',
 'Hi {{customer_name}}, Payment of {{amount_currency}} was received. Supplier confirmation is still in progress. Reference: {{booking_reference}}'),
('booking_retry_update', 'Booking Retry Update', 'We are still confirming your booking — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>Your booking is still being confirmed. Attempt {{attempt_number}} of {{attempt_max}}. Next update or deadline: {{next_update_deadline}}.</p>',
 'Hi {{customer_name}}, Your booking is still being confirmed. Attempt {{attempt_number}} of {{attempt_max}}. Reference: {{booking_reference}}'),
('booking_failed_final', 'Final Booking Failure', 'We could not confirm your tickets — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>We could not confirm tickets for {{event_name}}. {{recovery_action}}. Reference: {{booking_reference}}.</p>',
 'Hi {{customer_name}}, We could not confirm tickets for {{event_name}}. {{recovery_action}}. Reference: {{booking_reference}}'),
('booking_refund_initiated', 'Refund Initiated', 'Refund initiated — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>Your refund of {{refund_amount_currency}} has been accepted by the payment provider. Bank/provider posting times may vary.</p>',
 'Hi {{customer_name}}, Refund of {{refund_amount_currency}} initiated. Bank/provider posting times may vary. Reference: {{booking_reference}}'),
('booking_refund_completed', 'Refund Completed', 'Refund completed — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>The refund of {{refund_amount_currency}} is recorded as completed.</p>',
 'Hi {{customer_name}}, Refund of {{refund_amount_currency}} completed. Reference: {{booking_reference}}'),
('booking_refund_failed', 'Refund Failed', 'Refund requires attention — {{booking_reference}}',
 '<p>Hi {{customer_name}},</p><p>Your refund could not be completed automatically. Our support team is reviewing the payment.</p>',
 'Hi {{customer_name}}, Refund action requires attention. Reference: {{booking_reference}}'),
('admin_booking_attention', 'Admin Booking Attention', 'Booking requires attention — {{booking_reference}}',
 '<p>Booking {{booking_reference}} requires operations review. Supplier state: {{supplier_state}}. Payment state: {{payment_state}}. Attempts: {{attempt_number}}.</p>',
 'Booking {{booking_reference}} requires operations review. Supplier state: {{supplier_state}}. Payment state: {{payment_state}}.');

UPDATE email_templates
SET subject = 'Booking Confirmed — {{booking_reference}}',
    body_html = '<p>Hi {{customer_name}},</p><p>Your booking <strong>{{booking_reference}}</strong> for {{event_name}} is confirmed by the supplier. Payment status: {{payment_state}}. Ticket delivery status may remain pending until e-tickets are issued.</p>',
    body_text = 'Hi {{customer_name}}, Your booking {{booking_reference}} for {{event_name}} is confirmed by the supplier. Payment status: {{payment_state}}. Ticket delivery may remain pending.',
    updated_at = CURRENT_TIMESTAMP
WHERE event_key = 'booking_confirmation';
