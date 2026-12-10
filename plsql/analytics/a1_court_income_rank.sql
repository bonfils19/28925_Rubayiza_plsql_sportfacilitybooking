-- ============================================================
-- Script     : a1_court_income_rank.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- BUSINESS QUESTION: Which courts bring in the most money, both across the venue and
-- inside their own sport, and what share of the income does each court earn?
-- Window functions: RANK, DENSE_RANK ... PARTITION BY sport, RATIO_TO_REPORT,
--                   SUM() OVER (PARTITION BY sport)
-- Income kept = price charged - refund (the money the venue actually keeps).

COLUMN court_name FORMAT A20
COLUMN sport      FORMAT A11
WITH court_income AS (
  SELECT c.court_id, c.court_name, c.sport,
         COUNT(*)                                                  AS bookings,
         SUM(b.original_price - b.discount_amount - p.refund_amount) AS income_kept
    FROM bookings b
    JOIN courts   c ON c.court_id   = b.court_id
    JOIN payments p ON p.booking_id = b.booking_id
   GROUP BY c.court_id, c.court_name, c.sport
)
SELECT court_name,
       sport,
       bookings,
       income_kept,
       RANK()       OVER (ORDER BY income_kept DESC)                       AS venue_rank,
       DENSE_RANK() OVER (PARTITION BY sport ORDER BY income_kept DESC)    AS rank_in_sport,
       ROUND(RATIO_TO_REPORT(income_kept) OVER () * 100, 1)                AS pct_of_venue,
       ROUND(income_kept / SUM(income_kept) OVER (PARTITION BY sport) * 100, 1) AS pct_of_sport
  FROM court_income
 ORDER BY venue_rank;
