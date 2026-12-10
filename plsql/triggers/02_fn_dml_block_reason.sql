-- ============================================================
-- Script     : 02_fn_dml_block_reason.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Returns NULL when changes are allowed, otherwise 'HOLIDAY: <name>' or 'WEEKDAY'.
-- Holidays count only inside [today, ADD_MONTHS(today, 1)); ADD_MONTHS handles month and year ends.
-- No exception handler: if the check fails, the trigger fails and the change is refused.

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
