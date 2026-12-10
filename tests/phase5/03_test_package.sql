-- ============================================================
-- Script     : 03_test_package.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Tests pkg_court_ops: close_court_for_day and change_court_rate (explicit cursor,
-- BULK COLLECT ... LIMIT, FORALL) and court_occupancy_pct. Also proves that the private
-- parts of the package cannot be called from outside.
-- Everything is ROLLED BACK at the end.
-- Run from tests/phase5:  sqlplus /nolog @03_test_package.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SPOOL 03_test_package_output.txt
SHOW USER
SHOW CON_NAME
-- Phase VI rule: data can only change on a weekend day that is not a holiday. These tests
-- change data, so they run on a simulated open day (pkg_clock, owner only, this session only).
EXEC pkg_clock.set_test_date(pkg_clock.next_open_day)
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI') AS run_at,
       TO_CHAR(TRUNC(SYSDATE + 7, 'IW'), 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS test_monday
  FROM dual;

DECLARE
  v_mon    DATE := TRUNC(SYSDATE + 7, 'IW');
  v_wed    DATE := TRUNC(SYSDATE + 7, 'IW') + 2;
  v_thu    DATE := TRUNC(SYSDATE + 7, 'IW') + 3;
  v_fri    DATE := TRUNC(SYSDATE + 7, 'IW') + 4;
  v_id     bookings.booking_id%TYPE;
  v_other  bookings.booking_id%TYPE;
  v_peak   bookings.booking_id%TYPE;
  v_off    bookings.booking_id%TYPE;
  v_count  PLS_INTEGER;
  v_total  NUMBER;
  v_num    NUMBER;
  v_txt    VARCHAR2(200);
  v_before NUMBER;
  v_after  NUMBER;

  -- Helper: book a 1-hour session for CU0016 and return the new booking id.
  FUNCTION book (p_court VARCHAR2, p_date DATE, p_hour NUMBER,
                 p_plan VARCHAR2 DEFAULT NULL, p_promo VARCHAR2 DEFAULT NULL) RETURN VARCHAR2 IS
    v_new bookings.booking_id%TYPE;
    v_chg bookings.original_price%TYPE;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => p_court, p_booking_date => p_date,
                       p_start_hour => p_hour, p_hours_booked => 1, p_players => 4,
                       p_payment_method => 'Card', p_plan_id => p_plan, p_promo_code => p_promo,
                       p_booking_id => v_new, p_price_charged => v_chg);
    RETURN v_new;
  END book;
