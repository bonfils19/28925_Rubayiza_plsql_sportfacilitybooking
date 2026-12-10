-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility and Management System  | Phase IV indexes

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

CREATE INDEX idx_bookings_court_date_hour ON bookings (court_id, booking_date, start_hour) TABLESPACE ssfms_idx;

CREATE INDEX idx_bookings_customer_id ON bookings (customer_id) TABLESPACE ssfms_idx;
CREATE INDEX idx_bookings_tier_id     ON bookings (tier_id)     TABLESPACE ssfms_idx;
CREATE INDEX idx_bookings_plan_id     ON bookings (plan_id)     TABLESPACE ssfms_idx;
CREATE INDEX idx_bookings_promo_code  ON bookings (promo_code)  TABLESPACE ssfms_idx;

CREATE INDEX idx_bookings_booking_date ON bookings (booking_date) TABLESPACE ssfms_idx;


CREATE UNIQUE INDEX idx_bookings_active_slot ON bookings (
  CASE WHEN status IN ('Completed','No-Show') THEN court_id      END,
  CASE WHEN status IN ('Completed','No-Show') THEN booking_date  END,
  CASE WHEN status IN ('Completed','No-Show') THEN start_hour    END
) TABLESPACE ssfms_idx;

COLUMN index_name FORMAT A32
COLUMN table_name FORMAT A14
COLUMN tablespace_name FORMAT A16
SELECT index_name, table_name, uniqueness, tablespace_name
FROM user_indexes
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS')
ORDER BY table_name, index_name;

