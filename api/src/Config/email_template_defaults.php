<?php

declare(strict_types=1);

// Default email templates used by "Reset to default" in the admin panel.
// Keep in step with the wording in api/migrations/*_email_template*.sql.
return [
    'account_created' => [
        'subject' => 'Welcome to Rondo Sport, {{customer_name}}!',
        'body_html' => '<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Welcome to Rondo Sport</title>
</head>
<body style="margin:0;padding:0;font-family:-apple-system,BlinkMacSystemFont,\'Segoe UI\',Roboto,\'Helvetica Neue\',Arial,sans-serif;background-color:#F7F7F7;color:#1C191D;">
  <div style="max-width:600px;margin:40px auto;background:#fff;border-radius:12px;box-shadow:0 10px 30px rgba(0,0,0,.1);overflow:hidden;">

    <div style="background:#245388;padding:1rem 1.5rem;text-align:center;">
      <img src="https://rondosportstickets.com/logo.png" alt="Rondo Sports Travel" style="height:48px;max-width:180px;display:inline-block;" />
    </div>

    <div style="background:linear-gradient(135deg,#245388 0%,#83ACDC 100%);padding:2rem;text-align:center;">
      <div style="width:70px;height:70px;margin:0 auto 1rem;background:rgba(255,255,255,.2);border-radius:50%;display:inline-flex;align-items:center;justify-content:center;font-size:2.25rem;color:#fff;">&#10003;</div>
      <h1 style="margin:0;color:#fff;font-size:1.75rem;font-weight:700;">Welcome to Rondo Sport!</h1>
      <p style="margin:.5rem 0 0;color:rgba(255,255,255,.9);">Your account has been created successfully</p>
    </div>

    <div style="padding:2.5rem;">
      <p style="font-size:1.05rem;">Hi {{customer_name}},</p>
      <p>Thank you for joining Rondo Sport! Your account is now active and ready to use. Start exploring upcoming sports events and book your tickets today.</p>

      <div style="background:#F7F7F7;border-radius:10px;padding:1.25rem 1.5rem;margin:1.5rem 0;border:1px solid #C7D9ED;">
        <p style="margin:0 0 .4rem;font-weight:600;color:#245388;font-size:1rem;">Your Account Details</p>
        <p style="margin:0;color:#555;font-size:.95rem;">Email: <strong>{{customer_email}}</strong></p>
      </div>

      <div style="text-align:center;margin:2rem 0;">
        <a href="{{login_url}}" style="display:inline-block;padding:14px 28px;background:#C0504C;color:#fff;text-decoration:none;border-radius:10px;font-size:1rem;font-weight:600;">Login to Your Account</a>
      </div>

      <p style="color:#808080;font-size:.9rem;">If you did not create this account, please contact our support team immediately at <a href="mailto:support@rondosport.com" style="color:#245388;">support@rondosport.com</a>.</p>
    </div>

    <div style="background:#245388;padding:1.5rem;text-align:center;">
      <img src="https://rondosportstickets.com/logo.png" alt="Rondo Sports Travel" style="height:36px;max-width:150px;display:inline-block;margin-bottom:.5rem;" /><br>
      <p style="margin:.4rem 0 0;color:rgba(255,255,255,.8);font-size:.85rem;">Rondo Sports Travel</p>
    </div>

  </div>
</body>
</html>',
        'body_text' => 'Welcome to Rondo Sport!

Hi {{customer_name}},

Thank you for joining Rondo Sport! Your account is now active and ready to use.

Account Details
---------------
Email: {{customer_email}}

Login to your account:
{{login_url}}

If you did not create this account, please contact our support team immediately at support@rondosport.com.

— Rondo Sports Travel',
    ],
    'admin_booking_attention' => [
        'subject' => '{{title}} - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">{{title}}</h2><p>A paid booking could not be completed automatically.</p><p>{{outcome}}</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Order total</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{currency}} {{total_amount}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Reason</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{reason}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Supplier status</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{supplier_state}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Payment status</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{payment_state}}</td></tr></table><p>{{customer_notice}} Open Bookings in the admin panel to review the order.</p></div>',
        'body_text' => 'A paid booking could not be completed automatically.

{{outcome}}

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Order total: {{currency}} {{total_amount}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}
Reason: {{reason}}
Supplier status: {{supplier_state}}
Payment status: {{payment_state}}

{{customer_notice}} Open Bookings in the admin panel to review the order.',
    ],
    'admin_cancel_supplier_order' => [
        'subject' => 'Cancel the supplier order - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">The supplier order is still open</h2><p>{{reason}} This does not cancel our order with the supplier, so we may still be charged for the tickets.</p><p>Please contact the supplier to cancel it.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Order total</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{currency}} {{total_amount}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Supplier booking ID</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{supplier_booking_id}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Supplier status</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{supplier_state}}</td></tr></table></div>',
        'body_text' => '{{reason}} This does not cancel our order with the supplier, so we may still be charged for the tickets.

Please contact the supplier to cancel it.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Order total: {{currency}} {{total_amount}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}
Supplier booking ID: {{supplier_booking_id}}
Supplier status: {{supplier_state}}',
    ],
    'admin_cancellation_requested' => [
        'subject' => 'Cancellation requested - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">A customer asked to cancel</h2><p>Please approve or decline this request under Cancellation Requests in the admin panel.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Order total</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{currency}} {{total_amount}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Reason</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{cancellation_reason}}</td></tr></table></div>',
        'body_text' => 'Please approve or decline this request under Cancellation Requests in the admin panel.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Order total: {{currency}} {{total_amount}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}
Reason: {{cancellation_reason}}',
    ],
    'admin_email_failed' => [
        'subject' => 'Email not delivered - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">An email could not be delivered</h2><p>We could not send the "{{email_name}}" email to {{email_recipient}}, and we have stopped trying.</p><p>Please contact the customer another way.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr></table></div>',
        'body_text' => 'We could not send the "{{email_name}}" email to {{email_recipient}}, and we have stopped trying.

Please contact the customer another way.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}',
    ],
    'admin_refund_failed' => [
        'subject' => 'Refund failed - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">A refund was returned</h2><p>The refund of {{refund_amount_currency}} did not reach the customer.</p><p>Refund it again on the Bookings page, or contact the customer to arrange another way.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Order total</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{currency}} {{total_amount}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr></table></div>',
        'body_text' => 'The refund of {{refund_amount_currency}} did not reach the customer.

Refund it again on the Bookings page, or contact the customer to arrange another way.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Order total: {{currency}} {{total_amount}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}',
    ],
    'admin_supplier_cancelled' => [
        'subject' => 'Supplier cancelled a paid order - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Supplier cancelled a paid order</h2><p>The supplier cancelled an order that the customer has paid for.</p><p>{{outcome}}</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Order total</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{currency}} {{total_amount}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Reason</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{reason}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Supplier status</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{supplier_state}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Payment status</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{payment_state}}</td></tr></table><p>{{customer_notice}} Open Bookings in the admin panel to review the order.</p></div>',
        'body_text' => 'The supplier cancelled an order that the customer has paid for.

{{outcome}}

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Order total: {{currency}} {{total_amount}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}
Reason: {{reason}}
Supplier status: {{supplier_state}}
Payment status: {{payment_state}}

{{customer_notice}} Open Bookings in the admin panel to review the order.',
    ],
    'admin_tickets_late' => [
        'subject' => 'Tickets still missing, event in {{time_left}} - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Tickets still missing</h2><p>The event is in {{time_left}} and the supplier has not delivered the tickets for this paid booking.</p><p>Please contact the supplier. The customer has not been told about the delay.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer email</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_email}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Customer phone</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{customer_phone}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Supplier booking ID</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{supplier_booking_id}}</td></tr></table></div>',
        'body_text' => 'The event is in {{time_left}} and the supplier has not delivered the tickets for this paid booking.

Please contact the supplier. The customer has not been told about the delay.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Customer: {{customer_name}}
Customer email: {{customer_email}}
Customer phone: {{customer_phone}}
Supplier booking ID: {{supplier_booking_id}}',
    ],
    'admin_worker_stopped' => [
        'subject' => '{{worker_label}} has stopped',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">{{worker_label}} has stopped</h2><p>{{worker_effect}}</p><p>Please ask whoever manages the server to check its scheduled tasks (cron).</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Worker</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{worker_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Time since last successful run</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{stopped_for}}</td></tr></table></div>',
        'body_text' => '{{worker_effect}}

Please ask whoever manages the server to check its scheduled tasks (cron).

Worker: {{worker_name}}
Time since last successful run: {{stopped_for}}',
    ],
    'booking_cancellation_approved' => [
        'subject' => 'Your cancellation is approved - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Your cancellation is approved</h2><p>Hi {{customer_name}},</p><p>We have approved your cancellation request. Your tickets can no longer be used.</p><p>{{refund_note}}</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

We have approved your cancellation request. Your tickets can no longer be used.

{{refund_note}}

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

View your booking: {{bookings_url}}',
    ],
    'booking_cancellation_declined' => [
        'subject' => 'Your cancellation request was declined - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">We could not cancel your booking</h2><p>Hi {{customer_name}},</p><p>We have reviewed your request and cannot cancel this booking. Your booking is still active.</p><p>Reason: {{decline_reason}}</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

We have reviewed your request and cannot cancel this booking. Your booking is still active.

Reason: {{decline_reason}}

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

View your booking: {{bookings_url}}',
    ],
    'booking_cancellation_requested' => [
        'subject' => 'We received your cancellation request - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">We received your cancellation request</h2><p>Hi {{customer_name}},</p><p>You asked us to cancel this booking. Your booking stays active until we have reviewed your request, and we will email you our decision.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Your reason</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{cancellation_reason}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

You asked us to cancel this booking. Your booking stays active until we have reviewed your request, and we will email you our decision.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Your reason: {{cancellation_reason}}

View your booking: {{bookings_url}}',
    ],
    'booking_cancelled' => [
        'subject' => 'Your booking is cancelled - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Your booking is cancelled</h2><p>Hi {{customer_name}},</p><p>Your booking has been cancelled and its tickets can no longer be used.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

Your booking has been cancelled and its tickets can no longer be used.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

View your booking: {{bookings_url}}',
    ],
    'booking_confirmation' => [
        'subject' => 'Booking confirmed - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Your booking is confirmed</h2><p>Hi {{customer_name}},</p><p>Good news: your payment has been received and your booking is confirmed.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Amount paid</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{currency}} {{total_amount}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p><p>Your tickets are not attached to this email. We will email you again as soon as they are ready.</p></div>',
        'body_text' => 'Hi {{customer_name}},

Your payment has been received and your booking is confirmed.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}
Amount paid: {{currency}} {{total_amount}}

