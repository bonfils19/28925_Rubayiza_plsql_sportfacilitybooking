-- ============================================================
-- Script     : 12_pkg_court_ops_body.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Package    : pkg_court_ops (body = the code, including PRIVATE parts)
-- Bulk work  : A closed court can have up to 16 bookings a day, and a rate change can
--              touch every upcoming booking of a court. Instead of one SQL call per row,
--              rows are fetched BULK_FETCH_LIMIT at a time (BULK COLLECT ... LIMIT) and
--              written back with one FORALL per batch: far fewer switches between the
--              PL/SQL and SQL engines, and memory stays bounded.
-- Transaction: each public procedure sets a SAVEPOINT; on any error it closes its cursor,
--              rolls back to the savepoint and raises a clear message. The CALLER commits.
-- Errors     : ORA-20002 date in the past / bad period  ORA-20003 court not found
--              ORA-20006 reason missing or too long      ORA-20012 rate not positive
--              ORA-20099 unexpected error

CREATE OR REPLACE PACKAGE BODY pkg_court_ops IS

  -- ---------- PRIVATE collection types ----------
  TYPE t_id_tab     IS TABLE OF bookings.booking_id%TYPE;
  TYPE t_amount_tab IS TABLE OF bookings.original_price%TYPE;
  TYPE t_cat_tab    IS TABLE OF bookings.discount_category%TYPE;
  TYPE t_hours_tab  IS TABLE OF bookings.hours_booked%TYPE;
  TYPE t_tier_tab   IS TABLE OF bookings.tier_id%TYPE;
  TYPE t_plan_tab   IS TABLE OF bookings.plan_id%TYPE;
  TYPE t_promo_tab  IS TABLE OF bookings.promo_code%TYPE;

  -- ---------- PRIVATE explicit cursors ----------
  -- Active bookings of one court on one day; rows are locked until the caller commits.
  CURSOR c_day_bookings (cp_court_id courts.court_id%TYPE, cp_date DATE) IS
    SELECT booking_id,
           original_price - discount_amount AS price_charged,
           discount_category
      FROM bookings
     WHERE court_id     = cp_court_id
       AND booking_date = cp_date
       AND status       = 'Booked'
     ORDER BY start_hour
       FOR UPDATE OF status;

  -- Upcoming bookings of one court that may need a new price.
  CURSOR c_upcoming (cp_court_id courts.court_id%TYPE) IS
    SELECT booking_id, hours_booked, tier_id, discount_category, plan_id, promo_code
      FROM bookings
     WHERE court_id      = cp_court_id
       AND status        = 'Booked'
       AND booking_date >= TRUNC(SYSDATE)
       FOR UPDATE OF original_price;

  -- ---------- PRIVATE helpers ----------
  FUNCTION get_court (p_court_id IN courts.court_id%TYPE) RETURN courts%ROWTYPE IS
    v_court courts%ROWTYPE;
  BEGIN
    SELECT * INTO v_court FROM courts WHERE court_id = p_court_id;
    RETURN v_court;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20003, 'Court "' || p_court_id || '" does not exist.');
  END get_court;

  PROCEDURE trace (p_msg IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('[pkg_court_ops] ' || p_msg);
  END trace;

  -- ---------- PUBLIC ----------
  PROCEDURE close_court_for_day (
    p_court_id        IN  courts.court_id%TYPE,
    p_close_date      IN  bookings.booking_date%TYPE,
    p_reason          IN  bookings.cancel_reason%TYPE,
    p_cancelled_count OUT PLS_INTEGER,
    p_refund_total    OUT NUMBER
  ) IS
    v_court     courts%ROWTYPE;
    v_date      DATE := TRUNC(p_close_date);
    v_reason    bookings.cancel_reason%TYPE;
    v_limit     PLS_INTEGER;
    v_ids       t_id_tab;
    v_charged   t_amount_tab;
    v_cats      t_cat_tab;
    e_past_date      EXCEPTION;
    e_missing_reason EXCEPTION;
  BEGIN
    SAVEPOINT sp_close_court;
    p_cancelled_count := 0;
    p_refund_total    := 0;

    v_court := get_court(p_court_id);
    IF v_date IS NULL OR v_date < TRUNC(SYSDATE) THEN
      RAISE e_past_date;
    END IF;
    IF TRIM(p_reason) IS NULL THEN
      RAISE e_missing_reason;
    END IF;
    v_reason := 'Court closed: ' || TRIM(p_reason);   -- VALUE_ERROR if longer than the column
    v_limit  := fn_get_setting('BULK_FETCH_LIMIT');

    OPEN c_day_bookings(p_court_id, v_date);
    LOOP
      FETCH c_day_bookings BULK COLLECT INTO v_ids, v_charged, v_cats LIMIT v_limit;
      EXIT WHEN v_ids.COUNT = 0;

      FORALL i IN 1 .. v_ids.COUNT
        UPDATE bookings
           SET status = 'Cancelled', cancel_reason = v_reason
         WHERE booking_id = v_ids(i);

      -- The venue cancelled, so the customer gets back everything they paid.
      FORALL i IN 1 .. v_ids.COUNT
        UPDATE payments
           SET refund_amount  = v_charged(i),
               payment_status = CASE WHEN v_cats(i) = 'Package Credit' THEN 'Package Credit'
                                     ELSE 'Refunded' END
         WHERE booking_id = v_ids(i);

      p_cancelled_count := p_cancelled_count + v_ids.COUNT;
      FOR i IN 1 .. v_charged.COUNT LOOP
        p_refund_total := p_refund_total + v_charged(i);
      END LOOP;
    END LOOP;
    CLOSE c_day_bookings;

    trace(v_court.court_name || ' closed on ' || TO_CHAR(v_date, 'YYYY-MM-DD') || ': ' ||
          p_cancelled_count || ' booking(s) cancelled, ' || p_refund_total || ' refunded.');
  EXCEPTION
    WHEN e_past_date THEN
      ROLLBACK TO sp_close_court;
      RAISE_APPLICATION_ERROR(-20002, 'Close date ' || NVL(TO_CHAR(p_close_date, 'YYYY-MM-DD'), '(none)') ||
        ' is missing or in the past.');
    WHEN e_missing_reason THEN
      ROLLBACK TO sp_close_court;
      RAISE_APPLICATION_ERROR(-20006, 'A closing reason is required.');
    WHEN VALUE_ERROR THEN
      IF c_day_bookings%ISOPEN THEN CLOSE c_day_bookings; END IF;
      ROLLBACK TO sp_close_court;
      RAISE_APPLICATION_ERROR(-20006, 'Closing reason is too long: "Court closed: ' || TRIM(p_reason) ||
        '" must fit in 40 characters.');
    WHEN OTHERS THEN
      IF c_day_bookings%ISOPEN THEN CLOSE c_day_bookings; END IF;
      ROLLBACK TO sp_close_court;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(-20099, 'pkg_court_ops.close_court_for_day failed: ' || SQLERRM);
  END close_court_for_day;


  PROCEDURE change_court_rate (
    p_court_id       IN  courts.court_id%TYPE,
    p_new_rate       IN  courts.hourly_rate%TYPE,
    p_repriced_count OUT PLS_INTEGER
  ) IS
    v_court     courts%ROWTYPE;
    v_limit     PLS_INTEGER;
    v_ids       t_id_tab;
    v_hours     t_hours_tab;
    v_tiers     t_tier_tab;
    v_cats      t_cat_tab;
    v_plans     t_plan_tab;
    v_promos    t_promo_tab;
    v_prices    t_amount_tab := t_amount_tab();
    v_discounts t_amount_tab := t_amount_tab();
    e_bad_rate  EXCEPTION;
  BEGIN
    SAVEPOINT sp_change_rate;
    p_repriced_count := 0;

    v_court := get_court(p_court_id);
    IF p_new_rate IS NULL OR p_new_rate <= 0 THEN
      RAISE e_bad_rate;
    END IF;
    v_limit := fn_get_setting('BULK_FETCH_LIMIT');

    UPDATE courts SET hourly_rate = p_new_rate WHERE court_id = p_court_id;

    OPEN c_upcoming(p_court_id);
    LOOP
      FETCH c_upcoming BULK COLLECT INTO v_ids, v_hours, v_tiers, v_cats, v_plans, v_promos LIMIT v_limit;
      EXIT WHEN v_ids.COUNT = 0;

      -- New price and discount for each row (functions read the rate updated above).
      v_prices.DELETE;    v_prices.EXTEND(v_ids.COUNT);
      v_discounts.DELETE; v_discounts.EXTEND(v_ids.COUNT);
      FOR i IN 1 .. v_ids.COUNT LOOP
        v_prices(i)    := fn_calc_booking_price(p_court_id, v_hours(i), v_tiers(i));
        v_discounts(i) := fn_calc_discount(v_prices(i), v_cats(i), v_plans(i), v_promos(i));
      END LOOP;

      -- Price protection: only rows that become cheaper are changed.
      FORALL i IN 1 .. v_ids.COUNT
        UPDATE bookings
           SET original_price = v_prices(i), discount_amount = v_discounts(i)
         WHERE booking_id = v_ids(i)
           AND original_price > v_prices(i);

      p_repriced_count := p_repriced_count + SQL%ROWCOUNT;
    END LOOP;
    CLOSE c_upcoming;

    trace(v_court.court_name || ' rate ' || v_court.hourly_rate || ' -> ' || p_new_rate || ': ' ||
          p_repriced_count || ' upcoming booking(s) re-priced.');
  EXCEPTION
    WHEN e_bad_rate THEN
      ROLLBACK TO sp_change_rate;
      RAISE_APPLICATION_ERROR(-20012, 'Hourly rate must be greater than zero (got ' ||
        NVL(TO_CHAR(p_new_rate), 'nothing') || ').');
    WHEN OTHERS THEN
      IF c_upcoming%ISOPEN THEN CLOSE c_upcoming; END IF;
      ROLLBACK TO sp_change_rate;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(-20099, 'pkg_court_ops.change_court_rate failed: ' || SQLERRM);
  END change_court_rate;


  FUNCTION court_occupancy_pct (
    p_court_id  IN courts.court_id%TYPE,
    p_from_date IN DATE,
    p_to_date   IN DATE
  ) RETURN NUMBER IS
    v_court        courts%ROWTYPE;
    v_booked_hours NUMBER;
    v_open_hours   NUMBER;
    e_bad_period   EXCEPTION;
  BEGIN
    v_court := get_court(p_court_id);
    IF p_from_date IS NULL OR p_to_date IS NULL OR TRUNC(p_to_date) < TRUNC(p_from_date) THEN
      RAISE e_bad_period;
    END IF;

    SELECT NVL(SUM(hours_booked), 0)
      INTO v_booked_hours
      FROM bookings
     WHERE court_id = p_court_id
       AND booking_date BETWEEN TRUNC(p_from_date) AND TRUNC(p_to_date)
       AND status IN ('Booked', 'Completed', 'No-Show');

    v_open_hours := (TRUNC(p_to_date) - TRUNC(p_from_date) + 1)
                  * (fn_get_setting('CLOSE_HOUR') - fn_get_setting('OPEN_HOUR'));

    RETURN ROUND(v_booked_hours / v_open_hours * 100, 1);
  EXCEPTION
    WHEN e_bad_period THEN
      RAISE_APPLICATION_ERROR(-20002, 'Period is not valid: both dates are required and the end date (' ||
        NVL(TO_CHAR(p_to_date, 'YYYY-MM-DD'), 'none') || ') cannot be before the start date (' ||
        NVL(TO_CHAR(p_from_date, 'YYYY-MM-DD'), 'none') || ').');
  END court_occupancy_pct;

END pkg_court_ops;
/
SHOW ERRORS PACKAGE BODY pkg_court_ops
