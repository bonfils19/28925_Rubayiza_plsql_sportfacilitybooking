-- ============================================================
-- Script     : 10_validation.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 10: validate the loaded data.
--   1. Row counts: staging compared with the final tables
--   2. Orphan check: no child row is missing its parent
--   3. All constraints ENABLED and VALIDATED, all indexes VALID
--   4. Business checks on the loaded values
--   5. Task 5: execution plan of one query before and after its index
-- Run with:  sqlplus /nolog @10_validation.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL 10_validation_output.txt
SHOW USER
SHOW CON_NAME

-- ============================================================
-- 1. Row counts: staging vs tables
--    bookings and payments hold one row per staging row; customers hold one row per
--    distinct customer_id; courts, price tiers, plans and promo codes are reference
--    data inserted directly, compared with the distinct values found in staging.
-- ============================================================
COLUMN table_name FORMAT A12
SELECT 'bookings' AS table_name, (SELECT COUNT(*) FROM stg_booking) AS staging_rows,
       (SELECT COUNT(*) FROM bookings) AS table_rows FROM dual
UNION ALL
SELECT 'payments', (SELECT COUNT(*) FROM stg_booking), (SELECT COUNT(*) FROM payments) FROM dual
UNION ALL
SELECT 'customers', (SELECT COUNT(DISTINCT customer_id) FROM stg_booking), (SELECT COUNT(*) FROM customers) FROM dual
UNION ALL
SELECT 'courts', (SELECT COUNT(DISTINCT court) FROM stg_booking), (SELECT COUNT(*) FROM courts) FROM dual
UNION ALL
SELECT 'price_tiers', (SELECT COUNT(DISTINCT price_time) FROM stg_booking), (SELECT COUNT(*) FROM price_tiers) FROM dual
UNION ALL
SELECT 'plans', (SELECT COUNT(DISTINCT membership_plan) FROM stg_booking), (SELECT COUNT(*) FROM plans) FROM dual
UNION ALL
SELECT 'promo_codes', (SELECT COUNT(DISTINCT promo_code) FROM stg_booking), (SELECT COUNT(*) FROM promo_codes) FROM dual;

-- Rows of staging that did not reach bookings (expected: 0)
SELECT COUNT(*) AS staging_rows_not_loaded
FROM stg_booking s
WHERE NOT EXISTS (SELECT 1 FROM bookings b WHERE b.booking_id = s.booking_id);

-- ============================================================
-- 2. Orphan check: every foreign key value finds its parent (all expected: 0)
-- ============================================================
SELECT 'bookings -> courts' AS relationship, COUNT(*) AS orphans
FROM bookings b WHERE NOT EXISTS (SELECT 1 FROM courts c WHERE c.court_id = b.court_id)
UNION ALL
SELECT 'bookings -> customers', COUNT(*)
FROM bookings b WHERE NOT EXISTS (SELECT 1 FROM customers c WHERE c.customer_id = b.customer_id)
UNION ALL
SELECT 'bookings -> price_tiers', COUNT(*)
FROM bookings b WHERE NOT EXISTS (SELECT 1 FROM price_tiers t WHERE t.tier_id = b.tier_id)
UNION ALL
SELECT 'bookings -> plans', COUNT(*)
FROM bookings b WHERE b.plan_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM plans p WHERE p.plan_id = b.plan_id)
UNION ALL
SELECT 'bookings -> promo_codes', COUNT(*)
FROM bookings b WHERE b.promo_code IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM promo_codes p WHERE p.promo_code = b.promo_code)
UNION ALL
SELECT 'payments -> bookings', COUNT(*)
FROM payments p WHERE NOT EXISTS (SELECT 1 FROM bookings b WHERE b.booking_id = p.booking_id)
UNION ALL
SELECT 'bookings without payment', COUNT(*)
FROM bookings b WHERE NOT EXISTS (SELECT 1 FROM payments p WHERE p.booking_id = b.booking_id);

-- ============================================================
-- 3. Constraint and index status
-- ============================================================
-- Constraints that are NOT enabled and validated (expected: no rows)
COLUMN constraint_name FORMAT A32
SELECT constraint_name, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS')
  AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

