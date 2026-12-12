-- ============================================================
-- Script     : 07_max_hours.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Lets a customer book up to 4 hours in one session (was 2). fn_is_slot_available and
-- fn_calc_booking_price read MAX_HOURS_PER_BOOKING, so no code changes are needed.
-- SSFMS_SETTINGS has no Phase VI trigger, so this runs on any day.
-- Run through innovation_run_all.sql (connected as gael_admin).

SPOOL 07_max_hours_output.txt

UPDATE ssfms_settings
   SET setting_value = 4
 WHERE setting_key = 'MAX_HOURS_PER_BOOKING';
COMMIT;

COLUMN setting_key FORMAT A25
COLUMN description FORMAT A50
SELECT setting_key, setting_value, description
  FROM ssfms_settings
 WHERE setting_key = 'MAX_HOURS_PER_BOOKING';

PROMPT A 4-hour session is now accepted; a 5-hour one is refused with ORA-20006:
BEGIN
  DBMS_OUTPUT.PUT_LINE('4 hours at 18:00 in 30 days, free: ' || fn_is_slot_available('C01', TRUNC(SYSDATE) + 30, 18, 4));
  BEGIN
    DBMS_OUTPUT.PUT_LINE('5 hours: ' || fn_is_slot_available('C01', TRUNC(SYSDATE) + 30, 17, 5));
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('5 hours: ' || SQLERRM);
  END;
END;
/

SPOOL OFF
