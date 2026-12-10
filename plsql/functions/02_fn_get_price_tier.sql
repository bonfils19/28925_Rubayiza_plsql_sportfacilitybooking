-- ============================================================
-- Script     : 02_fn_get_price_tier.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_get_price_tier  (LOOKUP)
-- Purpose    : Decides the price period of a session from its day and start hour:
--                Weekdays : before 11:00 OFFPEAK, from 17:00 PEAK, otherwise NORMAL
--                Weekends : 09:00-17:59 PEAK, otherwise NORMAL
--              The hour limits come from SSFMS_SETTINGS. The rule matches all 4,820
--              loaded bookings.
-- Called from: prc_create_booking, prc_reschedule_booking, SQL reports.
-- Errors     : ORA-20002  date missing, or start hour outside opening hours

CREATE OR REPLACE FUNCTION fn_get_price_tier (
  p_booking_date IN bookings.booking_date%TYPE,
  p_start_hour   IN bookings.start_hour%TYPE
) RETURN price_tiers.tier_id%TYPE
IS
  c_peak     CONSTANT price_tiers.tier_id%TYPE := 'PEAK';
  c_normal   CONSTANT price_tiers.tier_id%TYPE := 'NORMAL';
  c_offpeak  CONSTANT price_tiers.tier_id%TYPE := 'OFFPEAK';

  v_day_abbr VARCHAR2(3);
  v_tier_id  price_tiers.tier_id%TYPE;
  e_invalid_slot EXCEPTION;
BEGIN
  IF p_booking_date IS NULL OR p_start_hour IS NULL
     OR p_start_hour <  fn_get_setting('OPEN_HOUR')
     OR p_start_hour >= fn_get_setting('CLOSE_HOUR') THEN
    RAISE e_invalid_slot;
  END IF;

  -- NLS_DATE_LANGUAGE is fixed so the result does not depend on the client language.
  v_day_abbr := TO_CHAR(p_booking_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');

  IF v_day_abbr IN ('SAT', 'SUN') THEN
    IF p_start_hour >= fn_get_setting('WE_PEAK_FROM')
       AND p_start_hour < fn_get_setting('WE_PEAK_UNTIL') THEN
      v_tier_id := c_peak;
    ELSE
      v_tier_id := c_normal;
    END IF;
  ELSE
    IF p_start_hour < fn_get_setting('WD_OFFPEAK_UNTIL') THEN
      v_tier_id := c_offpeak;
    ELSIF p_start_hour >= fn_get_setting('WD_PEAK_FROM') THEN
      v_tier_id := c_peak;
    ELSE
      v_tier_id := c_normal;
    END IF;
  END IF;

  RETURN v_tier_id;
EXCEPTION
  WHEN e_invalid_slot THEN
    RAISE_APPLICATION_ERROR(-20002, 'Start hour ' || NVL(TO_CHAR(p_start_hour), '(none)') ||
      ' on ' || NVL(TO_CHAR(p_booking_date, 'YYYY-MM-DD'), '(no date)') ||
      ' is outside opening hours ' || fn_get_setting('OPEN_HOUR') || ':00-' ||
      fn_get_setting('CLOSE_HOUR') || ':00.');
END fn_get_price_tier;
/
SHOW ERRORS FUNCTION fn_get_price_tier
