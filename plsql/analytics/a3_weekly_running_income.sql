-- ============================================================
-- Script     : a3_weekly_running_income.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- BUSINESS QUESTION: How fast does income build up over the quarter, and is the weekly
-- trend (smoothed over 4 weeks) going up?
-- Window functions: SUM() OVER (ORDER BY week ROWS UNBOUNDED PRECEDING) = running total
--                   AVG() OVER (ORDER BY week ROWS 3 PRECEDING)          = 4-week moving average
-- Weeks start on Monday (ISO week). The first and last weeks are partial (1 Sep is a
-- Tuesday, 30 Nov is a Monday).

WITH weekly AS (
  SELECT TRUNC(b.booking_date, 'IW')                                AS week_start,
         COUNT(DISTINCT b.booking_date)                             AS days_in_data,
         COUNT(*)                                                   AS bookings,
         SUM(b.original_price - b.discount_amount - p.refund_amount) AS income_kept
    FROM bookings b
    JOIN payments p ON p.booking_id = b.booking_id
   GROUP BY TRUNC(b.booking_date, 'IW')
)
SELECT TO_CHAR(week_start, 'YYYY-MM-DD')                                         AS week_of,
       days_in_data,
       bookings,
       income_kept,
       SUM(income_kept) OVER (ORDER BY week_start ROWS UNBOUNDED PRECEDING)      AS running_income,
       ROUND(AVG(income_kept) OVER (ORDER BY week_start ROWS 3 PRECEDING), 2)    AS moving_avg_4wk
  FROM weekly
 ORDER BY week_start;
