-- ============================================================
-- Script     : 10_prc_reschedule_booking.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Procedure  : prc_reschedule_booking
-- Purpose    : Moves a booked session to another day/hour on the same court. If the
--              requested hour is taken, it moves forward hour by hour on that day and
--              takes the first free slot, then tells the caller where the booking went.
--              The price tier, original price and discount are worked out again for the
--              new time (same discount category, plan and promo code).
-- Parameters : p_booking_id        IN
--              p_new_date          IN OUT  requested date in, actual date out
--              p_new_start_hour    IN OUT  requested hour in, actual hour out
-- Transaction: one UPDATE, protected by SAVEPOINT sp_reschedule; the row is locked first.
--              The CALLER commits.
-- Errors     : ORA-20002 new date in the past / hour outside opening hours
--              ORA-20007 booking not found   ORA-20008 booking is not 'Booked'
--              ORA-20011 no free slot left on that day   ORA-20099 unexpected error

CREATE OR REPLACE PROCEDURE prc_reschedule_booking (
  p_booking_id     IN     bookings.booking_id%TYPE,
  p_new_date       IN OUT bookings.booking_date%TYPE,
  p_new_start_hour IN OUT bookings.start_hour%TYPE
)
IS
  v_booking        bookings%ROWTYPE;
  v_new_date       bookings.booking_date%TYPE := TRUNC(p_new_date);
  v_last_start     bookings.start_hour%TYPE;
  v_found_hour     bookings.start_hour%TYPE;
  v_tier_id        price_tiers.tier_id%TYPE;
  v_original_price bookings.original_price%TYPE;
  v_discount       bookings.discount_amount%TYPE;
  v_msg            VARCHAR2(300);

  e_past_date       EXCEPTION;
  e_not_movable     EXCEPTION;
  e_no_free_slot    EXCEPTION;
BEGIN
  SAVEPOINT sp_reschedule;

  SELECT * INTO v_booking FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

  IF v_booking.status <> 'Booked' THEN
    v_msg := 'Booking ' || p_booking_id || ' is ' || v_booking.status || ' and cannot be moved.';
    RAISE e_not_movable;
  END IF;
  IF v_new_date IS NULL OR v_new_date < TRUNC(SYSDATE) THEN
    RAISE e_past_date;
  END IF;

  -- Validates the requested hour (raises ORA-20002 if it is outside opening hours).
  v_tier_id := fn_get_price_tier(v_new_date, p_new_start_hour);

  -- Search from the requested hour to the last hour a session of this length can start.
  v_last_start := fn_get_setting('CLOSE_HOUR') - v_booking.hours_booked;
  FOR h IN p_new_start_hour .. v_last_start LOOP
    IF fn_is_slot_available(v_booking.court_id, v_new_date, h, v_booking.hours_booked,
                            p_ignore_booking_id => p_booking_id) = 'Y' THEN
      v_found_hour := h;
      EXIT;
    END IF;
  END LOOP;

  IF v_found_hour IS NULL THEN
    RAISE e_no_free_slot;
  END IF;

  v_tier_id        := fn_get_price_tier(v_new_date, v_found_hour);
  v_original_price := fn_calc_booking_price(v_booking.court_id, v_booking.hours_booked, v_tier_id);
  v_discount       := fn_calc_discount(v_original_price, v_booking.discount_category,
                                       v_booking.plan_id, v_booking.promo_code);

  UPDATE bookings
     SET booking_date    = v_new_date,
         start_hour      = v_found_hour,
         tier_id         = v_tier_id,
         original_price  = v_original_price,
         discount_amount = v_discount
   WHERE booking_id = p_booking_id;

  -- Tell the caller where the booking actually landed.
  p_new_date       := v_new_date;
  p_new_start_hour := v_found_hour;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_reschedule;
    RAISE_APPLICATION_ERROR(-20007, 'Booking "' || p_booking_id || '" does not exist.');
  WHEN e_not_movable THEN
    ROLLBACK TO sp_reschedule;
    RAISE_APPLICATION_ERROR(-20008, v_msg);
  WHEN e_past_date THEN
    ROLLBACK TO sp_reschedule;
    RAISE_APPLICATION_ERROR(-20002, 'New date ' || NVL(TO_CHAR(p_new_date, 'YYYY-MM-DD'), '(none)') ||
      ' is missing or in the past.');
  WHEN e_no_free_slot THEN
    ROLLBACK TO sp_reschedule;
    RAISE_APPLICATION_ERROR(-20011, 'Court ' || v_booking.court_id || ' has no free ' || v_booking.hours_booked ||
      '-hour slot on ' || TO_CHAR(v_new_date, 'YYYY-MM-DD') || ' from ' || p_new_start_hour ||
      ':00 onwards. Try another day.');
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_reschedule;
    RAISE_APPLICATION_ERROR(-20005, 'The new slot was just taken by another booking. Try again.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_reschedule;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'prc_reschedule_booking failed: ' || SQLERRM);
END prc_reschedule_booking;
/
SHOW ERRORS PROCEDURE prc_reschedule_booking
