-- ============================================================
-- Script     : 08_prc_check_in.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- prc_check_in_booking: marks a booking ticket as used when staff scan its QR code at the
-- court. The ticket carries the booking ID and the customer ID; both must match. A used
-- ticket becomes 'Completed', so it cannot be scanned twice and the close-out job skips it.
-- Check-in opens CHECKIN_EARLY_MINUTES before the start and closes when the session ends.
-- No COMMIT: the API commits after success. The Phase VI triggers still apply, so a scan on
-- a weekday or a holiday is refused with ORA-20100 / ORA-20101 and audited.
-- Errors: ORA-20030 no booking matches the ticket, ORA-20031 cancelled or already used,
--         ORA-20032 too early or the session is over, ORA-20099 unexpected.
-- Run through innovation_run_all.sql (connected as gael_admin).

SPOOL 08_prc_check_in_output.txt
SHOW USER

MERGE INTO ssfms_settings s
USING (SELECT 'CHECKIN_EARLY_MINUTES' k, 60 v,
              'Tickets can be scanned this many minutes before the session starts' d FROM dual) n
ON (s.setting_key = n.k)
WHEN NOT MATCHED THEN INSERT (setting_key, setting_value, description) VALUES (n.k, n.v, n.d);
COMMIT;

CREATE OR REPLACE PROCEDURE prc_check_in_booking (
  p_booking_id  IN  bookings.booking_id%TYPE,
  p_customer_id IN  bookings.customer_id%TYPE,
  p_scan_time   IN  DATE DEFAULT SYSDATE
)
IS
  v_booking   bookings%ROWTYPE;
  v_scan_time DATE := NVL(p_scan_time, SYSDATE);
  v_start     DATE;
  v_end       DATE;
  v_msg       VARCHAR2(300);
  e_not_usable EXCEPTION;
  e_wrong_time EXCEPTION;
BEGIN
  SAVEPOINT sp_check_in;
  SELECT * INTO v_booking
    FROM bookings
   WHERE booking_id = UPPER(TRIM(p_booking_id))
     AND customer_id = UPPER(TRIM(p_customer_id))
     FOR UPDATE;

  IF v_booking.status = 'Completed' THEN
    v_msg := 'Ticket ' || v_booking.booking_id || ' has already been used.';
    RAISE e_not_usable;
  ELSIF v_booking.status <> 'Booked' THEN
    v_msg := 'Booking ' || v_booking.booking_id || ' is ' || v_booking.status || '; the ticket is not valid.';
    RAISE e_not_usable;
  END IF;

  v_start := v_booking.booking_date + v_booking.start_hour / 24;
  v_end   := v_booking.booking_date + (v_booking.start_hour + v_booking.hours_booked) / 24;
  IF v_scan_time < v_start - fn_get_setting('CHECKIN_EARLY_MINUTES') / 1440 THEN
    v_msg := 'Too early: booking ' || v_booking.booking_id || ' starts at ' || TO_CHAR(v_start, 'YYYY-MM-DD HH24:MI') ||
             '. Check-in opens ' || fn_get_setting('CHECKIN_EARLY_MINUTES') || ' minutes before.';
    RAISE e_wrong_time;
  ELSIF v_scan_time >= v_end THEN
    v_msg := 'Booking ' || v_booking.booking_id || ' ended at ' || TO_CHAR(v_end, 'YYYY-MM-DD HH24:MI') ||
             '; the ticket can no longer be used.';
    RAISE e_wrong_time;
  END IF;

  UPDATE bookings SET status = 'Completed' WHERE booking_id = v_booking.booking_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_check_in;
    RAISE_APPLICATION_ERROR(-20030, 'No booking matches this ticket (booking ' || p_booking_id ||
                            ', customer ' || p_customer_id || ').');
  WHEN e_not_usable THEN
    ROLLBACK TO sp_check_in;
    RAISE_APPLICATION_ERROR(-20031, v_msg);
  WHEN e_wrong_time THEN
    ROLLBACK TO sp_check_in;
    RAISE_APPLICATION_ERROR(-20032, v_msg);
  WHEN OTHERS THEN
    ROLLBACK TO sp_check_in;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'prc_check_in_booking failed: ' || SQLERRM);
END prc_check_in_booking;
/
SHOW ERRORS PROCEDURE prc_check_in_booking

GRANT EXECUTE ON prc_check_in_booking TO ssfms_api_role;

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PRC_CHECK_IN_BOOKING';

SPOOL OFF
