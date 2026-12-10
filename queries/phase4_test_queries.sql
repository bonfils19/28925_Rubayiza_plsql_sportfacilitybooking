-- ============================================================
-- Script     : phase4_test_queries.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 6 and Task 10: test queries on the loaded data.
--   Part 1  Joins
--   Part 2  GROUP BY
--   Part 3  Subqueries
--   Part 4  Views
-- Run with:  sqlplus /nolog @phase4_test_queries.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL phase4_test_queries_output.txt
SHOW USER
SHOW CON_NAME

COLUMN court_name     FORMAT A18
COLUMN customer_name  FORMAT A20
COLUMN sport          FORMAT A10
COLUMN tier_name      FORMAT A16
COLUMN plan_name      FORMAT A16
COLUMN payment_method FORMAT A14
COLUMN status         FORMAT A10
COLUMN cancel_reason  FORMAT A22

-- ============================================================
-- Part 1: JOINS
-- ============================================================
-- 1.1 Inner join of four tables: first 10 bookings with court, customer, price tier and payment
SELECT b.booking_id, b.booking_date, b.start_hour, c.court_name, u.customer_name,
       t.tier_name, b.original_price - b.discount_amount AS price_charged, p.payment_method
FROM bookings b
JOIN courts      c ON c.court_id    = b.court_id
JOIN customers   u ON u.customer_id = b.customer_id
JOIN price_tiers t ON t.tier_id     = b.tier_id
JOIN payments    p ON p.booking_id  = b.booking_id
ORDER BY b.booking_id
FETCH FIRST 10 ROWS ONLY;

-- 1.2 LEFT JOIN: every plan, including how many bookings used it
SELECT pl.plan_id, pl.plan_name, pl.plan_type, COUNT(b.booking_id) AS bookings
FROM plans pl
LEFT JOIN bookings b ON b.plan_id = pl.plan_id
GROUP BY pl.plan_id, pl.plan_name, pl.plan_type
ORDER BY pl.plan_id;

-- 1.3 Join with a filter: refunded bookings with their reason and refund
SELECT b.booking_id, b.booking_date, c.court_name, b.cancel_reason, p.payment_status, p.refund_amount
FROM bookings b
JOIN courts   c ON c.court_id   = b.court_id
JOIN payments p ON p.booking_id = b.booking_id
WHERE p.payment_status = 'Refunded'
ORDER BY p.refund_amount DESC
FETCH FIRST 10 ROWS ONLY;

-- ============================================================
-- Part 2: GROUP BY
-- ============================================================
-- 2.1 Bookings and income per sport
SELECT c.sport,
       COUNT(*)                                                              AS bookings,
       SUM(b.hours_booked)                                                   AS hours,
       SUM(b.original_price - b.discount_amount - p.refund_amount)           AS income_kept
FROM bookings b
JOIN courts   c ON c.court_id   = b.court_id
JOIN payments p ON p.booking_id = b.booking_id
GROUP BY c.sport
ORDER BY income_kept DESC;

-- 2.2 Status mix per booking channel
SELECT booked_via, status, COUNT(*) AS bookings,
       ROUND(100 * RATIO_TO_REPORT(COUNT(*)) OVER (PARTITION BY booked_via), 1) AS pct_of_channel
FROM bookings
GROUP BY booked_via, status
ORDER BY booked_via, status;

-- 2.3 Cancellation reasons, only those with more than 80 cancellations (HAVING)
SELECT cancel_reason, COUNT(*) AS cancellations
FROM bookings
WHERE status = 'Cancelled'
GROUP BY cancel_reason
HAVING COUNT(*) > 80
ORDER BY cancellations DESC;

-- 2.4 Busiest start hours
SELECT start_hour, COUNT(*) AS bookings
FROM bookings
WHERE status <> 'Cancelled'
GROUP BY start_hour
ORDER BY bookings DESC
FETCH FIRST 5 ROWS ONLY;

-- ============================================================
-- Part 3: SUBQUERIES
-- ============================================================
-- 3.1 Customers who spent more than the average customer (subquery in HAVING)
SELECT u.customer_id, u.customer_name, u.customer_type,
       SUM(b.original_price - b.discount_amount) AS total_spent
FROM customers u
JOIN bookings  b ON b.customer_id = u.customer_id
GROUP BY u.customer_id, u.customer_name, u.customer_type
HAVING SUM(b.original_price - b.discount_amount) >
       (SELECT AVG(spent)
        FROM (SELECT SUM(original_price - discount_amount) AS spent
              FROM bookings GROUP BY customer_id))
ORDER BY total_spent DESC
FETCH FIRST 10 ROWS ONLY;

-- 3.2 Courts whose number of bookings is above the average per court (subquery in WHERE)
SELECT c.court_id, c.court_name,
       (SELECT COUNT(*) FROM bookings b WHERE b.court_id = c.court_id) AS bookings
FROM courts c
WHERE (SELECT COUNT(*) FROM bookings b WHERE b.court_id = c.court_id) >
      (SELECT COUNT(*) / COUNT(DISTINCT court_id) FROM bookings)
ORDER BY bookings DESC;

-- 3.3 Customers who never cancelled (NOT EXISTS)
SELECT COUNT(*) AS customers_never_cancelled
FROM customers u
WHERE NOT EXISTS (SELECT 1 FROM bookings b
                  WHERE b.customer_id = u.customer_id AND b.status = 'Cancelled');

-- 3.4 Each customer's most recent booking (correlated subquery)
SELECT b.customer_id, b.booking_id, b.booking_date, b.court_id
FROM bookings b
WHERE b.booking_date = (SELECT MAX(b2.booking_date) FROM bookings b2 WHERE b2.customer_id = b.customer_id)
  AND b.customer_id IN ('CU0016', 'CU0188')
ORDER BY b.customer_id, b.booking_id;

-- 3.5 Promo codes used by bookings (IN subquery)
SELECT promo_code, discount_pct, promo_rule
FROM promo_codes
WHERE promo_code IN (SELECT promo_code FROM bookings WHERE promo_code IS NOT NULL)
ORDER BY promo_code;

-- ============================================================
-- Part 4: VIEWS
-- ============================================================
-- 4.1 Reporting view (joins six tables, WITH READ ONLY)
SELECT booking_id, booking_date, court_name, customer_name, status, price_charged, refund_amount, income_kept
FROM vw_booking_details
ORDER BY booking_id
FETCH FIRST 10 ROWS ONLY;

-- 4.2 Summary view: income per month (GROUP BY)
SELECT * FROM vw_monthly_income ORDER BY booking_month;

-- 4.3 Summary view: bookings, hours and income per court
SELECT * FROM vw_court_summary ORDER BY income_kept DESC;

-- 4.4 Protected view (WITH CHECK OPTION): cancelled bookings only
SELECT * FROM vw_cancelled_bookings ORDER BY booking_id FETCH FIRST 10 ROWS ONLY;
SELECT COUNT(*) AS cancelled_in_view FROM vw_cancelled_bookings;

SPOOL OFF