BEGIN
  -- =================================================================
  pkg_test_util.start_section('pkg_court_ops.close_court_for_day (explicit cursor + BULK COLLECT LIMIT + FORALL)');
  v_id    := book('C04', v_wed, 9, p_promo => 'OFFPEAK5');   -- 24.00 - 1.20 = 22.80
  v_id    := book('C04', v_wed, 12);                         -- 30.00
  v_id    := book('C04', v_wed, 18, p_plan => 'P04');        -- package credit, charged 0.00
  v_other := book('C03', v_wed, 12);                         -- other court, same day

  pkg_court_ops.close_court_for_day('C04', v_wed, 'Maintenance', v_count, v_total);
  pkg_test_util.check_num('K1-01', 'Normal: C04 Wednesday with 3 bookings -> cancelled', 3, v_count);
  pkg_test_util.check_num('K1-02', 'Normal: OUT refund total 22.80 + 30.00 + 0.00', 52.8, v_total);
  SELECT COUNT(*) INTO v_num FROM bookings
   WHERE court_id = 'C04' AND booking_date = v_wed AND status = 'Cancelled'
     AND cancel_reason = 'Court closed: Maintenance';
  pkg_test_util.check_num('K1-03', 'Normal: all 3 Cancelled with reason "Court closed: Maintenance"', 3, v_num);
  SELECT 'Refunded:' || SUM(CASE WHEN p.payment_status = 'Refunded' THEN 1 ELSE 0 END) ||
         ' Package:'  || SUM(CASE WHEN p.payment_status = 'Package Credit' THEN 1 ELSE 0 END)
    INTO v_txt
    FROM payments p JOIN bookings b ON b.booking_id = p.booking_id
   WHERE b.court_id = 'C04' AND b.booking_date = v_wed;
  pkg_test_util.check_text('K1-04', 'Normal: payments refunded in full, package stays credit',
                           'Refunded:2 Package:1', v_txt);
  SELECT status INTO v_txt FROM bookings WHERE booking_id = v_other;
  pkg_test_util.check_text('K1-05', 'Edge: booking on another court that day is not touched', 'Booked', v_txt);
  pkg_court_ops.close_court_for_day('C04', v_wed, 'Maintenance', v_count, v_total);
  pkg_test_util.check_text('K1-06', 'Edge: close the same day again -> nothing left to cancel', '0/0',
                           v_count || '/' || v_total);

  -- Force several BULK COLLECT rounds: 5 bookings fetched 2 at a time (2 + 2 + 1).
  UPDATE ssfms_settings SET setting_value = 2 WHERE setting_key = 'BULK_FETCH_LIMIT';
  FOR i IN 0 .. 4 LOOP
    v_id := book('C08', v_thu, 10 + 2 * i);   -- 10 OFFPEAK 12.00; 12,14,16 NORMAL 15.00; 18 PEAK 19.50
  END LOOP;
  pkg_court_ops.close_court_for_day('C08', v_thu, 'Floor repair', v_count, v_total);
  pkg_test_util.check_num('K1-07', 'Edge: 5 bookings, LIMIT 2 -> 3 fetch rounds, all cancelled', 5, v_count);
  pkg_test_util.check_num('K1-08', 'Edge: refund total over all rounds 12 + 3 x 15 + 19.50', 76.5, v_total);
  UPDATE ssfms_settings SET setting_value = 100 WHERE setting_key = 'BULK_FETCH_LIMIT';

  BEGIN
    pkg_court_ops.close_court_for_day('C04', TRUNC(SYSDATE) - 1, 'Maintenance', v_count, v_total);
    pkg_test_util.no_error('K1-09', 'Invalid: close a day in the past', 'ORA-20002', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K1-09', 'Invalid: close a day in the past', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    pkg_court_ops.close_court_for_day('C99', v_wed, 'Maintenance', v_count, v_total);
    pkg_test_util.no_error('K1-10', 'Invalid: court C99 does not exist', 'ORA-20003', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K1-10', 'Invalid: court C99 does not exist', 'ORA-20003', SQLCODE, SQLERRM);
  END;
  BEGIN
    pkg_court_ops.close_court_for_day('C03', v_wed, 'Heavy rain flooded the whole hall', v_count, v_total);
    pkg_test_util.no_error('K1-11', 'Invalid: reason too long for the 40-character column', 'ORA-20006', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K1-11', 'Invalid: reason too long for the 40-character column', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  BEGIN
    pkg_court_ops.close_court_for_day('C03', v_wed, NULL, v_count, v_total);
    pkg_test_util.no_error('K1-12', 'Invalid: no reason', 'ORA-20006', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K1-12', 'Invalid: no reason', 'ORA-20006', SQLCODE, SQLERRM);
  END;
  SELECT status INTO v_txt FROM bookings WHERE booking_id = v_other;
  pkg_test_util.check_text('K1-13', 'Rollback: after K1-11/K1-12 the C03 booking is still Booked', 'Booked', v_txt);

  -- =================================================================
  pkg_test_util.start_section('pkg_court_ops.change_court_rate (explicit cursor + BULK COLLECT LIMIT + FORALL)');
  v_peak := book('C05', v_fri, 18);                    -- 20 x 1.30 = 26.00, no discount
  v_off  := book('C05', v_fri, 7, p_plan => 'P02');    -- 20 x 0.80 = 16.00, 10% = 1.60
  SELECT SUM(original_price) INTO v_before FROM bookings WHERE court_id = 'C05' AND status <> 'Booked';

  pkg_court_ops.change_court_rate('C05', 15, v_count);
  pkg_test_util.check_num('K2-01', 'Normal: C05 rate 20 -> 15, upcoming bookings re-priced', 2, v_count);
  SELECT original_price || '/' || discount_amount INTO v_txt FROM bookings WHERE booking_id = v_peak;
  pkg_test_util.check_text('K2-02', 'Normal: peak booking 26.00 -> 19.50, no discount', '19.5/0', v_txt);
  SELECT original_price || '/' || discount_amount INTO v_txt FROM bookings WHERE booking_id = v_off;
  pkg_test_util.check_text('K2-03', 'Normal: membership booking 16.00 -> 12.00, discount 1.20', '12/1.2', v_txt);
  SELECT hourly_rate INTO v_num FROM courts WHERE court_id = 'C05';
  pkg_test_util.check_num('K2-04', 'Normal: court rate saved', 15, v_num);
  SELECT SUM(original_price) INTO v_after FROM bookings WHERE court_id = 'C05' AND status <> 'Booked';
  pkg_test_util.check_num('K2-05', 'Edge: past (loaded) C05 bookings keep their price', v_before, v_after);

  pkg_court_ops.change_court_rate('C05', 30, v_count);
  SELECT original_price INTO v_num FROM bookings WHERE booking_id = v_peak;
  pkg_test_util.check_text('K2-06', 'Edge: rate goes UP 15 -> 30: 0 re-priced, price kept 19.50',
                           '0/19.5', v_count || '/' || v_num);
  pkg_court_ops.change_court_rate('C09', 14, v_count);
  pkg_test_util.check_num('K2-07', 'Edge: court with no upcoming bookings -> 0 re-priced', 0, v_count);

  BEGIN
    pkg_court_ops.change_court_rate('C05', 0, v_count);
    pkg_test_util.no_error('K2-08', 'Invalid: rate 0', 'ORA-20012', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K2-08', 'Invalid: rate 0', 'ORA-20012', SQLCODE, SQLERRM);
  END;
  BEGIN
    pkg_court_ops.change_court_rate('C05', -5, v_count);
    pkg_test_util.no_error('K2-09', 'Invalid: negative rate', 'ORA-20012', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K2-09', 'Invalid: negative rate', 'ORA-20012', SQLCODE, SQLERRM);
  END;
  BEGIN
    pkg_court_ops.change_court_rate('C99', 20, v_count);
    pkg_test_util.no_error('K2-10', 'Invalid: court C99 does not exist', 'ORA-20003', v_count);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K2-10', 'Invalid: court C99 does not exist', 'ORA-20003', SQLCODE, SQLERRM);
  END;
  SELECT hourly_rate INTO v_num FROM courts WHERE court_id = 'C05';
  pkg_test_util.check_num('K2-11', 'Rollback: after K2-08/K2-09 the C05 rate is still 30', 30, v_num);

  -- =================================================================
  pkg_test_util.start_section('pkg_court_ops.court_occupancy_pct (function)');
  SELECT ROUND(SUM(hours_booked) / (91 * 16) * 100, 1) INTO v_num FROM bookings
   WHERE court_id = 'C01' AND booking_date BETWEEN DATE '2026-09-01' AND DATE '2026-11-30'
     AND status IN ('Booked', 'Completed', 'No-Show');
  pkg_test_util.check_num('K3-01', 'Normal: C01 Sep-Nov 2026 matches a manual SQL count',
                          v_num, pkg_court_ops.court_occupancy_pct('C01', DATE '2026-09-01', DATE '2026-11-30'));
  pkg_test_util.check_num('K3-02', 'Edge: one day, C05 Friday 2 x 1h of 16 open hours',
                          12.5, pkg_court_ops.court_occupancy_pct('C05', v_fri, v_fri));
  pkg_test_util.check_num('K3-03', 'Edge: period with no bookings',
                          0, pkg_court_ops.court_occupancy_pct('C09', v_mon + 30, v_mon + 30));
  pkg_test_util.check_num('K3-04', 'Edge: cancelled sessions do not count (C04 Wednesday)',
                          0, pkg_court_ops.court_occupancy_pct('C04', v_wed, v_wed));
  BEGIN
    v_num := pkg_court_ops.court_occupancy_pct('C01', DATE '2026-11-30', DATE '2026-09-01');
    pkg_test_util.no_error('K3-05', 'Invalid: end date before start date', 'ORA-20002', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K3-05', 'Invalid: end date before start date', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := pkg_court_ops.court_occupancy_pct('C01', NULL, DATE '2026-09-01');
    pkg_test_util.no_error('K3-06', 'Invalid: start date missing', 'ORA-20002', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K3-06', 'Invalid: start date missing', 'ORA-20002', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := pkg_court_ops.court_occupancy_pct('C99', DATE '2026-09-01', DATE '2026-09-30');
    pkg_test_util.no_error('K3-07', 'Invalid: court C99 does not exist', 'ORA-20003', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('K3-07', 'Invalid: court C99 does not exist', 'ORA-20003', SQLCODE, SQLERRM);
  END;

  ROLLBACK;   -- undo test bookings, rate changes and the BULK_FETCH_LIMIT change
  pkg_test_util.summary;
END;
/

PROMPT
PROMPT Public function used in SQL: occupancy of every court, Sep-Nov 2026
COLUMN court_name FORMAT A20
SELECT court_id, court_name,
       pkg_court_ops.court_occupancy_pct(court_id, DATE '2026-09-01', DATE '2026-11-30') AS occupancy_pct
  FROM courts
 ORDER BY occupancy_pct DESC;

PROMPT
PROMPT Private subprogram check: calling pkg_court_ops.get_court from outside the package
PROMPT must fail to compile with PLS-00302 (component must be declared) - this is EXPECTED.
SET FEEDBACK ON
DECLARE
  v_court courts%ROWTYPE;
BEGIN
  v_court := pkg_court_ops.get_court('C01');
END;
/
SET FEEDBACK OFF

PROMPT
PROMPT Data left unchanged (expected: 0 future bookings, C05 rate 20, C09 rate 15, BULK_FETCH_LIMIT 100):
SELECT (SELECT COUNT(*) FROM bookings WHERE booking_date > DATE '2026-11-30') AS future_bookings,
       (SELECT hourly_rate FROM courts WHERE court_id = 'C05')                AS c05_rate,
       (SELECT hourly_rate FROM courts WHERE court_id = 'C09')                AS c09_rate,
       fn_get_setting('BULK_FETCH_LIMIT')                                     AS bulk_limit
  FROM dual;

SPOOL OFF
EXIT
