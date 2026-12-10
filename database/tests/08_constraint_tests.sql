-- ============================================================
-- Script     : 08_constraint_tests.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 3: prove the constraints work. Each test below is an INSERT or UPDATE that
-- breaks one rule and must be REJECTED with the Oracle error shown in the comment.
-- The DEFAULT test is the only one that must SUCCEED; it is rolled back afterwards.
-- Nothing in this script changes the data permanently.
-- Run with:  sqlplus /nolog @08_constraint_tests.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL 08_constraint_tests_output.txt
SHOW USER
SHOW CON_NAME

-- ------------------------------------------------------------
-- 1. PRIMARY KEY  -> expected ORA-00001 unique constraint (GAEL_ADMIN.PK_COURTS) violated
--    Court C01 already exists.
-- ------------------------------------------------------------
INSERT INTO courts (court_id, court_name, sport, hourly_rate)
VALUES ('C01', 'Test Court', 'Tennis', 20);

-- ------------------------------------------------------------
-- 2. FOREIGN KEY  -> expected ORA-02291 integrity constraint (GAEL_ADMIN.FK_BOOKINGS_COURTS) violated - parent key not found
--    Court C99 does not exist.
-- ------------------------------------------------------------
INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id,
                      players, tier_id, original_price)
VALUES ('BK99001', DATE '2026-12-25', 10, 1, 'C99', 'CU0016', 4, 'NORMAL', 20);

--    Payment for a booking that does not exist -> ORA-02291 (FK_PAYMENTS_BOOKINGS)
INSERT INTO payments (payment_id, booking_id, payment_method)
VALUES ('PAY99001', 'BK99999', 'Card');

-- ------------------------------------------------------------
-- 3. NOT NULL  -> expected ORA-01400 cannot insert NULL into ("GAEL_ADMIN"."CUSTOMERS"."CUSTOMER_NAME")
-- ------------------------------------------------------------
INSERT INTO customers (customer_id, customer_name, age_group, customer_type)
VALUES ('CU9999', NULL, '21-25', 'Student');

-- ------------------------------------------------------------
-- 4. UNIQUE  -> expected ORA-00001 unique constraint (GAEL_ADMIN.UQ_COURTS_COURT_NAME) violated
--    The name "Football Pitch A" is already used by C01.
-- ------------------------------------------------------------
INSERT INTO courts (court_id, court_name, sport, hourly_rate)
VALUES ('C11', 'Football Pitch A', 'Football', 40);

--    A second payment for booking BK00001 -> ORA-00001 (UQ_PAYMENTS_BOOKING_ID)
INSERT INTO payments (payment_id, booking_id, payment_method)
VALUES ('PAY99002', 'BK00001', 'Card');

-- ------------------------------------------------------------
-- 5. CHECK constraints  -> expected ORA-02290 check constraint (GAEL_ADMIN.<name>) violated
-- ------------------------------------------------------------
-- 5a. CK_COURTS_SPORT: sport must be one of the five sports offered
UPDATE courts SET sport = 'Swimming' WHERE court_id = 'C01';

-- 5b. CK_COURTS_HOURLY_RATE: price per hour must be above zero
UPDATE courts SET hourly_rate = 0 WHERE court_id = 'C01';

-- 5c. CK_BOOKINGS_HOURS_BOOKED: a booking lasts 1 or 2 hours only
UPDATE bookings SET hours_booked = 3 WHERE booking_id = 'BK00001';

-- 5d. CK_BOOKINGS_START_HOUR: the facility opens at 06:00
UPDATE bookings SET start_hour = 5 WHERE booking_id = 'BK00001';

-- 5e. CK_BOOKINGS_END_HOUR: a booking must end by 22:00 (start 21 + 2 hours = 23)
UPDATE bookings SET start_hour = 21, hours_booked = 2 WHERE booking_id = 'BK00001';

-- 5f. CK_BOOKINGS_STATUS: only Completed, Cancelled or No-Show
UPDATE bookings SET status = 'Pending' WHERE booking_id = 'BK00001';

-- 5g. CK_BOOKINGS_CANCEL_REASON: a cancelled booking must give a reason
UPDATE bookings SET status = 'Cancelled', cancel_reason = NULL WHERE booking_id = 'BK00001';

-- 5h. CK_BOOKINGS_DISCOUNT_AMOUNT: the discount cannot be larger than the price
UPDATE bookings SET discount_amount = original_price + 1 WHERE booking_id = 'BK00001';

