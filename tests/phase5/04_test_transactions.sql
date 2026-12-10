-- ============================================================
-- Script     : 04_test_transactions.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Proves the transaction design:
--   T1  a procedure that fails PART-WAY leaves no trace (its own SAVEPOINT)
--   T2  a failed call does NOT undo earlier successful work in the same transaction
--   T3  the procedures do not COMMIT: another transaction cannot see the new row
--   T4  the caller's ROLLBACK removes it
--   T5  the caller groups "register customer + first booking" into one unit with its
--       own SAVEPOINT; if the booking fails, the customer is undone as well
--   T6  the caller's COMMIT makes the work permanent (then the test row is deleted
--       and committed again, so the data ends exactly as it started)
-- committed_rows() runs as an AUTONOMOUS TRANSACTION, so it only sees COMMITTED data,
-- exactly like another user would.
-- Run from tests/phase5:  sqlplus /nolog @04_test_transactions.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SPOOL 04_test_transactions_output.txt
SHOW USER
SHOW CON_NAME
-- Phase VI rule: data can only change on a weekend day that is not a holiday. These tests
-- change data, so they run on a simulated open day (pkg_clock, owner only, this session only).
EXEC pkg_clock.set_test_date(pkg_clock.next_open_day)

PROMPT Row counts BEFORE the test:
SELECT (SELECT COUNT(*) FROM bookings) AS bookings, (SELECT COUNT(*) FROM payments) AS payments,
       (SELECT COUNT(*) FROM customers) AS customers FROM dual;

DECLARE
  v_mon      DATE := TRUNC(SYSDATE + 7, 'IW');
  v_a        bookings.booking_id%TYPE;
  v_b        bookings.booking_id%TYPE;
  v_cust     customers.customer_id%TYPE;
  v_price    bookings.original_price%TYPE;
  v_bk_before NUMBER;  v_pay_before NUMBER;  v_cu_before NUMBER;
  v_bk_after  NUMBER;  v_pay_after  NUMBER;  v_cu_after  NUMBER;

  -- Counts rows of one booking in a SEPARATE transaction: sees committed data only.
  FUNCTION committed_rows (p_booking_id VARCHAR2) RETURN NUMBER IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_n NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_n FROM bookings WHERE booking_id = p_booking_id;
    COMMIT;
    RETURN v_n;
  END committed_rows;

  FUNCTION own_rows (p_booking_id VARCHAR2) RETURN NUMBER IS
    v_n NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_n FROM bookings WHERE booking_id = p_booking_id;
    RETURN v_n;
  END own_rows;
BEGIN
  pkg_test_util.start_section('Transactions: SAVEPOINT, ROLLBACK, COMMIT');

  -- T1 + T2 ---------------------------------------------------------
  SELECT COUNT(*) INTO v_bk_before FROM bookings;
  SELECT COUNT(*) INTO v_pay_before FROM payments;

  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 13,
                     p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                     p_booking_id => v_a, p_price_charged => v_price);          -- succeeds
  BEGIN
    -- Booking row is inserted, then the payment INSERT fails (Cash breaks a check constraint).
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 15,
                       p_hours_booked => 1, p_players => 4, p_payment_method => 'Cash',
                       p_booking_id => v_b, p_price_charged => v_price);
    pkg_test_util.no_error('T1-01', 'Second booking with payment method Cash must fail', 'ORA-20006', v_b);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('T1-01', 'Second booking with payment method Cash must fail', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  SELECT COUNT(*) INTO v_bk_after FROM bookings;
  SELECT COUNT(*) INTO v_pay_after FROM payments;
  pkg_test_util.check_num('T1-02', 'Part-way failure: only the FIRST booking was added (+1)', v_bk_before + 1, v_bk_after);
  pkg_test_util.check_num('T1-03', 'Part-way failure: only ONE payment was added (+1)', v_pay_before + 1, v_pay_after);
  pkg_test_util.check_text('T1-04', 'Part-way failure: C02 15:00 is still free', 'Y', fn_is_slot_available('C02', v_mon, 15, 1));
  pkg_test_util.check_num('T2-01', 'Earlier success kept: ' || v_a || ' still visible here', 1, own_rows(v_a));

  -- T3 + T4 ---------------------------------------------------------
  pkg_test_util.check_num('T3-01', 'No COMMIT inside procedure: other transaction sees 0', 0, committed_rows(v_a));
  ROLLBACK;
  pkg_test_util.check_num('T4-01', 'Caller ROLLBACK: ' || v_a || ' is gone', 0, own_rows(v_a));
  SELECT COUNT(*) INTO v_bk_after FROM bookings;
  pkg_test_util.check_num('T4-02', 'Caller ROLLBACK: bookings back to the starting count', v_bk_before, v_bk_after);

  -- T5 --------------------------------------------------------------
  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 18,
                     p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                     p_booking_id => v_a, p_price_charged => v_price);          -- occupies C02 18:00
  SELECT COUNT(*) INTO v_cu_before FROM customers;
  SAVEPOINT sp_signup;
  BEGIN
    prc_register_customer('Walk-in Tester', '26-35', 'Individual', v_cust);
    prc_create_booking(p_customer_id => v_cust, p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 18,
                       p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                       p_booking_id => v_b, p_price_charged => v_price);        -- slot taken -> fails
    pkg_test_util.no_error('T5-01', 'Sign-up unit: booking a taken slot must fail', 'ORA-20005', v_b);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('T5-01', 'Sign-up unit: booking a taken slot must fail', 'ORA-20005', SQLCODE, SQLERRM);
    ROLLBACK TO sp_signup;   -- caller undoes the whole unit: the new customer too
  END;
  SELECT COUNT(*) INTO v_cu_after FROM customers;
  pkg_test_util.check_num('T5-02', 'Sign-up unit: new customer ' || v_cust || ' undone too', v_cu_before, v_cu_after);
  pkg_test_util.check_num('T5-03', 'Sign-up unit: work before the savepoint is kept', 1, own_rows(v_a));

  -- T6 --------------------------------------------------------------
  COMMIT;
  pkg_test_util.check_num('T6-01', 'Caller COMMIT: other transaction now sees ' || v_a, 1, committed_rows(v_a));
  DELETE FROM bookings WHERE booking_id = v_a;   -- payment goes with it (ON DELETE CASCADE)
  COMMIT;
  pkg_test_util.check_num('T6-02', 'Clean-up committed: ' || v_a || ' removed for everyone', 0, committed_rows(v_a));

  pkg_test_util.summary;
END;
/

PROMPT Row counts AFTER the test (must equal the counts BEFORE):
SELECT (SELECT COUNT(*) FROM bookings) AS bookings, (SELECT COUNT(*) FROM payments) AS payments,
       (SELECT COUNT(*) FROM customers) AS customers FROM dual;

SPOOL OFF
EXIT
