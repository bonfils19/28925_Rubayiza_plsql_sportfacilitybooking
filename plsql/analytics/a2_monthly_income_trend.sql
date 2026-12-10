-- ============================================================
-- Script     : a2_monthly_income_trend.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- BUSINESS QUESTION: Is income growing or falling from one month to the next for each
-- sport, and by how much?
-- Window functions: LAG() OVER (PARTITION BY sport ORDER BY month) compares each month
--                   with the previous month of the same sport.

COLUMN sport FORMAT A11
WITH monthly AS (
  SELECT c.sport,
         TRUNC(b.booking_date, 'MM')                                AS month_start,
         COUNT(*)                                                   AS bookings,
         SUM(b.original_price - b.discount_amount - p.refund_amount) AS income_kept
    FROM bookings b
    JOIN courts   c ON c.court_id   = b.court_id
    JOIN payments p ON p.booking_id = b.booking_id
   GROUP BY c.sport, TRUNC(b.booking_date, 'MM')
)
SELECT sport,
       TO_CHAR(month_start, 'YYYY-MM')                                       AS month,
       bookings,
       income_kept,
       LAG(income_kept) OVER (PARTITION BY sport ORDER BY month_start)       AS prev_month_income,
       income_kept - LAG(income_kept) OVER (PARTITION BY sport ORDER BY month_start) AS change,
       ROUND((income_kept - LAG(income_kept) OVER (PARTITION BY sport ORDER BY month_start))
             / LAG(income_kept) OVER (PARTITION BY sport ORDER BY month_start) * 100, 1) AS pct_change
  FROM monthly
 ORDER BY sport, month_start;