-- 5i. CK_BOOKINGS_PLAYERS: between 1 and 30 players
UPDATE bookings SET players = 0 WHERE booking_id = 'BK00001';

-- 5j. CK_CUSTOMERS_AGE_GROUP: only the five age bands
INSERT INTO customers (customer_id, customer_name, age_group, customer_type)
VALUES ('CU9999', 'Test Customer', '10-15', 'Student');

-- 5k. CK_PLANS_TYPE_RULE: a Monthly plan has a discount and no hours; a Package has hours and no discount
INSERT INTO plans (plan_id, plan_name, plan_type, discount_pct, hours_included)
VALUES ('P99', 'Broken Plan', 'Monthly', 0.10, 5);

-- 5l. CK_PAYMENTS_REFUND_AMOUNT: a refund cannot be negative
UPDATE payments SET refund_amount = -5 WHERE booking_id = 'BK00001';

-- ------------------------------------------------------------
-- 6. UNIQUE function-based index IDX_BOOKINGS_ACTIVE_SLOT (no double booking)
--    -> expected ORA-00001 unique constraint (GAEL_ADMIN.IDX_BOOKINGS_ACTIVE_SLOT) violated
--    Copies BK00001's court, date and hour into a new, active booking.
-- ------------------------------------------------------------
INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id,
                      players, tier_id, original_price)
SELECT 'BK99002', booking_date, start_hour, 1, court_id, 'CU0016', 4, tier_id, original_price
FROM bookings WHERE booking_id = 'BK00001';

-- ------------------------------------------------------------
-- 7. Protected views
-- 7a. WITH READ ONLY -> expected ORA-42399 cannot perform a DML operation on a read-only view
UPDATE vw_booking_details SET status = 'No-Show' WHERE booking_id = 'BK00001';

-- 7b. WITH CHECK OPTION -> expected ORA-01402 view WITH CHECK OPTION where-clause violation
--     vw_cancelled_bookings only shows Cancelled bookings, so a row that would leave the view is refused.
UPDATE vw_cancelled_bookings SET status = 'Completed', cancel_reason = NULL
WHERE booking_id = (SELECT MIN(booking_id) FROM bookings WHERE status = 'Cancelled');

-- ------------------------------------------------------------
-- 8. DEFAULT values -> this insert must SUCCEED.
--    booked_via, status, discount_category, discount_amount and reminder_opened are left out,
--    so Oracle fills them with their DEFAULT values. The payment uses payment_status and refund_amount defaults.
-- ------------------------------------------------------------
INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id,
                      players, tier_id, original_price)
VALUES ('BK99003', DATE '2026-12-25', 10, 1, 'C01', 'CU0016', 6, 'NORMAL', 40);

INSERT INTO payments (payment_id, booking_id, payment_method)
VALUES ('PAY99003', 'BK99003', 'Card');

COLUMN booked_via        FORMAT A12
COLUMN status            FORMAT A10
COLUMN discount_category FORMAT A10
COLUMN payment_status    FORMAT A10
SELECT b.booking_id, b.booked_via, b.status, b.discount_category, b.discount_amount, b.reminder_opened,
       p.payment_status, p.refund_amount
FROM bookings b JOIN payments p ON p.booking_id = b.booking_id
WHERE b.booking_id = 'BK99003';

-- Undo the test rows so the real data is unchanged
ROLLBACK;

SELECT COUNT(*) AS test_rows_left FROM bookings WHERE booking_id LIKE 'BK99%';

-- ------------------------------------------------------------
-- 9. Status of every constraint (all must be ENABLED and VALIDATED)
-- ------------------------------------------------------------
COLUMN constraint_name FORMAT A32
COLUMN table_name      FORMAT A14
COLUMN delete_rule     FORMAT A11
SELECT constraint_name, constraint_type, table_name, status, validated, delete_rule
FROM user_constraints
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS')
ORDER BY table_name, constraint_type, constraint_name;

SELECT constraint_type, COUNT(*) AS total,
       SUM(CASE WHEN status = 'ENABLED' AND validated = 'VALIDATED' THEN 1 ELSE 0 END) AS enabled_validated,
       SUM(CASE WHEN generated = 'GENERATED NAME' THEN 1 ELSE 0 END)                 AS system_named
FROM user_constraints
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS')
GROUP BY constraint_type
ORDER BY constraint_type;

SPOOL OFF