SELECT COUNT(*) AS total_constraints,
       SUM(CASE WHEN status = 'ENABLED' AND validated = 'VALIDATED' THEN 1 ELSE 0 END) AS enabled_validated
FROM user_constraints
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS');

COLUMN index_name      FORMAT A30
COLUMN tablespace_name FORMAT A16
SELECT index_name, table_name, status, tablespace_name
FROM user_indexes
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS')
ORDER BY table_name, index_name;

-- ============================================================
-- 4. Business checks on the loaded values (all expected: 0)
-- ============================================================
SELECT 'cancelled without reason' AS check_name, COUNT(*) AS problems
FROM bookings WHERE status = 'Cancelled' AND cancel_reason IS NULL
UNION ALL
SELECT 'promo booking without code', COUNT(*)
FROM bookings WHERE discount_category = 'Promo' AND promo_code IS NULL
UNION ALL
SELECT 'membership/package booking without plan', COUNT(*)
FROM bookings WHERE discount_category IN ('Membership','Package Credit') AND plan_id IS NULL
UNION ALL
SELECT 'refund larger than amount paid', COUNT(*)
FROM bookings b JOIN payments p ON p.booking_id = b.booking_id
WHERE p.refund_amount > b.original_price - b.discount_amount
UNION ALL
SELECT 'weekday differs from raw file', COUNT(*)
FROM bookings b JOIN stg_booking s ON s.booking_id = b.booking_id
WHERE TRIM(TO_CHAR(b.booking_date, 'Day', 'NLS_DATE_LANGUAGE=ENGLISH')) <> s.day_name
UNION ALL
SELECT 'price charged differs from raw file', COUNT(*)
FROM bookings b JOIN stg_booking s ON s.booking_id = b.booking_id
WHERE ABS((b.original_price - b.discount_amount) - TO_NUMBER(s.price_charged)) > 0.01;

-- Money totals: tables compared with the raw file
SELECT (SELECT SUM(original_price - discount_amount) FROM bookings)  AS charged_in_tables,
       (SELECT SUM(TO_NUMBER(price_charged)) FROM stg_booking)        AS charged_in_raw_file,
       (SELECT SUM(refund_amount) FROM payments)                      AS refunds_in_tables,
       (SELECT SUM(TO_NUMBER(refund)) FROM stg_booking)               AS refunds_in_raw_file
FROM dual;

-- ============================================================
-- 5. Task 5: execution plan before and after an index
--    Query: the court-availability check ("what is booked on court C01 on 15 Sep 2026?"),
--    the most frequent search in the system. Without an index on court and date, Oracle must
--    read the whole BOOKINGS table (TABLE ACCESS FULL). With the composite index
--    IDX_BOOKINGS_COURT_DATE_HOUR it jumps straight to the few matching rows (INDEX RANGE SCAN).
--    The indexes that could serve this query are made INVISIBLE for the "before" plan,
--    then VISIBLE again. INVISIBLE keeps the index maintained but hidden from the optimizer.
-- ============================================================
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);

ALTER INDEX idx_bookings_court_date_hour INVISIBLE;
ALTER INDEX idx_bookings_booking_date    INVISIBLE;
ALTER INDEX idx_bookings_active_slot     INVISIBLE;

EXPLAIN PLAN SET STATEMENT_ID = 'BEFORE' FOR
SELECT booking_id, start_hour, hours_booked, status
FROM bookings WHERE court_id = 'C01' AND booking_date = DATE '2026-09-15';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'BEFORE', 'BASIC +ROWS +COST'));

ALTER INDEX idx_bookings_court_date_hour VISIBLE;

EXPLAIN PLAN SET STATEMENT_ID = 'AFTER' FOR
SELECT booking_id, start_hour, hours_booked, status
FROM bookings WHERE court_id = 'C01' AND booking_date = DATE '2026-09-15';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'AFTER', 'BASIC +ROWS +COST'));

ALTER INDEX idx_bookings_booking_date VISIBLE;
ALTER INDEX idx_bookings_active_slot  VISIBLE;

-- All indexes are visible again (expected: no rows)
SELECT index_name, visibility FROM user_indexes WHERE visibility <> 'VISIBLE';

SPOOL OFF
