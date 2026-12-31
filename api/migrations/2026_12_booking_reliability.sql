-- XS2 booking reliability schema migration
-- Run once on local/production MySQL after application backup.

SET @sql = 'SELECT 1';
PREPARE stmt FROM @sql;
DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='order_key'
), 'ALTER TABLE bookings ADD COLUMN order_key varchar(64) NULL COMMENT ''Stable checkout idempotency key''', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='amount_minor_units'
), 'ALTER TABLE bookings ADD COLUMN amount_minor_units bigint NULL COMMENT ''Immutable server-calculated amount in minor units''', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='reservation_status'
), 'ALTER TABLE bookings ADD COLUMN reservation_status varchar(32) NOT NULL DEFAULT ''not_created''', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='reservation_valid_until'
), 'ALTER TABLE bookings ADD COLUMN reservation_valid_until datetime NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='reservation_response'
), 'ALTER TABLE bookings ADD COLUMN reservation_response json NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='customer_payment_status'
), 'ALTER TABLE bookings ADD COLUMN customer_payment_status varchar(32) NOT NULL DEFAULT ''not_started''', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='supplier_booking_status'
), 'ALTER TABLE bookings ADD COLUMN supplier_booking_status varchar(32) NOT NULL DEFAULT ''not_started''', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='ticket_fulfillment_status'
), 'ALTER TABLE bookings ADD COLUMN ticket_fulfillment_status varchar(32) NOT NULL DEFAULT ''pending''', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='manual_review_reason'
), 'ALTER TABLE bookings ADD COLUMN manual_review_reason varchar(255) NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='next_retry_at'
), 'ALTER TABLE bookings ADD COLUMN next_retry_at datetime NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='refund_status'
), 'ALTER TABLE bookings ADD COLUMN refund_status varchar(32) NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='refund_initiated_at'
), 'ALTER TABLE bookings ADD COLUMN refund_initiated_at datetime NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(NOT EXISTS (
  SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='bookings' AND COLUMN_NAME='refund_completed_at'
), 'ALTER TABLE bookings ADD COLUMN refund_completed_at datetime NULL', 'SELECT 1'));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

