-- ============================================================
-- Script     : 02_fn_dml_block_reason.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_dml_block_reason  (Phase VI, Task 2)
-- Purpose    : Checks whether a day is a WEEKDAY or a HOLIDAY of the upcoming month.
--              Returns NULL when changes are allowed, otherwise the reason:
--                'HOLIDAY: <name>'  the day is a public holiday in the upcoming month
--                'WEEKDAY'          the day is Monday to Friday
--              (A holiday that falls on a weekday is reported as HOLIDAY, the more
--              specific reason.)
-- Upcoming month : the window starts on the reference day ("today") and ends one
--              calendar month later, exclusive:  [ref, ADD_MONTHS(ref, 1) ).
--              ADD_MONTHS handles month ends (31 Jan -> 28/29 Feb) and year ends
--              (20 Dec 2026 -> 20 Jan 2027) without special code. A holiday stored for
--              a later date is ignored until it enters the window.
-- Parameters : p_check_date  the day to check   (default: pkg_clock.today)
--              p_ref_date    "today" for the window (default: pkg_clock.today)
-- Errors     : none of its own. If the check itself fails (e.g. HOLIDAYS missing),
--              the error goes up and the trigger fails, so the change is refused:
--              the rule FAILS CLOSED.

CREATE OR REPLACE FUNCTION fn_dml_block_reason (
  p_check_date IN DATE DEFAULT NULL,
  p_ref_date   IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_check_date DATE := TRUNC(NVL(p_check_date, pkg_clock.today));
  v_ref_date   DATE := TRUNC(NVL(p_ref_date,   pkg_clock.today));
  v_holiday    holidays.holiday_name%TYPE;
BEGIN
  SELECT MIN(holiday_name)
    INTO v_holiday
    FROM holidays
   WHERE holiday_date  = v_check_date
     AND holiday_date >= v_ref_date
     AND holiday_date <  ADD_MONTHS(v_ref_date, 1);

  IF v_holiday IS NOT NULL THEN
    RETURN 'HOLIDAY: ' || v_holiday;
  ELSIF TO_CHAR(v_check_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') NOT IN ('SAT', 'SUN') THEN
    RETURN 'WEEKDAY';
  END IF;
  RETURN NULL;
END fn_dml_block_reason;
/
SHOW ERRORS FUNCTION fn_dml_block_reason