We will email you again as soon as your tickets are ready.

View your booking: {{bookings_url}}',
    ],
    'booking_failed_final' => [
        'subject' => 'We could not secure your tickets - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">We could not secure your tickets</h2><p>Hi {{customer_name}},</p><p>We are sorry, but we could not secure your tickets for {{event_name}}.</p><p>{{payment_note}} {{recovery_action}}.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p>Please keep your booking reference. You do not need to pay again.</p><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

We are sorry, but we could not secure your tickets for {{event_name}}.

{{payment_note}} {{recovery_action}}.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

Please keep your booking reference. You do not need to pay again.

View your booking: {{bookings_url}}',
    ],
    'booking_needs_review' => [
        'subject' => 'We are still checking your booking - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">We are still checking your booking</h2><p>Hi {{customer_name}},</p><p>Your booking for {{event_name}} is not confirmed yet. We ran into a problem and our team is checking it.</p><p>{{payment_note}}</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p>Please do not book or pay again for now. We will contact you as soon as we have an answer.</p><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

Your booking for {{event_name}} is not confirmed yet. We ran into a problem and our team is checking it.

{{payment_note}}

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

Please do not book or pay again for now. We will contact you as soon as we have an answer.

View your booking: {{bookings_url}}',
    ],
    'booking_payment_authorized' => [
        'subject' => 'Payment authorization received - {{booking_reference}}',
        'body_html' => '<p>Hi {{customer_name}},</p><p>Your card authorization for {{amount_currency}} is in place. It is not yet a completed charge. Supplier confirmation is still in progress.</p>',
        'body_text' => 'Hi {{customer_name}}, Your card authorization for {{amount_currency}} is in place. Supplier confirmation is still in progress. Reference: {{booking_reference}}',
    ],
    'booking_payment_received' => [
        'subject' => 'Payment received - supplier confirmation pending - {{booking_reference}}',
        'body_html' => '<p>Hi {{customer_name}},</p><p>We received/verified payment of {{amount_currency}}. Supplier confirmation is still in progress.</p>',
        'body_text' => 'Hi {{customer_name}}, Payment of {{amount_currency}} was received. Supplier confirmation is still in progress. Reference: {{booking_reference}}',
    ],
    'booking_refund_completed' => [
        'subject' => 'Refund completed - {{booking_reference}}',
        'body_html' => '<p>Hi {{customer_name}},</p><p>The refund of {{refund_amount_currency}} is recorded as completed.</p>',
        'body_text' => 'Hi {{customer_name}}, Refund of {{refund_amount_currency}} completed. Reference: {{booking_reference}}',
    ],
    'booking_refund_failed' => [
        'subject' => 'Problem with your refund - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">We could not complete your refund</h2><p>Hi {{customer_name}},</p><p>Your bank returned our refund of {{refund_amount_currency}}. Our team has been alerted and will contact you to arrange it another way.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p>You do not need to do anything for now.</p><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

Your bank returned our refund of {{refund_amount_currency}}. Our team has been alerted and will contact you to arrange it another way.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

You do not need to do anything for now.

View your booking: {{bookings_url}}',
    ],
    'booking_refund_initiated' => [
        'subject' => 'Your refund of {{refund_amount_currency}} - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Your refund is on its way</h2><p>Hi {{customer_name}},</p><p>We have refunded {{refund_amount_currency}} to the card you paid with. {{refund_note}}</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p>Banks usually take 5 to 10 working days to show a refund.</p><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p></div>',
        'body_text' => 'Hi {{customer_name}},

We have refunded {{refund_amount_currency}} to the card you paid with. {{refund_note}}

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

Banks usually take 5 to 10 working days to show a refund.

View your booking: {{bookings_url}}',
    ],
    'booking_reservation_created' => [
        'subject' => 'Tickets temporarily held - {{booking_reference}}',
        'body_html' => '<p>Hi {{customer_name}},</p><p>We have created a temporary ticket reservation for {{event_name}}. This is not yet a confirmed booking. Complete payment and keep this reference: <strong>{{booking_reference}}</strong>.</p><p>Reservation held until {{reservation_deadline}}.</p>',
        'body_text' => 'Hi {{customer_name}}, Tickets are temporarily held for {{event_name}}. This is not a confirmed booking. Reservation held until {{reservation_deadline}}. Reference: {{booking_reference}}',
    ],
    'booking_retry_update' => [
        'subject' => 'We are still confirming your booking - {{booking_reference}}',
        'body_html' => '<p>Hi {{customer_name}},</p><p>Your booking is still being confirmed. Attempt {{attempt_number}} of {{attempt_max}}. Next update or deadline: {{next_update_deadline}}.</p>',
        'body_text' => 'Hi {{customer_name}}, Your booking is still being confirmed. Attempt {{attempt_number}} of {{attempt_max}}. Reference: {{booking_reference}}',
    ],
    'booking_tickets_external' => [
        'subject' => 'Ticket delivery update - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Your tickets come from the organiser</h2><p>Hi {{customer_name}},</p><p>Tickets for {{event_name}} are delivered to you directly by the event organiser or its ticketing partner, so they cannot be downloaded from our website.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">View my booking</a></p><p>Please check your inbox and spam folder. If nothing arrives, contact us with your booking reference.</p></div>',
        'body_text' => 'Hi {{customer_name}},

Tickets for {{event_name}} are delivered to you directly by the event organiser or its ticketing partner, so they cannot be downloaded from our website.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

Please check your inbox and spam folder. If nothing arrives, contact us with your booking reference.

View your booking: {{bookings_url}}',
    ],
    'booking_tickets_ready' => [
        'subject' => 'Your tickets are ready - {{booking_reference}}',
        'body_html' => '<div style="font-family:Arial,sans-serif;color:#1C191D;max-width:600px;margin:0 auto;"><h2 style="color:#245388;">Your tickets are ready</h2><p>Hi {{customer_name}},</p><p>Your tickets for {{event_name}} are ready. Sign in and choose Download Tickets in My Bookings.</p><table style="width:100%;border-collapse:collapse;margin:16px 0;"><tr><td style="padding:6px 0;color:#808080;">Booking reference</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{booking_reference}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Event</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Date</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{event_date}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Venue</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{venue_name}}</td></tr><tr><td style="padding:6px 0;color:#808080;">Tickets</td><td style="padding:6px 0;text-align:right;font-weight:bold;">{{ticket_count}}</td></tr></table><p><a href="{{bookings_url}}" style="display:inline-block;background:#245388;color:#ffffff;padding:12px 24px;border-radius:6px;text-decoration:none;">Download my tickets</a></p><p>Please download your tickets before you travel. Do not share them: anyone holding a copy may be able to use it.</p></div>',
        'body_text' => 'Hi {{customer_name}},

Your tickets for {{event_name}} are ready. Sign in and choose Download Tickets in My Bookings.

Booking reference: {{booking_reference}}
Event: {{event_name}}
Date: {{event_date}}
Venue: {{venue_name}}
Tickets: {{ticket_count}}

Download your tickets: {{bookings_url}}

Do not share your tickets: anyone holding a copy may be able to use them.',
    ],
];