CREATE TABLE IF NOT EXISTS booking_attempts (
  id bigint unsigned NOT NULL AUTO_INCREMENT,
  booking_id bigint unsigned NOT NULL,
  operation varchar(32) NOT NULL,
  attempt_number int unsigned NOT NULL DEFAULT 1,
  correlation_id varchar(64) NOT NULL,
  started_at datetime NOT NULL,
  finished_at datetime NULL,
  http_status int NULL,
  provider_object_ids json NULL,
  outcome_classification varchar(32) NOT NULL DEFAULT 'unknown',
  retryable tinyint(1) NOT NULL DEFAULT 0,
  sanitized_error varchar(500) NULL,
  redacted_request_metadata json NULL,
  redacted_response_metadata json NULL,
  created_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_booking_operation (booking_id, operation, started_at),
  KEY idx_correlation (correlation_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS booking_status_history (
  id bigint unsigned NOT NULL AUTO_INCREMENT,
  booking_id bigint unsigned NOT NULL,
  dimension varchar(32) NOT NULL,
  old_state varchar(32) NULL,
  new_state varchar(32) NOT NULL,
  source varchar(32) NOT NULL,
  reason varchar(255) NULL,
  correlation_id varchar(64) NULL,
  created_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_booking_history (booking_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS booking_jobs (
  id bigint unsigned NOT NULL AUTO_INCREMENT,
  booking_id bigint unsigned NOT NULL,
  job_type varchar(32) NOT NULL,
  due_at datetime NOT NULL,
  reservation_deadline datetime NULL,
  attempt_count int unsigned NOT NULL DEFAULT 0,
  status varchar(32) NOT NULL DEFAULT 'queued',
  lease_token varchar(64) NULL,
  lease_expires_at datetime NULL,
  dedupe_key varchar(128) NOT NULL,
  last_error varchar(500) NULL,
  created_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_booking_job_dedupe (dedupe_key),
  KEY idx_due_jobs (status, due_at),
  KEY idx_job_lease (status, lease_expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notification_outbox (
  id bigint unsigned NOT NULL AUTO_INCREMENT,
  booking_id bigint unsigned NULL,
  event_key varchar(64) NOT NULL,
  recipient_channel varchar(16) NOT NULL,
  recipient varchar(255) NOT NULL,
  dedupe_key varchar(128) NOT NULL,
  payload_json json NOT NULL,
  delivery_state varchar(32) NOT NULL DEFAULT 'pending',
  retry_count int unsigned NOT NULL DEFAULT 0,
  next_attempt_at datetime NOT NULL,
  provider_response_reference varchar(255) NULL,
  sent_at datetime NULL,
  read_at datetime NULL,
  created_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_notification_dedupe (dedupe_key),
  KEY idx_notification_due (delivery_state, next_attempt_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS stripe_webhook_events (
  event_id varchar(255) NOT NULL,
  event_type varchar(128) NOT NULL,
  processed_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (event_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS booking_creation_attempts (
  id bigint unsigned NOT NULL AUTO_INCREMENT,
  ip_hash varchar(64) NOT NULL,
  order_key varchar(64) NULL,
  created_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_creation_rate (ip_hash, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS booking_worker_heartbeat (
  worker_name varchar(64) NOT NULL,
  last_heartbeat_at datetime NOT NULL,
  batch_size int unsigned NOT NULL DEFAULT 10,
  result varchar(255) NOT NULL,
  updated_at datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (worker_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

UPDATE bookings
SET supplier_booking_status =
  CASE WHEN api_booking_id IS NOT NULL THEN 'accepted'
       ELSE 'outcome_unknown' END
WHERE supplier_booking_status = 'not_started';

UPDATE bookings
SET customer_payment_status =
  CASE WHEN payment_status IN ('completed','paid','succeeded','refunded','partially_refunded') THEN 'captured'
       ELSE 'not_started' END
WHERE customer_payment_status = 'not_started';

UPDATE bookings
SET ticket_fulfillment_status =
  CASE WHEN eticket_status = 'available' THEN 'available'
       WHEN eticket_status = 'processing' THEN 'processing'
       ELSE 'pending' END
WHERE ticket_fulfillment_status = 'pending';

UPDATE bookings
SET order_key = booking_reference
WHERE order_key IS NULL AND booking_reference IS NOT NULL;

-- Existing duplicate references must be cleaned before these provider/order identity indexes are enabled.
-- This migration intentionally leaves the following constraints for the reviewed/additive deployment step.
SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM (SELECT booking_reference FROM bookings GROUP BY booking_reference HAVING COUNT(*) > 1) duplicates) = 0
  AND NOT EXISTS (SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'bookings' AND INDEX_NAME = 'uq_bookings_booking_reference'),
  'ALTER TABLE bookings ADD UNIQUE KEY uq_bookings_booking_reference (booking_reference)',
  'SELECT ''Duplicate booking references require manual review; no uniqueness constraint added'' AS migration_action'
));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(
  (SELECT COUNT(*) FROM (SELECT order_key FROM bookings WHERE order_key IS NOT NULL GROUP BY order_key HAVING COUNT(*) > 1) duplicates) = 0
  AND NOT EXISTS (SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'bookings' AND INDEX_NAME = 'uq_bookings_order_key'),
  'ALTER TABLE bookings ADD UNIQUE KEY uq_bookings_order_key (order_key)',
  'SELECT ''Duplicate order keys require manual review; no uniqueness constraint added'' AS migration_action'
));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(
  NOT EXISTS (SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'bookings' AND INDEX_NAME = 'idx_bookings_api_booking_id'),
  'ALTER TABLE bookings ADD INDEX idx_bookings_api_booking_id (api_booking_id)',
  'SELECT 1'
));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @sql = (SELECT IF(
  NOT EXISTS (SELECT 1 FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'bookings' AND INDEX_NAME = 'idx_bookings_api_reservation_id'),
  'ALTER TABLE bookings ADD INDEX idx_bookings_api_reservation_id (api_reservation_id)',
  'SELECT 1'
));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
