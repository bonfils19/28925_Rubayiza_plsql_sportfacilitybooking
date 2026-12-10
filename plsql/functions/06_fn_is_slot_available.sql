-- ============================================================
-- Script     : 06_fn_is_slot_available.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_is_slot_available  (VALIDATION)
-- Purpose    : Returns 'Y' when the court is free for the whole session, 'N' when any
--              active booking (Booked, Completed, No-Show) overlaps it.
--              The Phase IV unique index only stops two bookings that START at the same
--              hour; this function also catches a 2-hour booking that runs into the next
--              hour (e.g. 17:00-19:00 blocks a new 18:00 booking).
--              Returns VARCHAR2 instead of BOOLEAN so it can be used inside SQL.
-- Parameters : p_ignore_booking_id - leave out the booking being moved (reschedule).
-- Called from: prc_create_booking, prc_reschedule_booking, the app's "free slots" screen.
-- Errors     : ORA-20002  session starts before opening or ends after closing
--              ORA-20003  court does not exist
--              ORA-20006  hours outside 1..MAX_HOURS_PER_BOOKING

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
