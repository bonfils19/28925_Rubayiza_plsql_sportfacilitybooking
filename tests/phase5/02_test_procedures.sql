-- ============================================================
-- Script     : 02_test_procedures.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Tests the four procedures with normal, edge-case and invalid inputs, in the order a
-- customer uses them: register -> book -> cancel / reschedule.
-- Bookings are made for next week (TRUNC(SYSDATE + 7, 'IW') = Monday) so the test keeps
-- working on any run date. Everything is ROLLED BACK at the end.
-- Run from tests/phase5:  sqlplus /nolog @02_test_procedures.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SPOOL 02_test_procedures_output.txt
SHOW USER
SHOW CON_NAME
-- Phase VI rule: data can only change on a weekend day that is not a holiday. These tests
-- change data, so they run on a simulated open day (pkg_clock, owner only, this session only).
EXEC pkg_clock.set_test_date(pkg_clock.next_open_day)
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI') AS run_at,
       TO_CHAR(TRUNC(SYSDATE + 7, 'IW'), 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS test_monday
  FROM dual;

DECLARE
  v_mon      DATE := TRUNC(SYSDATE + 7, 'IW');   -- next Monday
  v_tue      DATE := TRUNC(SYSDATE + 7, 'IW') + 1;
  v_sat      DATE := TRUNC(SYSDATE + 7, 'IW') + 5;
  v_student  customers.customer_id%TYPE;
  v_new_cust customers.customer_id%TYPE;
  v_cust2    customers.customer_id%TYPE;
  v_txt      VARCHAR2(200);
  v_num      NUMBER;
  v_count_before NUMBER;
  v_count_after  NUMBER;

  -- bookings created by the tests
  v_b1 bookings.booking_id%TYPE;  v_b2 bookings.booking_id%TYPE;  v_b3 bookings.booking_id%TYPE;
  v_b4 bookings.booking_id%TYPE;  v_b5 bookings.booking_id%TYPE;  v_b6 bookings.booking_id%TYPE;
  v_b7 bookings.booking_id%TYPE;  v_b8 bookings.booking_id%TYPE;
  v_blk1 bookings.booking_id%TYPE; v_blk2 bookings.booking_id%TYPE;
  v_id     bookings.booking_id%TYPE;
  v_price  bookings.original_price%TYPE;
  v_refund payments.refund_amount%TYPE;
  v_date   bookings.booking_date%TYPE;
  v_hour   bookings.start_hour%TYPE;
  v_row    bookings%ROWTYPE;
  v_pay    payments%ROWTYPE;
BEGIN
  SELECT MIN(customer_id) INTO v_student FROM customers WHERE customer_type = 'Student';

  -- =================================================================
  pkg_test_util.start_section('prc_register_customer (IN x3, OUT customer_id)');
  prc_register_customer('Test Player One', '21-25', 'Individual', v_new_cust);
  SELECT customer_name INTO v_txt FROM customers WHERE customer_id = v_new_cust;
  pkg_test_util.check_text('P1-01', 'Normal: new Individual saved, OUT id = ' || v_new_cust, 'Test Player One', v_txt);
  pkg_test_util.check_text('P1-02', 'Normal: OUT id follows the CUnnnn format', 'Y',
                           CASE WHEN REGEXP_LIKE(v_new_cust, '^CU[0-9]{4,}$') THEN 'Y' ELSE 'N' END);
  prc_register_customer('   Ann Test   ', '16-20', 'Student', v_cust2);
  SELECT customer_name INTO v_txt FROM customers WHERE customer_id = v_cust2;
  pkg_test_util.check_text('P1-03', 'Edge: spaces around the name are trimmed', 'Ann Test', v_txt);
  BEGIN
    prc_register_customer('Bad Age', '15-18', 'Individual', v_txt);
    pkg_test_util.no_error('P1-04', 'Invalid: age group 15-18 not allowed', 'ORA-20010', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P1-04', 'Invalid: age group 15-18 not allowed', 'ORA-20010', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_register_customer('Bad Type', '21-25', 'VIP', v_txt);
    pkg_test_util.no_error('P1-05', 'Invalid: customer type VIP not allowed', 'ORA-20010', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P1-05', 'Invalid: customer type VIP not allowed', 'ORA-20010', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_register_customer('   ', '21-25', 'Individual', v_txt);
    pkg_test_util.no_error('P1-06', 'Invalid: blank name', 'ORA-20010', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P1-06', 'Invalid: blank name', 'ORA-20010', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_register_customer('No Age', NULL, 'Individual', v_txt);
    pkg_test_util.no_error('P1-07', 'Invalid: age group missing', 'ORA-20010', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P1-07', 'Invalid: age group missing', 'ORA-20010', SQLCODE, SQLERRM);
  END;

  -- =================================================================
  pkg_test_util.start_section('prc_create_booking (IN ..., OUT booking_id, OUT price_charged)');
  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C05', p_booking_date => v_mon, p_start_hour => 18,
                     p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                     p_booking_id => v_b1, p_price_charged => v_price);
  pkg_test_util.check_num('P2-01', 'Normal: C05 Mon 18:00 1h, no discount -> charged', 26, v_price);
  SELECT * INTO v_row FROM bookings WHERE booking_id = v_b1;
  SELECT * INTO v_pay FROM payments WHERE booking_id = v_b1;
  pkg_test_util.check_text('P2-02', 'Normal: booking ' || v_b1 || ' saved as Booked / PEAK',
                           'Booked/PEAK', v_row.status || '/' || v_row.tier_id);
  pkg_test_util.check_text('P2-03', 'Normal: payment row saved with it', 'Card/Paid', v_pay.payment_method || '/' || v_pay.payment_status);

  prc_create_booking(p_customer_id => v_new_cust, p_court_id => 'C03', p_booking_date => v_mon, p_start_hour => 18,
                     p_hours_booked => 1, p_players => 4, p_payment_method => 'Mobile Money',
                     p_promo_code => 'WELCOME10', p_booking_id => v_b2, p_price_charged => v_price);
  pkg_test_util.check_num('P2-04', 'Normal: new customer first booking + WELCOME10 (39 - 3.90)', 35.1, v_price);

  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C08', p_booking_date => v_mon, p_start_hour => 7,
                     p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                     p_plan_id => 'P02', p_booking_id => v_b3, p_price_charged => v_price);
  pkg_test_util.check_num('P2-05', 'Normal: Monthly Basic, off-peak C08 (12 - 1.20)', 10.8, v_price);

  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C01', p_booking_date => v_sat, p_start_hour => 10,
                     p_hours_booked => 2, p_players => 10, p_payment_method => 'Card',
                     p_plan_id => 'P04', p_booking_id => v_b4, p_price_charged => v_price);
  SELECT * INTO v_pay FROM payments WHERE booking_id = v_b4;
  pkg_test_util.check_text('P2-06', 'Normal: 10-Hour Pack -> charged 0, paid by package credit',
                           '0/Package Credit', v_price || '/' || v_pay.payment_method);

  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C10', p_booking_date => v_mon, p_start_hour => 19,
                     p_hours_booked => 2, p_players => 10, p_payment_method => 'Card',
                     p_promo_code => 'TEAMNIGHT10', p_booking_id => v_b5, p_price_charged => v_price);
  pkg_test_util.check_num('P2-07', 'Normal: TEAMNIGHT10, 2h, 10 players (65 - 6.50)', 58.5, v_price);

  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C09', p_booking_date => v_mon, p_start_hour => 9,
                     p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                     p_promo_code => 'offpeak5', p_booking_id => v_b8, p_price_charged => v_price);
  pkg_test_util.check_num('P2-08', 'Normal: OFFPEAK5 typed in lower case (12 - 0.60)', 11.4, v_price);

  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C06', p_booking_date => v_mon, p_start_hour => 20,
                     p_hours_booked => 2, p_players => 4, p_payment_method => 'Digital Wallet',
                     p_booked_via => 'Web', p_booking_id => v_b6, p_price_charged => v_price);
  pkg_test_util.check_num('P2-09', 'Edge: last possible slot 20:00-22:00', 52, v_price);

  prc_create_booking(p_customer_id => v_student, p_court_id => 'C07', p_booking_date => v_mon, p_start_hour => 8,
                     p_hours_booked => 1, p_players => 30, p_payment_method => 'Card',
                     p_plan_id => 'P05', p_booking_id => v_b7, p_price_charged => v_price);
  pkg_test_util.check_num('P2-10', 'Edge: Student Monthly for a Student, 30 players (17.60-2.64)', 14.96, v_price);

  BEGIN
    prc_create_booking(p_customer_id => v_new_cust, p_court_id => 'C05', p_booking_date => v_mon, p_start_hour => 18,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-11', 'Invalid: same court and hour as P2-01', 'ORA-20005', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-11', 'Invalid: same court and hour as P2-01', 'ORA-20005', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => v_new_cust, p_court_id => 'C10', p_booking_date => v_mon, p_start_hour => 20,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-12', 'Invalid: 20:00 overlaps the 19:00-21:00 booking on C10', 'ORA-20005', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-12', 'Invalid: 20:00 overlaps the 19:00-21:00 booking on C10', 'ORA-20005', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => TRUNC(SYSDATE) - 1, p_start_hour => 10,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-13', 'Invalid: date yesterday', 'ORA-20002', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-13', 'Invalid: date yesterday', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 5,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-14', 'Invalid: 05:00 before opening', 'ORA-20002', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-14', 'Invalid: 05:00 before opening', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU9999', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 10,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-15', 'Invalid: customer CU9999 does not exist', 'ORA-20004', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-15', 'Invalid: customer CU9999 does not exist', 'ORA-20004', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C99', p_booking_date => v_mon, p_start_hour => 10,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-16', 'Invalid: court C99 does not exist', 'ORA-20003', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-16', 'Invalid: court C99 does not exist', 'ORA-20003', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 10,
                       p_hours_booked => 3, p_players => 2, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-17', 'Invalid: 3 hours', 'ORA-20006', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-17', 'Invalid: 3 hours', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 10,
                       p_hours_booked => 1, p_players => 31, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-18', 'Invalid: 31 players (max 30)', 'ORA-20006', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-18', 'Invalid: 31 players (max 30)', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 10,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_promo_code => 'WELCOME10', p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-19', 'Invalid: WELCOME10 for a customer who already booked', 'ORA-20009', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-19', 'Invalid: WELCOME10 for a customer who already booked', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 18,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_promo_code => 'OFFPEAK5', p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-20', 'Invalid: OFFPEAK5 on a peak session', 'ORA-20009', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-20', 'Invalid: OFFPEAK5 on a peak session', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 12,
                       p_hours_booked => 2, p_players => 7, p_payment_method => 'Card',
                       p_promo_code => 'TEAMNIGHT10', p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-21', 'Edge/invalid: TEAMNIGHT10 with 7 players (min 8)', 'ORA-20009', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-21', 'Edge/invalid: TEAMNIGHT10 with 7 players (min 8)', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 12,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_plan_id => 'P02', p_promo_code => 'OFFPEAK5', p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-22', 'Invalid: plan and promo code together', 'ORA-20009', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-22', 'Invalid: plan and promo code together', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 12,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                       p_plan_id => 'P05', p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-23', 'Invalid: Student Monthly for an Individual customer', 'ORA-20009', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-23', 'Invalid: Student Monthly for an Individual customer', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 12,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Package Credit',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-24', 'Invalid: Package Credit payment without a package', 'ORA-20009', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-24', 'Invalid: Package Credit payment without a package', 'ORA-20009', SQLCODE, SQLERRM);
  END;

  -- Part-way failure: the booking INSERT succeeds, then the payment INSERT breaks the
  -- payment-method check constraint. The savepoint must undo the booking too.
  SELECT COUNT(*) INTO v_count_before FROM bookings;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C02', p_booking_date => v_mon, p_start_hour => 12,
                       p_hours_booked => 1, p_players => 2, p_payment_method => 'Cash',
                       p_booking_id => v_id, p_price_charged => v_price);
    pkg_test_util.no_error('P2-25', 'Invalid: payment method Cash (fails AFTER booking insert)', 'ORA-20006', v_id);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P2-25', 'Invalid: payment method Cash (fails AFTER booking insert)', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  SELECT COUNT(*) INTO v_count_after FROM bookings;
  pkg_test_util.check_num('P2-26', 'Rollback: bookings count unchanged after P2-25', v_count_before, v_count_after);
  pkg_test_util.check_text('P2-27', 'Rollback: C02 Mon 12:00 is still free', 'Y', fn_is_slot_available('C02', v_mon, 12, 1));

  -- =================================================================
  pkg_test_util.start_section('prc_cancel_booking (IN id, IN reason, OUT refund, IN cancel time)');
  prc_cancel_booking(v_b1, 'Schedule conflict', v_refund, v_mon + 18/24 - 2);
  SELECT * INTO v_row FROM bookings WHERE booking_id = v_b1;
  SELECT * INTO v_pay FROM payments WHERE booking_id = v_b1;
  pkg_test_util.check_num('P3-01', 'Normal: cancelled 48 h before -> full refund', 26, v_refund);
  pkg_test_util.check_text('P3-02', 'Normal: booking + payment updated together',
                           'Cancelled/Refunded/26', v_row.status || '/' || v_pay.payment_status || '/' || v_pay.refund_amount);
  prc_cancel_booking(v_b2, 'Weather', v_refund, v_mon + 18/24 - 3/24);
  SELECT payment_status INTO v_txt FROM payments WHERE booking_id = v_b2;
  pkg_test_util.check_text('P3-03', 'Normal: 3 h before -> half of 35.10', '17.55/Partially Refunded', v_refund || '/' || v_txt);
  prc_cancel_booking(v_b3, 'Injury/illness', v_refund, v_mon + 7/24 - 2/24);
  pkg_test_util.check_num('P3-04', 'Edge: exactly 2 h before -> half of 10.80', 5.4, v_refund);
  prc_cancel_booking(v_b6, 'Other', v_refund, v_mon + 20/24 - 1/24);
  SELECT payment_status INTO v_txt FROM payments WHERE booking_id = v_b6;
  pkg_test_util.check_text('P3-05', 'Edge: 1 h before -> no refund, stays Paid', '0/Paid', v_refund || '/' || v_txt);
  prc_cancel_booking(v_b4, 'Team unavailable', v_refund, v_sat + 10/24 - 2);
  SELECT payment_status INTO v_txt FROM payments WHERE booking_id = v_b4;
  pkg_test_util.check_text('P3-06', 'Edge: package credit booking -> 0, Package Credit', '0/Package Credit', v_refund || '/' || v_txt);
  BEGIN
    prc_cancel_booking(v_b1, 'Again', v_refund, v_mon);
    pkg_test_util.no_error('P3-07', 'Invalid: cancel the same booking twice', 'ORA-20008', v_refund);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P3-07', 'Invalid: cancel the same booking twice', 'ORA-20008', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_cancel_booking(v_b5, 'Too late', v_refund, v_mon + 19/24 + 1/1440);
    pkg_test_util.no_error('P3-08', 'Invalid: cancel 1 minute after the start', 'ORA-20008', v_refund);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P3-08', 'Invalid: cancel 1 minute after the start', 'ORA-20008', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_cancel_booking('BK00001', 'Old booking', v_refund);
    pkg_test_util.no_error('P3-09', 'Invalid: BK00001 is already Completed', 'ORA-20008', v_refund);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P3-09', 'Invalid: BK00001 is already Completed', 'ORA-20008', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_cancel_booking('BK99999', 'Missing', v_refund);
    pkg_test_util.no_error('P3-10', 'Invalid: booking BK99999 does not exist', 'ORA-20007', v_refund);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P3-10', 'Invalid: booking BK99999 does not exist', 'ORA-20007', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_cancel_booking(v_b5, '  ', v_refund, v_mon);
    pkg_test_util.no_error('P3-11', 'Invalid: blank reason', 'ORA-20006', v_refund);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P3-11', 'Invalid: blank reason', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_cancel_booking(v_b5, RPAD('Long reason ', 50, 'x'), v_refund, v_mon);
    pkg_test_util.no_error('P3-12', 'Invalid: reason of 50 characters (max 40)', 'ORA-20006', v_refund);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P3-12', 'Invalid: reason of 50 characters (max 40)', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  SELECT status INTO v_txt FROM bookings WHERE booking_id = v_b5;
  pkg_test_util.check_text('P3-13', 'Rollback: failed cancellations left ' || v_b5 || ' Booked', 'Booked', v_txt);

  -- =================================================================
  pkg_test_util.start_section('prc_reschedule_booking (IN id, IN OUT date, IN OUT hour)');
  -- Blockers on C10 Tuesday: 17:00-18:00 and 20:00-21:00
  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C10', p_booking_date => v_tue, p_start_hour => 17,
                     p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                     p_booking_id => v_blk1, p_price_charged => v_price);
  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C10', p_booking_date => v_tue, p_start_hour => 20,
                     p_hours_booked => 1, p_players => 2, p_payment_method => 'Card',
                     p_booking_id => v_blk2, p_price_charged => v_price);

  v_date := v_tue; v_hour := 12;
  prc_reschedule_booking(v_b7, v_date, v_hour);
  SELECT * INTO v_row FROM bookings WHERE booking_id = v_b7;
  pkg_test_util.check_text('P4-01', 'Normal: C07 Mon 08:00 -> Tue 12:00 (slot free)', 'Tue 12', TO_CHAR(v_date, 'Dy', 'NLS_DATE_LANGUAGE=ENGLISH') || ' ' || v_hour);
  pkg_test_util.check_text('P4-02', 'Normal: re-priced NORMAL 22.00, student 15% = 3.30',
                           'NORMAL/22/3.3', v_row.tier_id || '/' || v_row.original_price || '/' || v_row.discount_amount);

  v_date := v_tue; v_hour := 17;
  prc_reschedule_booking(v_b5, v_date, v_hour);
  pkg_test_util.check_num('P4-03', 'Normal: C10 2h asks 17:00 (taken) -> IN OUT returns 18', 18, v_hour);

  v_date := v_tue; v_hour := 18;
  prc_reschedule_booking(v_b5, v_date, v_hour);
  pkg_test_util.check_num('P4-04', 'Edge: move to the slot it already holds -> stays 18', 18, v_hour);

  BEGIN
    v_date := v_tue; v_hour := 20;
    prc_reschedule_booking(v_b5, v_date, v_hour);
    pkg_test_util.no_error('P4-05', 'Edge: 2h from 20:00 but 20:00 is taken -> no slot', 'ORA-20011', v_hour);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P4-05', 'Edge: 2h from 20:00 but 20:00 is taken -> no slot', 'ORA-20011', SQLCODE, SQLERRM);
  END;
  SELECT start_hour INTO v_num FROM bookings WHERE booking_id = v_b5;
  pkg_test_util.check_num('P4-06', 'Rollback: after P4-05 the booking is still at 18:00', 18, v_num);
  BEGIN
    v_date := TRUNC(SYSDATE) - 1; v_hour := 12;
    prc_reschedule_booking(v_b5, v_date, v_hour);
    pkg_test_util.no_error('P4-07', 'Invalid: new date yesterday', 'ORA-20002', v_hour);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P4-07', 'Invalid: new date yesterday', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_date := v_tue; v_hour := 23;
    prc_reschedule_booking(v_b5, v_date, v_hour);
    pkg_test_util.no_error('P4-08', 'Invalid: new hour 23:00', 'ORA-20002', v_hour);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P4-08', 'Invalid: new hour 23:00', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_date := v_tue; v_hour := 12;
    prc_reschedule_booking(v_b1, v_date, v_hour);
    pkg_test_util.no_error('P4-09', 'Invalid: move a Cancelled booking', 'ORA-20008', v_hour);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P4-09', 'Invalid: move a Cancelled booking', 'ORA-20008', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_date := v_tue; v_hour := 12;
    prc_reschedule_booking('BK99999', v_date, v_hour);
    pkg_test_util.no_error('P4-10', 'Invalid: booking BK99999 does not exist', 'ORA-20007', v_hour);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('P4-10', 'Invalid: booking BK99999 does not exist', 'ORA-20007', SQLCODE, SQLERRM);
  END;

  ROLLBACK;   -- undo every test row
  pkg_test_util.summary;
END;
/

PROMPT Test rows left behind (expected 0 bookings after 2026-11-30 and 0 test customers):
SELECT (SELECT COUNT(*) FROM bookings  WHERE booking_date > DATE '2026-11-30') AS future_bookings,
       (SELECT COUNT(*) FROM customers WHERE customer_name IN ('Test Player One', 'Ann Test')) AS test_customers,
       (SELECT COUNT(*) FROM bookings)  AS bookings_total,
       (SELECT COUNT(*) FROM payments)  AS payments_total,
       (SELECT COUNT(*) FROM customers) AS customers_total
  FROM dual;

SPOOL OFF
EXIT
