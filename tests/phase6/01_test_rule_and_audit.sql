-- ============================================================
-- Script     : 01_test_rule_and_audit.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI tests, run as the owner GAEL_ADMIN:
--   R  fn_dml_block_reason: weekdays, weekends, holidays, the upcoming-month window,
--      month and year ends
--   W  INSERT / UPDATE / DELETE on a WEEKDAY are denied, with a clear message, and logged
--   E  INSERT / UPDATE / DELETE on a WEEKEND are allowed, and logged (with row counts)
--   H  INSERT on a HOLIDAY is denied, and logged
--   A  a denied attempt stays in AUDIT_LOG after the ROLLBACK
-- Dates are simulated with pkg_clock.set_test_date (owner only), fixed so the results
-- never depend on the day the script is run:
--   Wednesday 2026-12-16 (weekday) · Saturday 2026-12-12 (weekend) · Saturday 2026-12-26 (Boxing Day)
-- Business data is ROLLED BACK at the end; the audit rows stay (that is the point).
-- Needs tests/phase5/00_pkg_test_util.sql.   Run from tests/phase6:  sqlplus /nolog @01_test_rule_and_audit.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SPOOL 01_test_rule_and_audit_output.txt
SHOW USER
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI Day', 'NLS_DATE_LANGUAGE=ENGLISH') AS real_date_time FROM dual;

VARIABLE first_audit_id NUMBER
EXEC SELECT NVL(MAX(audit_id), 0) + 1 INTO :first_audit_id FROM audit_log

DECLARE
  c_weekday CONSTANT DATE := DATE '2026-12-16';   -- Wednesday
  c_weekend CONSTANT DATE := DATE '2026-12-12';   -- Saturday
  c_holiday CONSTANT DATE := DATE '2026-12-26';   -- Saturday, Boxing Day
  v_txt     VARCHAR2(400);
  v_num     NUMBER;
  v_before  NUMBER;
  v_cust    customers.customer_id%TYPE;
  v_bk      bookings.booking_id%TYPE;
  v_price   bookings.original_price%TYPE;

  -- Latest audit row as TABLE/OPERATION/RESULT/USER
  FUNCTION last_audit RETURN VARCHAR2 IS
    v_out VARCHAR2(200);
  BEGIN
    SELECT table_name || '/' || operation || '/' || result || '/' || db_user
      INTO v_out FROM audit_log WHERE audit_id = (SELECT MAX(audit_id) FROM audit_log);
    RETURN v_out;
  END last_audit;

  FUNCTION last_audit_rows RETURN VARCHAR2 IS
    v_out VARCHAR2(400);
  BEGIN
    SELECT NVL(TO_CHAR(rows_affected), 'null') || ' | ' || details
      INTO v_out FROM audit_log
     WHERE audit_id = (SELECT MAX(audit_id) FROM audit_log WHERE table_name = 'BOOKINGS');
    RETURN v_out;
  END last_audit_rows;
