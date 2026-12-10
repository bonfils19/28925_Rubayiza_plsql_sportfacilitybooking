-- ============================================================
-- Script     : 03_fn_calc_booking_price.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_calc_booking_price  (CALCULATION)
-- Purpose    : Price before discount = court hourly rate x hours x tier multiplier,
--              rounded to 2 decimals. Rates and multipliers are read from COURTS and
--              PRICE_TIERS, so a price change needs no code change.
-- Called from: prc_create_booking, prc_reschedule_booking, pkg_court_ops.change_court_rate.
-- Errors     : ORA-20003  court does not exist
--              ORA-20006  hours outside 1..MAX_HOURS_PER_BOOKING, or unknown price tier

CREATE OR REPLACE FUNCTION fn_calc_booking_price (
  p_court_id     IN courts.court_id%TYPE,
  p_hours_booked IN bookings.hours_booked%TYPE,
  p_tier_id      IN price_tiers.tier_id%TYPE
) RETURN bookings.original_price%TYPE
IS
  v_hourly_rate courts.hourly_rate%TYPE;
  v_multiplier  price_tiers.price_multiplier%TYPE;
  e_bad_hours   EXCEPTION;
  e_bad_tier    EXCEPTION;
BEGIN
  IF p_hours_booked IS NULL OR p_hours_booked < 1
     OR p_hours_booked > fn_get_setting('MAX_HOURS_PER_BOOKING') THEN
    RAISE e_bad_hours;
  END IF;

  SELECT hourly_rate INTO v_hourly_rate FROM courts WHERE court_id = p_court_id;

  BEGIN
    SELECT price_multiplier INTO v_multiplier FROM price_tiers WHERE tier_id = p_tier_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN RAISE e_bad_tier;
  END;

  RETURN ROUND(v_hourly_rate * p_hours_booked * v_multiplier, 2);
EXCEPTION
  WHEN e_bad_hours THEN
    RAISE_APPLICATION_ERROR(-20006, 'Hours booked must be between 1 and ' ||
      fn_get_setting('MAX_HOURS_PER_BOOKING') || ' (got ' || NVL(TO_CHAR(p_hours_booked), 'nothing') || ').');
  WHEN e_bad_tier THEN
    RAISE_APPLICATION_ERROR(-20006, 'Price tier "' || p_tier_id || '" does not exist.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Court "' || p_court_id || '" does not exist.');
END fn_calc_booking_price;
/
SHOW ERRORS FUNCTION fn_calc_booking_price
