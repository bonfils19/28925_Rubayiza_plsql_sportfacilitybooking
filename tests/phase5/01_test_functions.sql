-- ============================================================
-- Script     : 01_test_functions.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Tests all six functions with normal, edge-case and invalid inputs.
-- Test bookings are inserted for "next Monday" (TRUNC(SYSDATE + 7, 'IW')) so the script
-- keeps working on any run date, and everything is ROLLED BACK at the end.
-- Run from tests/phase5:  sqlplus /nolog @01_test_functions.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SPOOL 01_test_functions_output.txt
SHOW USER
SHOW CON_NAME
-- Phase VI rule: data can only change on a weekend day that is not a holiday. These tests
-- change data, so they run on a simulated open day (pkg_clock, owner only, this session only).
EXEC pkg_clock.set_test_date(pkg_clock.next_open_day)
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI') AS run_at,
       TO_CHAR(TRUNC(SYSDATE + 7, 'IW'), 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS test_monday
  FROM dual;

DECLARE
  v_mon   DATE := TRUNC(SYSDATE + 7, 'IW');   -- a Monday in the future
  v_sat   DATE := TRUNC(SYSDATE + 7, 'IW') + 5;
  v_start DATE := TRUNC(SYSDATE + 7, 'IW') + 18 / 24;  -- start of test booking BKTEST1
  v_num   NUMBER;
  v_txt   VARCHAR2(100);
BEGIN
  -- Two test bookings: BKTEST1 = C01 Monday 18:00-20:00, charged 52
  --                    BKTEST2 = C02 Monday 18:00-20:00, paid with package credit
  INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id, players,
                        status, tier_id, original_price, discount_category, plan_id, discount_amount)
  VALUES ('BKTEST1', v_mon, 18, 2, 'C01', 'CU0016', 4, 'Booked', 'PEAK', 52, 'None', NULL, 0);
  INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id, players,
                        status, tier_id, original_price, discount_category, plan_id, discount_amount)
  VALUES ('BKTEST2', v_mon, 18, 2, 'C02', 'CU0016', 4, 'Booked', 'PEAK', 104, 'Package Credit', 'P04', 104);

  -- ---------------------------------------------------------------
  pkg_test_util.start_section('fn_get_setting (lookup)');
  pkg_test_util.check_num('F1-01', 'Normal: OPEN_HOUR', 6, fn_get_setting('OPEN_HOUR'));
  pkg_test_util.check_num('F1-02', 'Normal: HALF_REFUND_PCT', 0.5, fn_get_setting('HALF_REFUND_PCT'));
  pkg_test_util.check_num('F1-03', 'Edge: lower case key with spaces " close_hour "', 22, fn_get_setting(' close_hour '));
  BEGIN
    v_num := fn_get_setting('NOT_A_SETTING');
    pkg_test_util.no_error('F1-04', 'Invalid: unknown key', 'ORA-20001', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F1-04', 'Invalid: unknown key', 'ORA-20001', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_get_setting(NULL);
    pkg_test_util.no_error('F1-05', 'Invalid: NULL key', 'ORA-20006', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F1-05', 'Invalid: NULL key', 'ORA-20006', SQLCODE, SQLERRM);
  END;

  -- ---------------------------------------------------------------
  pkg_test_util.start_section('fn_get_price_tier (lookup)');
  pkg_test_util.check_text('F2-01', 'Normal: Monday 07:00',                        'OFFPEAK', fn_get_price_tier(v_mon, 7));
  pkg_test_util.check_text('F2-02', 'Normal: Monday 13:00',                        'NORMAL',  fn_get_price_tier(v_mon, 13));
  pkg_test_util.check_text('F2-03', 'Normal: Monday 19:00',                        'PEAK',    fn_get_price_tier(v_mon, 19));
  pkg_test_util.check_text('F2-04', 'Normal: Saturday 12:00',                      'PEAK',    fn_get_price_tier(v_sat, 12));
  pkg_test_util.check_text('F2-05', 'Edge: Monday 06:00 (opening hour)',           'OFFPEAK', fn_get_price_tier(v_mon, 6));
  pkg_test_util.check_text('F2-06', 'Edge: Monday 10:00 (last off-peak hour)',     'OFFPEAK', fn_get_price_tier(v_mon, 10));
  pkg_test_util.check_text('F2-07', 'Edge: Monday 11:00 (first normal hour)',      'NORMAL',  fn_get_price_tier(v_mon, 11));
  pkg_test_util.check_text('F2-08', 'Edge: Monday 16:00 (last normal hour)',       'NORMAL',  fn_get_price_tier(v_mon, 16));
  pkg_test_util.check_text('F2-09', 'Edge: Monday 17:00 (first peak hour)',        'PEAK',    fn_get_price_tier(v_mon, 17));
  pkg_test_util.check_text('F2-10', 'Edge: Monday 21:00 (last start hour)',        'PEAK',    fn_get_price_tier(v_mon, 21));
  pkg_test_util.check_text('F2-11', 'Edge: Saturday 08:00 (before weekend peak)',  'NORMAL',  fn_get_price_tier(v_sat, 8));
  pkg_test_util.check_text('F2-12', 'Edge: Saturday 09:00 (weekend peak starts)',  'PEAK',    fn_get_price_tier(v_sat, 9));
  pkg_test_util.check_text('F2-13', 'Edge: Saturday 17:00 (last weekend peak)',    'PEAK',    fn_get_price_tier(v_sat, 17));
  pkg_test_util.check_text('F2-14', 'Edge: Saturday 18:00 (weekend normal again)', 'NORMAL',  fn_get_price_tier(v_sat, 18));
  SELECT COUNT(*) INTO v_num FROM bookings
   WHERE booking_id NOT LIKE 'BKTEST%' AND fn_get_price_tier(booking_date, start_hour) <> tier_id;
  pkg_test_util.check_num('F2-15', 'Normal: all 4,820 loaded bookings get their stored tier (mismatches)', 0, v_num);
  BEGIN
    v_txt := fn_get_price_tier(v_mon, 5);
    pkg_test_util.no_error('F2-16', 'Invalid: 05:00 is before opening', 'ORA-20002', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F2-16', 'Invalid: 05:00 is before opening', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_txt := fn_get_price_tier(v_mon, 22);
    pkg_test_util.no_error('F2-17', 'Invalid: 22:00 is closing time', 'ORA-20002', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F2-17', 'Invalid: 22:00 is closing time', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_txt := fn_get_price_tier(NULL, 10);
    pkg_test_util.no_error('F2-18', 'Invalid: no date', 'ORA-20002', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F2-18', 'Invalid: no date', 'ORA-20002', SQLCODE, SQLERRM);
  END;

  -- ---------------------------------------------------------------
  pkg_test_util.start_section('fn_calc_booking_price (calculation)');
  pkg_test_util.check_num('F3-01', 'Normal: C05 tennis 20 x 1h x PEAK 1.30',        26,   fn_calc_booking_price('C05', 1, 'PEAK'));
  pkg_test_util.check_num('F3-02', 'Normal: C01 football 40 x 2h x NORMAL 1.00',    80,   fn_calc_booking_price('C01', 2, 'NORMAL'));
  pkg_test_util.check_num('F3-03', 'Normal: C08 badminton 15 x 1h x OFFPEAK 0.80',  12,   fn_calc_booking_price('C08', 1, 'OFFPEAK'));
  pkg_test_util.check_num('F3-04', 'Edge: C07 rate 22 x 1h x 1.30 (decimal result)', 28.6, fn_calc_booking_price('C07', 1, 'PEAK'));
  pkg_test_util.check_num('F3-05', 'Edge: 2 hours = maximum allowed',               65,   fn_calc_booking_price('C10', 2, 'PEAK'));
  SELECT COUNT(*) INTO v_num FROM bookings
   WHERE booking_id NOT LIKE 'BKTEST%'
     AND fn_calc_booking_price(court_id, hours_booked, tier_id) <> original_price;
  pkg_test_util.check_num('F3-06', 'Normal: all loaded bookings, stored vs calculated (mismatches)', 0, v_num);
  BEGIN
    v_num := fn_calc_booking_price('C01', 3, 'PEAK');
    pkg_test_util.no_error('F3-07', 'Invalid: 3 hours (max is 2)', 'ORA-20006', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F3-07', 'Invalid: 3 hours (max is 2)', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_calc_booking_price('C01', 0, 'PEAK');
    pkg_test_util.no_error('F3-08', 'Invalid: 0 hours', 'ORA-20006', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F3-08', 'Invalid: 0 hours', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_calc_booking_price('C99', 1, 'PEAK');
    pkg_test_util.no_error('F3-09', 'Invalid: court C99 does not exist', 'ORA-20003', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F3-09', 'Invalid: court C99 does not exist', 'ORA-20003', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_calc_booking_price('C01', 1, 'XMAS');
    pkg_test_util.no_error('F3-10', 'Invalid: price tier XMAS does not exist', 'ORA-20006', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F3-10', 'Invalid: price tier XMAS does not exist', 'ORA-20006', SQLCODE, SQLERRM);
  END;

  -- ---------------------------------------------------------------
  pkg_test_util.start_section('fn_calc_discount (calculation)');
  pkg_test_util.check_num('F4-01', 'Normal: no discount',                          0,    fn_calc_discount(100, 'None'));
  pkg_test_util.check_num('F4-02', 'Normal: promo WELCOME10 on 26.00',             2.6,  fn_calc_discount(26, 'Promo', NULL, 'WELCOME10'));
  pkg_test_util.check_num('F4-03', 'Normal: Monthly Basic P02 10% on 15.00',       1.5,  fn_calc_discount(15, 'Membership', 'P02'));
  pkg_test_util.check_num('F4-04', 'Normal: Student Monthly P05 15% on 28.60',     4.29, fn_calc_discount(28.6, 'Membership', 'P05'));
  pkg_test_util.check_num('F4-05', 'Normal: package credit covers the whole 78.00', 78,  fn_calc_discount(78, 'Package Credit', 'P04'));
  pkg_test_util.check_num('F4-06', 'Edge: price 0.00 with Premium 20%',            0,    fn_calc_discount(0, 'Membership', 'P03'));
  pkg_test_util.check_num('F4-07', 'Edge: promo typed in lower case "offpeak5"',   0.6,  fn_calc_discount(12, 'Promo', NULL, 'offpeak5'));
  BEGIN
    v_num := fn_calc_discount(50, 'Membership', 'P04');
    pkg_test_util.no_error('F4-08', 'Invalid: package plan P04 used as membership', 'ORA-20009', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F4-08', 'Invalid: package plan P04 used as membership', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_calc_discount(50, 'Promo', NULL, 'FREE50');
    pkg_test_util.no_error('F4-09', 'Invalid: promo FREE50 does not exist', 'ORA-20009', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F4-09', 'Invalid: promo FREE50 does not exist', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_calc_discount(50, 'Coupon');
    pkg_test_util.no_error('F4-10', 'Invalid: category Coupon is not known', 'ORA-20009', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F4-10', 'Invalid: category Coupon is not known', 'ORA-20009', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := fn_calc_discount(-5, 'None');
    pkg_test_util.no_error('F4-11', 'Invalid: negative price', 'ORA-20006', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F4-11', 'Invalid: negative price', 'ORA-20006', SQLCODE, SQLERRM);
  END;

  -- ---------------------------------------------------------------
  pkg_test_util.start_section('fn_calc_refund (calculation) - BKTEST1 starts Monday 18:00, charged 52.00');
  pkg_test_util.check_num('F5-01', 'Normal: cancelled 48 h before -> full',        52, fn_calc_refund('BKTEST1', v_start - 2));
  pkg_test_util.check_num('F5-02', 'Normal: cancelled 6 h before -> half',         26, fn_calc_refund('BKTEST1', v_start - 6/24));
  pkg_test_util.check_num('F5-03', 'Edge: exactly 24 h before -> full',            52, fn_calc_refund('BKTEST1', v_start - 1));
  pkg_test_util.check_num('F5-04', 'Edge: 23 h 59 min before -> half',             26, fn_calc_refund('BKTEST1', v_start - 1 + 1/1440));
  pkg_test_util.check_num('F5-05', 'Edge: exactly 2 h before -> half',             26, fn_calc_refund('BKTEST1', v_start - 2/24));
  pkg_test_util.check_num('F5-06', 'Edge: 1 h 59 min before -> nothing',           0,  fn_calc_refund('BKTEST1', v_start - 2/24 + 1/1440));
  pkg_test_util.check_num('F5-07', 'Edge: after the start -> nothing',             0,  fn_calc_refund('BKTEST1', v_start + 1/24));
  pkg_test_util.check_num('F5-08', 'Edge: package credit booking (charged 0)',     0,  fn_calc_refund('BKTEST2', v_start - 2));
  BEGIN
    v_num := fn_calc_refund('BK99999', SYSDATE);
    pkg_test_util.no_error('F5-09', 'Invalid: booking BK99999 does not exist', 'ORA-20007', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F5-09', 'Invalid: booking BK99999 does not exist', 'ORA-20007', SQLCODE, SQLERRM);
  END;

  -- ---------------------------------------------------------------
  pkg_test_util.start_section('fn_is_slot_available (validation) - BKTEST1 holds C01 Monday 18:00-20:00');
  pkg_test_util.check_text('F6-01', 'Normal: C01 Monday 13:00 1h is free',                 'Y', fn_is_slot_available('C01', v_mon, 13, 1));
  pkg_test_util.check_text('F6-02', 'Normal: C01 Monday 18:00 1h, same start',              'N', fn_is_slot_available('C01', v_mon, 18, 1));
  pkg_test_util.check_text('F6-03', 'Edge: 19:00 is inside the 2-hour booking',             'N', fn_is_slot_available('C01', v_mon, 19, 1));
  pkg_test_util.check_text('F6-04', 'Edge: 17:00 for 2h runs into 18:00',                   'N', fn_is_slot_available('C01', v_mon, 17, 2));
  pkg_test_util.check_text('F6-05', 'Edge: 16:00 for 2h ends exactly at 18:00',             'Y', fn_is_slot_available('C01', v_mon, 16, 2));
  pkg_test_util.check_text('F6-06', 'Edge: 20:00 for 2h starts at end, ends at closing',    'Y', fn_is_slot_available('C01', v_mon, 20, 2));
  pkg_test_util.check_text('F6-07', 'Edge: ignore BKTEST1 itself (used when rescheduling)', 'Y', fn_is_slot_available('C01', v_mon, 18, 2, 'BKTEST1'));
  UPDATE bookings SET status = 'Cancelled', cancel_reason = 'Test' WHERE booking_id = 'BKTEST1';
  pkg_test_util.check_text('F6-08', 'Edge: a cancelled booking does not block the court',   'Y', fn_is_slot_available('C01', v_mon, 18, 2));
  BEGIN
    v_txt := fn_is_slot_available('C01', v_mon, 21, 2);
    pkg_test_util.no_error('F6-09', 'Invalid: 21:00 for 2h ends after closing', 'ORA-20002', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F6-09', 'Invalid: 21:00 for 2h ends after closing', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_txt := fn_is_slot_available('C01', v_mon, 10, 3);
    pkg_test_util.no_error('F6-10', 'Invalid: 3 hours', 'ORA-20006', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F6-10', 'Invalid: 3 hours', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_txt := fn_is_slot_available('C99', v_mon, 10, 1);
    pkg_test_util.no_error('F6-11', 'Invalid: court C99 does not exist', 'ORA-20003', v_txt);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('F6-11', 'Invalid: court C99 does not exist', 'ORA-20003', SQLCODE, SQLERRM);
  END;

  ROLLBACK;   -- remove BKTEST1 / BKTEST2
  pkg_test_util.summary;
END;
/

PROMPT Functions used directly inside SQL (first 5 loaded bookings):
COLUMN booking_id FORMAT A10
COLUMN calc_tier  FORMAT A10
SELECT booking_id, booking_date, start_hour, court_id, tier_id,
       fn_get_price_tier(booking_date, start_hour)              AS calc_tier,
       original_price,
       fn_calc_booking_price(court_id, hours_booked, tier_id)   AS calc_price,
       discount_amount,
       fn_calc_discount(original_price, discount_category, plan_id, promo_code) AS calc_discount
  FROM bookings
 WHERE booking_id <= 'BK00005'
 ORDER BY booking_id;

PROMPT Test rows left behind (expected 0):
SELECT COUNT(*) AS leftover_test_rows FROM bookings WHERE booking_id LIKE 'BKTEST%';

SPOOL OFF
EXIT
