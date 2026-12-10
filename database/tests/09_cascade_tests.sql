-- ============================================================
-- Script     : 09_cascade_tests.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 4: demonstrate each delete rule by deleting a parent row and showing what happened
-- to its child rows. Every test ends with ROLLBACK, so the real data is unchanged.
--
--   Rule              Foreign key                 Child -> Parent
--   ON DELETE CASCADE fk_payments_bookings        payments -> bookings
--   ON DELETE SET NULL fk_bookings_promo_codes    bookings -> promo_codes
--   ON DELETE SET NULL fk_bookings_plans          bookings -> plans
--   NO ACTION         fk_bookings_courts          bookings -> courts
--   NO ACTION         fk_bookings_customers       bookings -> customers
--   NO ACTION         fk_bookings_price_tiers     bookings -> price_tiers
-- Run with:  sqlplus /nolog @09_cascade_tests.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL 09_cascade_tests_output.txt
SHOW USER
SHOW CON_NAME

-- Delete rule of every foreign key, from the data dictionary
COLUMN constraint_name FORMAT A26
COLUMN child_table     FORMAT A12
COLUMN parent_table    FORMAT A12
COLUMN delete_rule     FORMAT A11
SELECT c.constraint_name, c.table_name AS child_table, p.table_name AS parent_table, c.delete_rule
FROM user_constraints c
JOIN user_constraints p ON p.constraint_name = c.r_constraint_name
WHERE c.constraint_type = 'R'
ORDER BY c.delete_rule, c.constraint_name;

-- ============================================================
-- 1. ON DELETE CASCADE: deleting a booking also deletes its payment
-- ============================================================
SELECT booking_id, payment_id, payment_method, payment_status
FROM payments WHERE booking_id = 'BK00001';

DELETE FROM bookings WHERE booking_id = 'BK00001';

-- The payment row is gone too (expected: 0)
SELECT COUNT(*) AS payments_left_for_bk00001 FROM payments WHERE booking_id = 'BK00001';

ROLLBACK;
SELECT COUNT(*) AS payment_restored FROM payments WHERE booking_id = 'BK00001';

-- ============================================================
-- 2. ON DELETE SET NULL: deleting a promo code keeps the bookings, but clears their promo_code
-- ============================================================
SELECT COUNT(*) AS bookings_with_teamnight10 FROM bookings WHERE promo_code = 'TEAMNIGHT10';

DELETE FROM promo_codes WHERE promo_code = 'TEAMNIGHT10';

-- The bookings still exist (same count as before) but promo_code is now NULL
SELECT COUNT(*) AS bookings_with_teamnight10 FROM bookings WHERE promo_code = 'TEAMNIGHT10';
SELECT COUNT(*) AS promo_bookings_without_code
FROM bookings WHERE discount_category = 'Promo' AND promo_code IS NULL;

ROLLBACK;

--    Same rule on plans: delete the 10-Hour Pack (P04)
SELECT COUNT(*) AS bookings_on_p04 FROM bookings WHERE plan_id = 'P04';
DELETE FROM plans WHERE plan_id = 'P04';
SELECT COUNT(*) AS bookings_on_p04 FROM bookings WHERE plan_id = 'P04';
SELECT COUNT(*) AS package_bookings_without_plan
FROM bookings WHERE discount_category = 'Package Credit' AND plan_id IS NULL;
ROLLBACK;

-- ============================================================
-- 3. NO ACTION: a parent that still has bookings cannot be deleted
--    expected ORA-02292 integrity constraint (GAEL_ADMIN.FK_...) violated - child record found
-- ============================================================
SELECT COUNT(*) AS bookings_on_c01 FROM bookings WHERE court_id = 'C01';
DELETE FROM courts WHERE court_id = 'C01';

DELETE FROM customers WHERE customer_id = 'CU0016';

DELETE FROM price_tiers WHERE tier_id = 'PEAK';

-- Nothing was deleted
SELECT (SELECT COUNT(*) FROM courts)      AS courts,
       (SELECT COUNT(*) FROM customers)   AS customers,
       (SELECT COUNT(*) FROM price_tiers) AS price_tiers
FROM dual;

--    A parent with NO bookings can be deleted under NO ACTION
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C99', 'Spare Court', 'Tennis', 20);
DELETE FROM courts WHERE court_id = 'C99';
ROLLBACK;

-- ============================================================
-- 4. Key updates without ON UPDATE CASCADE
--    Changing a parent key that has children is rejected (ORA-02292), so a key is changed in
--    three steps inside one transaction: add the new parent, move the children, delete the old parent.
-- ============================================================
UPDATE courts SET court_id = 'C11' WHERE court_id = 'C10';

INSERT INTO courts (court_id, court_name, sport, hourly_rate)
SELECT 'C11', court_name || ' (new)', sport, hourly_rate FROM courts WHERE court_id = 'C10';
UPDATE bookings SET court_id = 'C11' WHERE court_id = 'C10';
DELETE FROM courts WHERE court_id = 'C10';

SELECT court_id, COUNT(*) AS bookings FROM bookings WHERE court_id IN ('C10','C11') GROUP BY court_id;

ROLLBACK;
SELECT court_id, COUNT(*) AS bookings FROM bookings WHERE court_id IN ('C10','C11') GROUP BY court_id;

SPOOL OFF
