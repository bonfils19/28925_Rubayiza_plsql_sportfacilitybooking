-- ============================================================
-- Script     : 04_fn_calc_discount.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_calc_discount  (CALCULATION)
-- Purpose    : Money taken off the original price for one discount category:
--                None           -> 0
--                Package Credit -> the whole price (paid with package hours)
--                Membership     -> price x plan discount % (monthly plans only)
--                Promo          -> price x promo code discount %
--              Percentages are read from PLANS and PROMO_CODES. Rounded to 2 decimals,
--              the same way the loaded data was.
-- Called from: prc_create_booking, prc_reschedule_booking, pkg_court_ops.change_court_rate.
-- Errors     : ORA-20006  negative or missing price
--              ORA-20009  unknown category, unknown plan/promo, or a package plan used
--                         as a membership

CREATE OR REPLACE FUNCTION fn_calc_discount (
  p_original_price    IN bookings.original_price%TYPE,
  p_discount_category IN bookings.discount_category%TYPE,
  p_plan_id           IN bookings.plan_id%TYPE    DEFAULT NULL,
  p_promo_code        IN bookings.promo_code%TYPE DEFAULT NULL
) RETURN bookings.discount_amount%TYPE
IS
  v_pct       plans.discount_pct%TYPE;
  v_plan_type plans.plan_type%TYPE;
  v_msg       VARCHAR2(200);
  e_bad_price EXCEPTION;
  e_bad_discount EXCEPTION;
BEGIN
  IF p_original_price IS NULL OR p_original_price < 0 THEN
    RAISE e_bad_price;
  END IF;

  CASE p_discount_category
    WHEN 'None' THEN
      RETURN 0;

    WHEN 'Package Credit' THEN
      RETURN p_original_price;

    WHEN 'Membership' THEN
      BEGIN
        SELECT plan_type, discount_pct INTO v_plan_type, v_pct FROM plans WHERE plan_id = p_plan_id;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          v_msg := 'Plan "' || p_plan_id || '" does not exist.';
          RAISE e_bad_discount;
      END;
      IF v_pct IS NULL THEN
        v_msg := 'Plan "' || p_plan_id || '" is a ' || v_plan_type || ' plan and gives no membership discount.';
        RAISE e_bad_discount;
      END IF;
      RETURN ROUND(p_original_price * v_pct, 2);

    WHEN 'Promo' THEN
      BEGIN
        SELECT discount_pct INTO v_pct FROM promo_codes WHERE promo_code = UPPER(p_promo_code);
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          v_msg := 'Promo code "' || p_promo_code || '" does not exist.';
          RAISE e_bad_discount;
      END;
      RETURN ROUND(p_original_price * v_pct, 2);

    ELSE
      v_msg := 'Discount category "' || p_discount_category || '" is not known.';
      RAISE e_bad_discount;
  END CASE;
EXCEPTION
  WHEN e_bad_price THEN
    RAISE_APPLICATION_ERROR(-20006, 'Original price must be zero or more (got ' ||
      NVL(TO_CHAR(p_original_price), 'nothing') || ').');
  WHEN e_bad_discount THEN
    RAISE_APPLICATION_ERROR(-20009, v_msg);
END fn_calc_discount;
/
SHOW ERRORS FUNCTION fn_calc_discount
