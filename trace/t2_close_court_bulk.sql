-- ============================================================
-- Script     : t2_close_court_bulk.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Traced transaction T2: BULK.
-- The same work as T1 (cancel and refund the 16 bookings of a closed court day), done by
-- pkg_court_ops.close_court_for_day: explicit cursor, BULK COLLECT ... LIMIT, FORALL.
-- Note: close_court_for_day gives a FULL refund (the venue closed the court), while
-- T1 applies the customer refund policy; both cancel the same 16 bookings 6+ days ahead,
-- so both refund in full and the money moved is the same.
-- Setup (16 bookings) is NOT traced; everything is rolled back at the end.
-- Run through trace/run_trace.ps1 (it also runs TKPROF).

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET SERVEROUTPUT ON
SET LINESIZE 300
COLUMN trace_file FORMAT A250
SPOOL t2_session_output.txt
SHOW USER
SHOW CON_NAME

EXEC pkg_clock.set_test_date(pkg_clock.next_open_day)

-- ---------- Setup (not traced): the same 16 bookings as T1 ----------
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
ALTER SESSION SET tracefile_identifier = 'ssfms_t2_bulk';
ALTER SESSION SET timed_statistics = TRUE;
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)

DECLARE
  v_count PLS_INTEGER;
  v_total NUMBER;
BEGIN
  pkg_court_ops.close_court_for_day('C04', TRUNC(SYSDATE + 7, 'IW') + 5, 'Maintenance', v_count, v_total);
  DBMS_OUTPUT.PUT_LINE('T2 bulk: ' || v_count || ' bookings cancelled, refund total ' || v_total);
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE

SELECT 'TRACE_FILE=' || value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

ROLLBACK;
SPOOL OFF
EXIT
