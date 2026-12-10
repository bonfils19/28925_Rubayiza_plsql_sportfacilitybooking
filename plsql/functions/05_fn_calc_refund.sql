-- ============================================================
-- Script     : 05_fn_calc_refund.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Refund policy: cancelled >= 24 h before the start full refund, >= 2 h half, later nothing
-- (limits from SSFMS_SETTINGS). Based on the price charged, so package credit refunds 0.
-- Errors: ORA-20007 booking not found.

CREATE OR REPLACE FUNCTION fn_calc_refund (
  p_booking_id  IN bookings.booking_id%TYPE,
  p_cancel_time IN DATE DEFAULT SYSDATE
) RETURN payments.refund_amount%TYPE
IS
  v_booking       bookings%ROWTYPE;
  v_price_charged bookings.original_price%TYPE;
  v_hours_before  NUMBER;
BEGIN
  SELECT * INTO v_booking FROM bookings WHERE booking_id = p_booking_id;

  v_price_charged := v_booking.original_price - v_booking.discount_amount;
  -- DATE arithmetic gives days; x 24 gives hours between the cancellation and the start.
  v_hours_before  := ((v_booking.booking_date + v_booking.start_hour / 24) - NVL(p_cancel_time, SYSDATE)) * 24;

  IF v_hours_before >= fn_get_setting('FULL_REFUND_HOURS') THEN
    RETURN v_price_charged;
  ELSIF v_hours_before >= fn_get_setting('HALF_REFUND_HOURS') THEN
    RETURN ROUND(v_price_charged * fn_get_setting('HALF_REFUND_PCT'), 2);
  ELSE
    RETURN 0;
  END IF;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20007, 'Booking "' || p_booking_id || '" does not exist.');
END fn_calc_refund;
/
SHOW ERRORS FUNCTION fn_calc_refund
