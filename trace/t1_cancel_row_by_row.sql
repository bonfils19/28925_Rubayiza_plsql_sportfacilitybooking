-- ============================================================
-- Script     : t1_cancel_row_by_row.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Traced transaction T1: ROW BY ROW.
-- A court is closed for a day and its 16 bookings are cancelled ONE AT A TIME with the
-- Phase V procedure prc_cancel_booking (one call = SELECT ... FOR UPDATE, refund
-- function, UPDATE bookings, UPDATE payments, plus the Phase VI triggers).
-- Compare with t2_close_court_bulk.sql, which does the same work with
-- pkg_court_ops.close_court_for_day (explicit cursor + BULK COLLECT + FORALL).
-- Setup (16 bookings) is NOT traced; everything is rolled back at the end.
-- Run through trace/run_trace.ps1 (it also runs TKPROF).

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 300
COLUMN trace_file FORMAT A250
SPOOL t1_session_output.txt
SHOW USER
SHOW CON_NAME

-- Data can only change on an open day: simulate one for this session (owner only).
EXEC pkg_clock.set_test_date(pkg_clock.next_open_day)

-- ---------- Setup (not traced): 16 one-hour bookings on C04, next Saturday 06:00-21:00 ----------
DECLARE
  v_id    bookings.booking_id%TYPE;
  v_price bookings.original_price%TYPE;
BEGIN
  FOR h IN 6 .. 21 LOOP
    prc_create_booking(p_customer_id => 'CU0016', p_court_id => 'C04', p_booking_date => TRUNC(SYSDATE + 7, 'IW') + 5,
                       p_start_hour => h, p_hours_booked => 1, p_players => 4, p_payment_method => 'Card',
                       p_booking_id => v_id, p_price_charged => v_price);
  END LOOP;
END;
/

-- ---------- Traced transaction ----------
ALTER SESSION SET tracefile_identifier = 'ssfms_t1_row_by_row';
ALTER SESSION SET timed_statistics = TRUE;
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)

DECLARE
  v_refund payments.refund_amount%TYPE;
  v_total  NUMBER := 0;
  v_count  PLS_INTEGER := 0;
BEGIN
  FOR r IN (SELECT booking_id FROM bookings
             WHERE court_id = 'C04' AND booking_date = TRUNC(SYSDATE + 7, 'IW') + 5 AND status = 'Booked'
             ORDER BY start_hour) LOOP
    prc_cancel_booking(r.booking_id, 'Court closed: Maintenance', v_refund, SYSDATE);
    v_total := v_total + v_refund;
    v_count := v_count + 1;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('T1 row by row: ' || v_count || ' bookings cancelled, refund total ' || v_total);
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE

SELECT 'TRACE_FILE=' || value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

ROLLBACK;
SPOOL OFF
EXIT
