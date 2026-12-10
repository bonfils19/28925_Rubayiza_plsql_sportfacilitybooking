-- ============================================================
-- Script     : 06_fn_is_slot_available.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- 'Y' when the court is free for the whole session, 'N' when an active booking overlaps it.
-- Unlike the Phase IV unique index it also catches a 2-hour booking running into the next hour.
-- Returns VARCHAR2 so it can be used in SQL. p_ignore_booking_id skips the booking being moved.
-- Errors: ORA-20002 outside opening hours, ORA-20003 court not found, ORA-20006 bad hours.

CREATE OR REPLACE FUNCTION fn_is_slot_available (
  p_court_id          IN bookings.court_id%TYPE,
  p_booking_date      IN bookings.booking_date%TYPE,
  p_start_hour        IN bookings.start_hour%TYPE,
  p_hours_booked      IN bookings.hours_booked%TYPE,
  p_ignore_booking_id IN bookings.booking_id%TYPE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_court_id  courts.court_id%TYPE;
  v_overlaps  PLS_INTEGER;
  e_bad_hours EXCEPTION;
  e_bad_slot  EXCEPTION;
BEGIN
  IF p_hours_booked IS NULL OR p_hours_booked < 1
     OR p_hours_booked > fn_get_setting('MAX_HOURS_PER_BOOKING') THEN
    RAISE e_bad_hours;
  END IF;

  IF p_booking_date IS NULL OR p_start_hour IS NULL
     OR p_start_hour < fn_get_setting('OPEN_HOUR')
     OR p_start_hour + p_hours_booked > fn_get_setting('CLOSE_HOUR') THEN
    RAISE e_bad_slot;
  END IF;

  SELECT court_id INTO v_court_id FROM courts WHERE court_id = p_court_id;

  SELECT COUNT(*)
    INTO v_overlaps
    FROM bookings
   WHERE court_id     = p_court_id
     AND booking_date = TRUNC(p_booking_date)
     AND status IN ('Booked', 'Completed', 'No-Show')
     AND booking_id  <> NVL(p_ignore_booking_id, '-')
     AND start_hour                < p_start_hour + p_hours_booked   -- existing starts before the new one ends
     AND start_hour + hours_booked > p_start_hour;                   -- existing ends after the new one starts

  RETURN CASE WHEN v_overlaps = 0 THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN e_bad_hours THEN
    RAISE_APPLICATION_ERROR(-20006, 'Hours booked must be between 1 and ' ||
      fn_get_setting('MAX_HOURS_PER_BOOKING') || '.');
  WHEN e_bad_slot THEN
    RAISE_APPLICATION_ERROR(-20002, 'A ' || p_hours_booked || '-hour session starting at ' ||
      NVL(TO_CHAR(p_start_hour), '(none)') || ':00 does not fit opening hours ' ||
      fn_get_setting('OPEN_HOUR') || ':00-' || fn_get_setting('CLOSE_HOUR') || ':00.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Court "' || p_court_id || '" does not exist.');
END fn_is_slot_available;
/
SHOW ERRORS FUNCTION fn_is_slot_available
