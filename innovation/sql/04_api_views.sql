-- ============================================================
-- Script     : 04_api_views.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Read-only views the web API needs for its forms, for "find my booking" and for the alerts.
-- vw_customer_options lists the values allowed by the check constraints on CUSTOMERS and
-- PAYMENTS (Package Credit is left out: it is only for package plans, not web bookings).
-- Run through innovation_run_all.sql (connected as gael_admin).

SPOOL 04_api_views_output.txt
SHOW USER

CREATE OR REPLACE VIEW vw_court_list AS
SELECT court_id, court_name, sport, hourly_rate
  FROM courts
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_customer_options AS
SELECT 'AGE_GROUP' AS option_type, column_value AS option_value, ROWNUM AS sort_order
  FROM TABLE(sys.odcivarchar2list('16-20', '21-25', '26-35', '36-45', '46+'))
UNION ALL
SELECT 'CUSTOMER_TYPE', column_value, ROWNUM
  FROM TABLE(sys.odcivarchar2list('Individual', 'Student', 'Team/Corporate'))
UNION ALL
SELECT 'PAYMENT_METHOD', column_value, ROWNUM
  FROM TABLE(sys.odcivarchar2list('Card', 'Mobile Money', 'Digital Wallet'))
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_booking_lookup AS
SELECT b.booking_id, b.customer_id, u.customer_name, b.booking_date, b.start_hour, b.hours_booked,
       b.court_id, c.court_name, c.sport, b.players, b.status, b.booked_via, b.cancel_reason,
       b.original_price - b.discount_amount AS price_charged,
       NVL(p.refund_amount, 0)               AS refund_amount,
       p.payment_method
  FROM bookings b
  JOIN courts    c ON c.court_id    = b.court_id
  JOIN customers u ON u.customer_id = b.customer_id
  LEFT JOIN payments p ON p.booking_id = b.booking_id
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_alerts AS
SELECT alert_id, created_at, alert_type, severity, message, source
  FROM ssfms_alerts
WITH READ ONLY;

COLUMN option_value FORMAT A16
SELECT option_type, option_value FROM vw_customer_options ORDER BY option_type, sort_order;
SELECT COUNT(*) AS courts FROM vw_court_list;
SELECT COUNT(*) AS bookings FROM vw_booking_lookup;
SELECT object_name, status FROM user_objects
 WHERE object_name IN ('VW_COURT_LIST', 'VW_CUSTOMER_OPTIONS', 'VW_BOOKING_LOOKUP', 'VW_ALERTS') ORDER BY object_name;

SPOOL OFF
