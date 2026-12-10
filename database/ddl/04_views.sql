-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility and Management System  | Phase IV report views

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

CREATE OR REPLACE VIEW vw_booking_details AS
SELECT b.booking_id,
       b.booking_date,
       b.start_hour,
       b.hours_booked,
       c.court_name,
       c.sport,
       u.customer_name,
       b.status,
       t.tier_name,
       pl.plan_name,
       b.original_price,
       b.discount_amount,
       b.original_price - b.discount_amount                      AS price_charged,
       NVL(p.refund_amount, 0)                                   AS refund_amount,
       b.original_price - b.discount_amount - NVL(p.refund_amount, 0) AS income_kept,
       p.payment_method
FROM bookings b
JOIN courts      c  ON c.court_id    = b.court_id
JOIN customers   u  ON u.customer_id = b.customer_id
JOIN price_tiers t  ON t.tier_id     = b.tier_id
LEFT JOIN plans  pl ON pl.plan_id    = b.plan_id
LEFT JOIN payments p ON p.booking_id = b.booking_id
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_monthly_income AS
SELECT TO_CHAR(b.booking_date, 'YYYY-MM')                         AS booking_month,
       COUNT(*)                                                   AS total_bookings,
       SUM(CASE WHEN b.status = 'Completed' THEN 1 ELSE 0 END)   AS completed,
       SUM(CASE WHEN b.status = 'Cancelled' THEN 1 ELSE 0 END)   AS cancelled,
       SUM(CASE WHEN b.status = 'No-Show'   THEN 1 ELSE 0 END)   AS no_shows,
       SUM(b.original_price - b.discount_amount - NVL(p.refund_amount, 0)) AS income_kept
FROM bookings b
LEFT JOIN payments p ON p.booking_id = b.booking_id
GROUP BY TO_CHAR(b.booking_date, 'YYYY-MM');

CREATE OR REPLACE VIEW vw_court_summary AS
SELECT c.court_id,
       c.court_name,
       c.sport,
       COUNT(*)                                                   AS total_bookings,
       SUM(CASE WHEN b.status IN ('Completed','No-Show') THEN b.hours_booked ELSE 0 END) AS booked_hours,
       SUM(b.original_price - b.discount_amount - NVL(p.refund_amount, 0)) AS income_kept
FROM bookings b
JOIN courts c ON c.court_id = b.court_id
LEFT JOIN payments p ON p.booking_id = b.booking_id
GROUP BY c.court_id, c.court_name, c.sport;

CREATE OR REPLACE VIEW vw_cancelled_bookings AS
SELECT booking_id, booking_date, start_hour, court_id, customer_id, status, cancel_reason
FROM bookings
WHERE status = 'Cancelled'
WITH CHECK OPTION CONSTRAINT ck_vw_cancelled_bookings;

SELECT view_name FROM user_views ORDER BY view_name;
