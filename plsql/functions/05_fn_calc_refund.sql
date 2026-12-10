-- ============================================================
-- Script     : 05_fn_calc_refund.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_calc_refund  (CALCULATION)
-- Purpose    : Applies the refund policy to one booking for a given cancellation time:
--                cancelled >= FULL_REFUND_HOURS (24) before the start -> full refund
--                cancelled >= HALF_REFUND_HOURS (2)  before the start -> HALF_REFUND_PCT (50%)
--                later than that, or after the start                  -> nothing
--              The refund is a share of the price actually charged, so a package-credit
--              booking (charged 0) always returns 0.
-- Called from: prc_cancel_booking; can also be used in SELECT to preview a refund.
-- Errors     : ORA-20007  booking does not exist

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
