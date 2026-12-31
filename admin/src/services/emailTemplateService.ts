/**
 * Email Template Management Service
 * Handles API calls for the Email Management admin module.
 */
import { apiClient } from './api-client';

export interface EmailTemplate {
  id: number;
  event_key: string;
  event_label: string;
  subject: string;
  body_html: string;
  body_text: string;
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface EmailTemplateSummary {
  id: number;
  event_key: string;
  event_label: string;
  subject: string;
  is_active: boolean;
  updated_at: string;
}

export interface EmailTemplatesResponse {
  success: boolean;
  data?: EmailTemplate | EmailTemplateSummary[];
  count?: number;
  message?: string;
  error?: string;
}

export interface UpdateEmailTemplateData {
  subject?: string;
  body_html?: string;
  body_text?: string;
  is_active?: boolean;
}

const TICKET_PLACEHOLDERS = [
  { key: '{{customer_name}}',     description: 'Full name of the customer' },
  { key: '{{booking_reference}}', description: 'Booking reference code' },
  { key: '{{event_name}}',        description: 'Name of the event' },
  { key: '{{event_date}}',        description: 'Formatted event date' },
  { key: '{{venue_name}}',        description: 'Name of the venue' },
  { key: '{{ticket_count}}',      description: 'Number of tickets' },
  { key: '{{bookings_url}}',      description: 'Link to My Bookings' },
];

const FAILURE_PLACEHOLDERS = [
  ...TICKET_PLACEHOLDERS,
  { key: '{{currency}}',        description: 'Currency code (e.g. EUR)' },
  { key: '{{total_amount}}',    description: 'Formatted total amount' },
  { key: '{{payment_note}}',    description: 'Sentence saying whether the customer was charged' },
  { key: '{{recovery_action}}', description: 'What happens next (without a full stop)' },
];

const ADMIN_ALERT_PLACEHOLDERS = [
  ...FAILURE_PLACEHOLDERS,
  { key: '{{title}}',          description: 'Short summary of the problem' },
  { key: '{{reason}}',         description: 'Why the booking stopped' },
  { key: '{{outcome}}',        description: 'What staff need to do' },
  { key: '{{supplier_state}}', description: 'Supplier booking status' },
  { key: '{{payment_state}}',  description: 'Payment status' },
  { key: '{{customer_email}}', description: 'Customer email address' },
  { key: '{{customer_phone}}', description: 'Customer phone number' },
  { key: '{{customer_notice}}', description: 'Sentence saying whether the customer was emailed' },
];

const STAFF_PLACEHOLDERS = [
  ...TICKET_PLACEHOLDERS,
  { key: '{{currency}}',       description: 'Currency code (e.g. EUR)' },
  { key: '{{total_amount}}',   description: 'Formatted total amount' },
  { key: '{{customer_email}}', description: 'Customer email address' },
  { key: '{{customer_phone}}', description: 'Customer phone number' },
];
const REFUND_AMOUNT = { key: '{{refund_amount_currency}}', description: 'Refund amount with currency' };
const REFUND_NOTE = { key: '{{refund_note}}', description: 'Sentence about the refund and booking status' };
const CANCELLATION_REASON = { key: '{{cancellation_reason}}', description: 'Reason the customer gave' };

/**
 * Available placeholders per event type, shown in the admin UI as a reference.
 */
export const EVENT_PLACEHOLDERS: Record<string, Array<{ key: string; description: string }>> = {
  email_verification: [
    { key: '{{customer_name}}', description: 'Full name of the customer' },
    { key: '{{verify_url}}',    description: 'Email verification link' },
  ],
  password_reset: [
    { key: '{{customer_name}}', description: 'Full name of the customer' },
    { key: '{{reset_url}}',     description: 'Password reset link' },
  ],
  email_change_verification: [
    { key: '{{customer_name}}', description: 'Full name of the customer' },
    { key: '{{new_email}}',     description: 'The new email address' },
    { key: '{{verify_url}}',    description: 'Email change confirmation link' },
  ],
  booking_confirmation: [
    { key: '{{customer_name}}',     description: 'Full name of the customer' },
    { key: '{{booking_id}}',        description: 'Internal booking ID' },
    { key: '{{booking_reference}}', description: 'Booking reference code' },
    { key: '{{event_name}}',        description: 'Name of the event' },
    { key: '{{event_date}}',        description: 'Formatted event date' },
    { key: '{{venue_name}}',        description: 'Name of the venue' },
    { key: '{{ticket_count}}',      description: 'Number of tickets' },
    { key: '{{total_amount}}',      description: 'Formatted total amount' },
    { key: '{{currency}}',          description: 'Currency code (e.g. EUR)' },
    { key: '{{bookings_url}}',      description: 'Link to My Bookings' },
  ],
  booking_tickets_ready: TICKET_PLACEHOLDERS,
  booking_tickets_external: TICKET_PLACEHOLDERS,
  booking_failed_final: FAILURE_PLACEHOLDERS,
  booking_needs_review: FAILURE_PLACEHOLDERS,
  admin_booking_attention: ADMIN_ALERT_PLACEHOLDERS,
  admin_supplier_cancelled: ADMIN_ALERT_PLACEHOLDERS,
  booking_refund_initiated: [...TICKET_PLACEHOLDERS, REFUND_AMOUNT, REFUND_NOTE],
  booking_refund_failed: [...TICKET_PLACEHOLDERS, REFUND_AMOUNT],
  booking_cancellation_requested: [...TICKET_PLACEHOLDERS, CANCELLATION_REASON],
  booking_cancellation_approved: [...TICKET_PLACEHOLDERS, REFUND_NOTE],
  booking_cancellation_declined: [...TICKET_PLACEHOLDERS, { key: '{{decline_reason}}', description: 'Reason staff gave for declining' }],
  booking_cancelled: TICKET_PLACEHOLDERS,
  admin_cancellation_requested: [...STAFF_PLACEHOLDERS, CANCELLATION_REASON],
  admin_tickets_late: [
    ...STAFF_PLACEHOLDERS,
    { key: '{{time_left}}',           description: 'Time until the event' },
    { key: '{{supplier_booking_id}}', description: 'Booking ID at the supplier' },
  ],
  admin_email_failed: [
    ...STAFF_PLACEHOLDERS,
    { key: '{{email_name}}',      description: 'Which email could not be sent' },
    { key: '{{email_recipient}}', description: 'Who it was for' },
  ],
  admin_worker_stopped: [
    { key: '{{worker_label}}',  description: 'Which worker stopped' },
    { key: '{{worker_effect}}', description: 'What is not happening because of it' },
    { key: '{{stopped_for}}',   description: 'Time since its last successful run' },
    { key: '{{worker_name}}',   description: 'Technical name of the worker' },
  ],
  admin_refund_failed: [...STAFF_PLACEHOLDERS, REFUND_AMOUNT],
  admin_cancel_supplier_order: [
    ...STAFF_PLACEHOLDERS,
    { key: '{{reason}}',              description: 'Why the supplier order should be cancelled' },
    { key: '{{supplier_state}}',      description: 'Supplier booking status' },
    { key: '{{supplier_booking_id}}', description: 'Booking ID at the supplier' },
  ],
};

class EmailTemplateService {
  /** Fetch summary list of all email templates (no body content). */
  async getAll(): Promise<EmailTemplatesResponse> {
    return apiClient.get<EmailTemplatesResponse>('/admin/email-templates');
  }

  /** Fetch full template including body_html and body_text. */
  async getById(id: number): Promise<EmailTemplatesResponse> {
    return apiClient.get<EmailTemplatesResponse>(`/admin/email-templates/${id}`);
  }

  /** Update subject, body_html, body_text and/or is_active for a template. */
  async update(id: number, data: UpdateEmailTemplateData): Promise<EmailTemplatesResponse> {
    return apiClient.put<EmailTemplatesResponse>(`/admin/email-templates/${id}`, data);
  }

  /** Reset a template to its built-in default content. */
  async resetToDefault(id: number): Promise<EmailTemplatesResponse> {
    return apiClient.post<EmailTemplatesResponse>(`/admin/email-templates/${id}/reset`, {});
  }
}

export const emailTemplateService = new EmailTemplateService();
