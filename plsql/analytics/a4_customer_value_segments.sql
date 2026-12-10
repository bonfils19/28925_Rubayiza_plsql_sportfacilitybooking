-- ============================================================
-- Script     : a4_customer_value_segments.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- BUSINESS QUESTION: Who are our most valuable customers, and how much of the income
-- depends on the top group? (Who should get loyalty offers?)
-- Window functions: ROW_NUMBER for the top-10 list, SUM() OVER (ORDER BY ...) for the
--                   cumulative share, NTILE(4) to split customers into value quartiles.

COLUMN customer_name FORMAT A22
COLUMN customer_type FORMAT A15

PROMPT --- a4 (part 1): top 10 customers by income kept, with cumulative share of all income
WITH spend AS (
  SELECT u.customer_id, u.customer_name, u.customer_type,
         COUNT(*)                                                    AS bookings,
         SUM(b.original_price - b.discount_amount - p.refund_amount) AS income_kept
    FROM bookings  b
    JOIN customers u ON u.customer_id = b.customer_id
    JOIN payments  p ON p.booking_id  = b.booking_id
   GROUP BY u.customer_id, u.customer_name, u.customer_type
), ranked AS (
  SELECT s.*,
         ROW_NUMBER() OVER (ORDER BY income_kept DESC, customer_id)               AS rn,
         ROUND(SUM(income_kept) OVER (ORDER BY income_kept DESC, customer_id
                                      ROWS UNBOUNDED PRECEDING)
               / SUM(income_kept) OVER () * 100, 1)                               AS cumulative_pct
    FROM spend s
)
SELECT rn AS position, customer_id, customer_name, customer_type, bookings, income_kept, cumulative_pct
  FROM ranked
 WHERE rn <= 10
 ORDER BY rn;

PROMPT --- a4 (part 2): customers split into 4 equal groups (quartiles) by income kept
WITH spend AS (
  SELECT b.customer_id,
         COUNT(*)                                                    AS bookings,
         SUM(b.original_price - b.discount_amount - p.refund_amount) AS income_kept
    FROM bookings b
    JOIN payments p ON p.booking_id = b.booking_id
   GROUP BY b.customer_id
), q AS (
  SELECT s.*, NTILE(4) OVER (ORDER BY income_kept DESC) AS quartile
    FROM spend s
)
SELECT quartile,
       COUNT(*)                                            AS customers,
       ROUND(AVG(bookings), 1)                             AS avg_bookings,
       ROUND(AVG(income_kept), 2)                          AS avg_income,
       SUM(income_kept)                                    AS income_kept,
       ROUND(RATIO_TO_REPORT(SUM(income_kept)) OVER () * 100, 1) AS pct_of_income
  FROM q
 GROUP BY quartile
 ORDER BY quartile;