BEGIN
  -- =================================================================
  pkg_test_util.start_section('fn_dml_block_reason: weekday / weekend / holiday of the upcoming month');
  pkg_test_util.check_text('R1-01', 'Weekday: Thursday 2026-12-10',               'WEEKDAY', fn_dml_block_reason(DATE '2026-12-10', DATE '2026-12-10'));
  pkg_test_util.check_text('R1-02', 'Edge: Friday 2026-12-11 (last weekday)',     'WEEKDAY', fn_dml_block_reason(DATE '2026-12-11', DATE '2026-12-11'));
  pkg_test_util.check_text('R1-03', 'Weekend: Saturday 2026-12-12 -> allowed',    NULL,      fn_dml_block_reason(DATE '2026-12-12', DATE '2026-12-12'));
  pkg_test_util.check_text('R1-04', 'Weekend: Sunday 2026-12-13 -> allowed',      NULL,      fn_dml_block_reason(DATE '2026-12-13', DATE '2026-12-13'));
  pkg_test_util.check_text('R1-05', 'Edge: Monday 2026-12-14 (first weekday)',    'WEEKDAY', fn_dml_block_reason(DATE '2026-12-14', DATE '2026-12-14'));
  pkg_test_util.check_text('R1-06', 'Holiday on a Saturday: 2026-12-26',          'HOLIDAY: Boxing Day',    fn_dml_block_reason(DATE '2026-12-26', DATE '2026-12-10'));
  pkg_test_util.check_text('R1-07', 'Holiday on a weekday reports the holiday',   'HOLIDAY: Christmas Day', fn_dml_block_reason(DATE '2026-12-25', DATE '2026-12-10'));
  pkg_test_util.check_text('R1-08', 'Year end: today 31 Dec, Sat 2 Jan 2027',     'HOLIDAY: Day after New', SUBSTR(fn_dml_block_reason(DATE '2027-01-02', DATE '2026-12-31'), 1, 22));
  pkg_test_util.check_text('R1-09', 'Outside window: today 10 Dec, Sat 1 May 2027', NULL,   fn_dml_block_reason(DATE '2027-05-01', DATE '2026-12-10'));
  pkg_test_util.check_text('R1-10', 'Inside window: today 15 Apr, Sat 1 May 2027',  'HOLIDAY: Labour Day', fn_dml_block_reason(DATE '2027-05-01', DATE '2027-04-15'));
  pkg_test_util.check_text('R1-11', 'Edge: today 15 Jul -> Sun 15 Aug is the window end (excluded)', NULL, fn_dml_block_reason(DATE '2027-08-15', DATE '2027-07-15'));
  pkg_test_util.check_text('R1-12', 'Edge: today 16 Jul -> Sun 15 Aug is inside',  'HOLIDAY: Assumption Day', fn_dml_block_reason(DATE '2027-08-15', DATE '2027-07-16'));
  pkg_test_util.check_text('R1-13', 'Month end: window from 31 Jan 2027 ends on',  '2027-02-28', TO_CHAR(ADD_MONTHS(DATE '2027-01-31', 1), 'YYYY-MM-DD'));
  pkg_clock.set_test_date(c_holiday);
  pkg_test_util.check_text('R1-14', 'No arguments = pkg_clock.today (simulated 26 Dec)', 'HOLIDAY: Boxing Day', fn_dml_block_reason);
  pkg_clock.clear_test_date;
  pkg_test_util.check_text('R1-15', 'Real date ' || TO_CHAR(SYSDATE, 'Dy YYYY-MM-DD', 'NLS_DATE_LANGUAGE=ENGLISH') ||
                           ' (clock cleared, not simulated)', 'N', pkg_clock.is_simulated);

  -- =================================================================
  pkg_test_util.start_section('Weekday (Wednesday 2026-12-16): INSERT / UPDATE / DELETE are DENIED');
  pkg_clock.set_test_date(c_weekday);
  BEGIN
    INSERT INTO customers (customer_id, customer_name, age_group, customer_type) VALUES ('CUT001', 'Weekday Test', '21-25', 'Individual');
    pkg_test_util.no_error('W-01', 'INSERT into CUSTOMERS (simple trigger)', 'ORA-20100', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-01', 'INSERT into CUSTOMERS (simple trigger)', 'ORA-20100', SQLCODE, SQLERRM);
    pkg_test_util.check_text('W-02', 'Message tells the user why and when to try again', 'Y',
      CASE WHEN SQLERRM LIKE '%not allowed on weekdays%Wednesday 2026-12-16%Saturday or Sunday%' THEN 'Y' ELSE 'N' END);
  END;
  pkg_test_util.check_text('W-03', 'Audit row: denied insert with user name', 'CUSTOMERS/INSERT/DENIED/GAEL_ADMIN', last_audit);
  BEGIN
    UPDATE courts SET hourly_rate = hourly_rate + 1 WHERE court_id = 'C01';
    pkg_test_util.no_error('W-04', 'UPDATE COURTS (simple trigger)', 'ORA-20100', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-04', 'UPDATE COURTS (simple trigger)', 'ORA-20100', SQLCODE, SQLERRM);
  END;
  pkg_test_util.check_text('W-05', 'Audit row: denied update', 'COURTS/UPDATE/DENIED/GAEL_ADMIN', last_audit);
  BEGIN
    DELETE FROM promo_codes WHERE promo_code = 'OFFPEAK5';
    pkg_test_util.no_error('W-06', 'DELETE from PROMO_CODES (simple trigger)', 'ORA-20100', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-06', 'DELETE from PROMO_CODES (simple trigger)', 'ORA-20100', SQLCODE, SQLERRM);
  END;
  pkg_test_util.check_text('W-07', 'Audit row: denied delete', 'PROMO_CODES/DELETE/DENIED/GAEL_ADMIN', last_audit);
  BEGIN
    UPDATE bookings SET reminder_opened = 1 WHERE booking_id = 'BK00001';
    pkg_test_util.no_error('W-08', 'UPDATE BOOKINGS (compound trigger)', 'ORA-20100', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-08', 'UPDATE BOOKINGS (compound trigger)', 'ORA-20100', SQLCODE, SQLERRM);
  END;
  pkg_test_util.check_text('W-09', 'Audit row: denied booking update', 'BOOKINGS/UPDATE/DENIED/GAEL_ADMIN', last_audit);
  BEGIN
    DELETE FROM bookings WHERE booking_id = 'BK00001';
    pkg_test_util.no_error('W-10', 'DELETE from BOOKINGS (compound trigger)', 'ORA-20100', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-10', 'DELETE from BOOKINGS (compound trigger)', 'ORA-20100', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C05', p_booking_date => TRUNC(SYSDATE + 7, 'IW') + 5,
                       p_start_hour => 12, p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                       p_booking_id => v_bk, p_price_charged => v_price);
    pkg_test_util.no_error('W-11', 'Phase V prc_create_booking on a weekday', 'ORA-20100', v_bk);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-11', 'Phase V prc_create_booking on a weekday', 'ORA-20100', SQLCODE, SQLERRM);
  END;
  BEGIN
    prc_register_customer('Weekday Walk-in', '21-25', 'Individual', v_cust);
    pkg_test_util.no_error('W-12', 'Phase V prc_register_customer on a weekday', 'ORA-20100', v_cust);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('W-12', 'Phase V prc_register_customer on a weekday', 'ORA-20100', SQLCODE, SQLERRM);
  END;
  SELECT hourly_rate INTO v_num FROM courts WHERE court_id = 'C01';
  pkg_test_util.check_num('W-13', 'Nothing changed: C01 rate still 40', 40, v_num);
  SELECT COUNT(*) INTO v_num FROM bookings WHERE booking_id = 'BK00001' AND reminder_opened = 0;
  pkg_test_util.check_num('W-14', 'Nothing changed: BK00001 still there, not updated', 1, v_num);

  -- =================================================================
  pkg_test_util.start_section('Weekend (Saturday 2026-12-12): INSERT / UPDATE / DELETE are ALLOWED');
  pkg_clock.set_test_date(c_weekend);
  INSERT INTO customers (customer_id, customer_name, age_group, customer_type) VALUES ('CUT002', 'Weekend Test', '21-25', 'Individual');
  pkg_test_util.check_num('E-01', 'INSERT into CUSTOMERS succeeds', 1, SQL%ROWCOUNT);
  pkg_test_util.check_text('E-02', 'Audit row: allowed insert with user name', 'CUSTOMERS/INSERT/ALLOWED/GAEL_ADMIN', last_audit);
  SELECT date_simulated || ' ' || TO_CHAR(rule_date, 'YYYY-MM-DD') INTO v_txt FROM audit_log WHERE audit_id = (SELECT MAX(audit_id) FROM audit_log);
  pkg_test_util.check_text('E-03', 'Audit row marks the simulated date', 'Y 2026-12-12', v_txt);
  UPDATE bookings SET reminder_opened = 1 WHERE booking_id IN ('BK00001', 'BK00002', 'BK00003');
  pkg_test_util.check_num('E-04', 'UPDATE 3 BOOKINGS succeeds (compound trigger)', 3, SQL%ROWCOUNT);
  pkg_test_util.check_text('E-05', 'Compound trigger saved row count and ids',
                           '3 | booking_id: BK00001,BK00002,BK00003', last_audit_rows);
  UPDATE bookings SET reminder_opened = 1 WHERE 1 = 0;
  pkg_test_util.check_text('E-06', 'Edge: UPDATE that matches no row is still logged', '0 | no rows matched', last_audit_rows);
  DELETE FROM customers WHERE customer_id = 'CUT002';
  pkg_test_util.check_num('E-07', 'DELETE from CUSTOMERS succeeds', 1, SQL%ROWCOUNT);
  pkg_test_util.check_text('E-08', 'Audit row: allowed delete', 'CUSTOMERS/DELETE/ALLOWED/GAEL_ADMIN', last_audit);
  prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C05', p_booking_date => TRUNC(SYSDATE + 7, 'IW') + 5,
                     p_start_hour => 12, p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                     p_booking_id => v_bk, p_price_charged => v_price);
  pkg_test_util.check_text('E-09', 'Phase V prc_create_booking works on a weekend', 'Y', CASE WHEN v_bk IS NOT NULL THEN 'Y' ELSE 'N' END);
  SELECT COUNT(*) INTO v_num FROM audit_log
   WHERE audit_id >= (SELECT MAX(audit_id) - 1 FROM audit_log) AND result = 'ALLOWED' AND operation = 'INSERT'
     AND table_name IN ('BOOKINGS', 'PAYMENTS');
  pkg_test_util.check_num('E-10', 'Booking + payment = 2 audit rows (both tables)', 2, v_num);
  BEGIN
    INSERT INTO customers (customer_id, customer_name, age_group, customer_type) VALUES ('CUT003', 'Bad Age', '10-12', 'Individual');
    pkg_test_util.no_error('E-11', 'Edge: allowed by the rule but breaks a CHECK constraint', 'ORA-02290', 'inserted');
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('E-11', 'Edge: allowed by the rule but breaks a CHECK constraint', 'ORA-02290', SQLCODE, SQLERRM);
  END;
  pkg_test_util.check_text('E-12', 'The attempt is still logged as ALLOWED', 'CUSTOMERS/INSERT/ALLOWED/GAEL_ADMIN', last_audit);

  -- =================================================================
  pkg_test_util.start_section('Holiday (Saturday 2026-12-26, Boxing Day): INSERT is DENIED');
  pkg_clock.set_test_date(c_holiday);
  BEGIN
    INSERT INTO customers (customer_id, customer_name, age_group, customer_type) VALUES ('CUT004', 'Holiday Test', '21-25', 'Individual');
    pkg_test_util.no_error('H-01', 'INSERT into CUSTOMERS on a Saturday holiday', 'ORA-20101', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('H-01', 'INSERT into CUSTOMERS on a Saturday holiday', 'ORA-20101', SQLCODE, SQLERRM);
    pkg_test_util.check_text('H-02', 'Message names the holiday', 'Y', CASE WHEN SQLERRM LIKE '%public holiday - Boxing Day%' THEN 'Y' ELSE 'N' END);
  END;
  pkg_test_util.check_text('H-03', 'Audit row: denied holiday insert', 'CUSTOMERS/INSERT/DENIED/GAEL_ADMIN', last_audit);
  BEGIN
    INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id, players,
                          tier_id, original_price, discount_category, discount_amount)
    VALUES ('BKT0001', DATE '2027-01-09', 10, 1, 'C01', 'CU0016', 4, 'PEAK', 52, 'None', 0);
    pkg_test_util.no_error('H-04', 'INSERT into BOOKINGS on a holiday (compound trigger)', 'ORA-20101', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('H-04', 'INSERT into BOOKINGS on a holiday (compound trigger)', 'ORA-20101', SQLCODE, SQLERRM);
  END;
  pkg_test_util.check_text('H-05', 'Audit row: denied booking insert', 'BOOKINGS/INSERT/DENIED/GAEL_ADMIN', last_audit);

  -- =================================================================
  pkg_test_util.start_section('A denied attempt survives the ROLLBACK (autonomous transaction)');
  SELECT COUNT(*) INTO v_before FROM audit_log WHERE result = 'DENIED';
  BEGIN
    DELETE FROM payments WHERE payment_id = 'PAY00001';
    pkg_test_util.no_error('A-01', 'DELETE from PAYMENTS on a holiday', 'ORA-20101', SQL%ROWCOUNT);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('A-01', 'DELETE from PAYMENTS on a holiday', 'ORA-20101', SQLCODE, SQLERRM);
  END;
  ROLLBACK;   -- undoes ALL business changes made in this test (weekend insert, booking ...)
  SELECT COUNT(*) INTO v_num FROM audit_log WHERE result = 'DENIED';
  pkg_test_util.check_num('A-02', 'After ROLLBACK the denied attempt is still in AUDIT_LOG (+1)', v_before + 1, v_num);
  SELECT COUNT(*) INTO v_num FROM customers WHERE customer_id LIKE 'CUT%';
  pkg_test_util.check_num('A-03', 'After ROLLBACK the business data is back (no test customers)', 0, v_num);

  pkg_clock.clear_test_date;
  pkg_test_util.summary;
END;
/

PROMPT
PROMPT Audit rows written by this test run:
COLUMN db_user    FORMAT A11
COLUMN table_name FORMAT A12
COLUMN operation  FORMAT A9
COLUMN result     FORMAT A8
COLUMN sim        FORMAT A3
COLUMN rows_aff   FORMAT 9999
COLUMN message    FORMAT A70 TRUNCATED
SELECT audit_id, db_user, TO_CHAR(action_time, 'HH24:MI:SS') AS time, TO_CHAR(rule_date, 'YYYY-MM-DD') AS rule_date,
       date_simulated AS sim, table_name, operation, result, rows_affected AS rows_aff, message
  FROM audit_log
 WHERE audit_id >= :first_audit_id
 ORDER BY audit_id;

SPOOL OFF
EXIT
