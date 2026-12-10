-- ============================================================
-- Script     : 08_prc_create_booking.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Procedure  : prc_create_booking
-- Purpose    : The main task of the app: a customer books a court for a future session.
--              It checks the customer, date, group size and free slot, works out the price
--              tier, original price and the one discount allowed, then saves the booking
--              (status 'Booked') AND its payment.
-- Parameters : IN      customer, court, date, start hour, hours, players, payment method,
--                      booked via, plan id OR promo code (optional)
--              OUT     p_booking_id     new BKnnnnn number
--                      p_price_charged  amount the customer pays (0 for package credit)
-- Rules      : - one discount per booking: package credit, monthly membership or promo
--              - Student Monthly plan only for Student customers
--              - WELCOME10   only on a customer's first booking
--              - OFFPEAK5    only for OFFPEAK sessions
--              - TEAMNIGHT10 only for TEAMNIGHT_HOURS-hour sessions with >= TEAMNIGHT_MIN_PLAYERS
--              - "Package Credit" payment only with a package plan
-- Transaction: booking + payment must both be saved or neither. SAVEPOINT sp_create_booking
--              is set first; any error rolls back to it, so nothing half-done is left.
--              The CALLER commits.
-- Errors     : ORA-20002 date in the past / outside opening hours  ORA-20003 court not found
--              ORA-20004 customer not found                        ORA-20005 slot taken
--              ORA-20006 invalid input value                       ORA-20009 discount not allowed
--              ORA-20099 unexpected error

CREATE OR REPLACE PROCEDURE prc_create_booking (
  p_customer_id    IN  bookings.customer_id%TYPE,
  p_court_id       IN  bookings.court_id%TYPE,
  p_booking_date   IN  bookings.booking_date%TYPE,
  p_start_hour     IN  bookings.start_hour%TYPE,
  p_hours_booked   IN  bookings.hours_booked%TYPE,
  p_players        IN  bookings.players%TYPE,
  p_payment_method IN  payments.payment_method%TYPE,
  p_booking_id     OUT bookings.booking_id%TYPE,
  p_price_charged  OUT bookings.original_price%TYPE,
  p_booked_via     IN  bookings.booked_via%TYPE DEFAULT 'Mobile App',
  p_plan_id        IN  bookings.plan_id%TYPE    DEFAULT NULL,
  p_promo_code     IN  bookings.promo_code%TYPE DEFAULT NULL
)
IS
  v_booking_date   bookings.booking_date%TYPE      := TRUNC(p_booking_date);
  v_promo_code     bookings.promo_code%TYPE        := UPPER(TRIM(p_promo_code));
  v_category       bookings.discount_category%TYPE := 'None';
  v_payment_method payments.payment_method%TYPE    := p_payment_method;
  v_payment_status payments.payment_status%TYPE    := 'Paid';
  v_customer_type  customers.customer_type%TYPE;
  v_plan           plans%ROWTYPE;
  v_tier_id        price_tiers.tier_id%TYPE;
  v_original_price bookings.original_price%TYPE;
  v_discount       bookings.discount_amount%TYPE;
  v_booking_no     NUMBER;
  v_booking_id     bookings.booking_id%TYPE;
  v_prior_bookings PLS_INTEGER;
  v_msg            VARCHAR2(300);

  e_customer_not_found EXCEPTION;
  e_past_date          EXCEPTION;
  e_invalid_input      EXCEPTION;
  e_slot_taken         EXCEPTION;
  e_invalid_discount   EXCEPTION;
  e_check_violation    EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violation, -2290);
BEGIN
  SAVEPOINT sp_create_booking;

  -- 1. The customer must exist; their type is needed for the Student plan rule.
  BEGIN
    SELECT customer_type INTO v_customer_type FROM customers WHERE customer_id = p_customer_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN RAISE e_customer_not_found;
  END;

  -- 2. Only today or later, and a sensible group size.
  IF v_booking_date IS NULL OR v_booking_date < TRUNC(SYSDATE) THEN
    RAISE e_past_date;
  END IF;
  IF p_players IS NULL OR p_players < 1 OR p_players > fn_get_setting('MAX_PLAYERS') THEN
    v_msg := 'Players must be between 1 and ' || fn_get_setting('MAX_PLAYERS') ||
             ' (got ' || NVL(TO_CHAR(p_players), 'nothing') || ').';
    RAISE e_invalid_input;
  END IF;

  -- 3. The court must be free for the whole session. This call also rejects an unknown
  --    court, wrong number of hours and a session outside opening hours.
  IF fn_is_slot_available(p_court_id, v_booking_date, p_start_hour, p_hours_booked) = 'N' THEN
    RAISE e_slot_taken;
  END IF;

  -- 4. Price before discount.
  v_tier_id        := fn_get_price_tier(v_booking_date, p_start_hour);
  v_original_price := fn_calc_booking_price(p_court_id, p_hours_booked, v_tier_id);

  -- 5. Decide the single discount and check that the customer may use it.
  IF p_plan_id IS NOT NULL AND v_promo_code IS NOT NULL THEN
    v_msg := 'Only one discount per booking: use the plan or the promo code, not both.';
    RAISE e_invalid_discount;
  END IF;

  IF p_plan_id IS NOT NULL THEN
    BEGIN
      SELECT * INTO v_plan FROM plans WHERE plan_id = p_plan_id;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        v_msg := 'Plan "' || p_plan_id || '" does not exist.';
        RAISE e_invalid_discount;
    END;
    IF v_plan.plan_name LIKE 'Student%' AND v_customer_type <> 'Student' THEN
      v_msg := v_plan.plan_name || ' is only for Student customers; ' || p_customer_id ||
               ' is ' || v_customer_type || '.';
      RAISE e_invalid_discount;
    END IF;
    v_category := CASE v_plan.plan_type WHEN 'Package' THEN 'Package Credit' ELSE 'Membership' END;

  ELSIF v_promo_code IS NOT NULL THEN
    v_category := 'Promo';
    CASE v_promo_code
      WHEN 'WELCOME10' THEN
        SELECT COUNT(*) INTO v_prior_bookings FROM bookings WHERE customer_id = p_customer_id;
        IF v_prior_bookings > 0 THEN
          v_msg := 'WELCOME10 is only for a new customer''s first booking; ' || p_customer_id ||
                   ' already has ' || v_prior_bookings || '.';
          RAISE e_invalid_discount;
        END IF;
      WHEN 'OFFPEAK5' THEN
        IF v_tier_id <> 'OFFPEAK' THEN
          v_msg := 'OFFPEAK5 is only valid for off-peak sessions; this one is ' || v_tier_id || '.';
          RAISE e_invalid_discount;
        END IF;
      WHEN 'TEAMNIGHT10' THEN
        IF p_hours_booked <> fn_get_setting('TEAMNIGHT_HOURS')
           OR p_players < fn_get_setting('TEAMNIGHT_MIN_PLAYERS') THEN
          v_msg := 'TEAMNIGHT10 needs a ' || fn_get_setting('TEAMNIGHT_HOURS') || '-hour booking with at least ' ||
                   fn_get_setting('TEAMNIGHT_MIN_PLAYERS') || ' players.';
          RAISE e_invalid_discount;
        END IF;
      ELSE
        NULL;   -- any other code: fn_calc_discount checks that it exists
    END CASE;
  END IF;

  v_discount := fn_calc_discount(v_original_price, v_category, p_plan_id, v_promo_code);

  -- 6. Payment: package hours replace money.
  IF v_category = 'Package Credit' THEN
    v_payment_method := 'Package Credit';
    v_payment_status := 'Package Credit';
  ELSIF p_payment_method = 'Package Credit' THEN
    v_msg := 'Payment by Package Credit needs a package plan (plan_id).';
    RAISE e_invalid_discount;
  END IF;

  -- 7. Save booking and payment as one unit. Payment number shares the booking digits.
  v_booking_no := seq_booking_no.NEXTVAL;
  v_booking_id := 'BK' || LPAD(v_booking_no, 5, '0');

  INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id,
                        booked_via, players, status, cancel_reason, tier_id, original_price,
                        discount_category, promo_code, plan_id, discount_amount, reminder_opened)
  VALUES (v_booking_id, v_booking_date, p_start_hour, p_hours_booked, p_court_id, p_customer_id,
          p_booked_via, p_players, 'Booked', NULL, v_tier_id, v_original_price,
          v_category, CASE WHEN v_category = 'Promo' THEN v_promo_code END, p_plan_id, v_discount, 0);

  INSERT INTO payments (payment_id, booking_id, payment_method, payment_status, refund_amount)
  VALUES ('PAY' || LPAD(v_booking_no, 5, '0'), v_booking_id, v_payment_method, v_payment_status, 0);

  p_booking_id    := v_booking_id;
  p_price_charged := v_original_price - v_discount;
EXCEPTION
  WHEN e_customer_not_found THEN
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20004, 'Customer "' || p_customer_id || '" does not exist.');
  WHEN e_past_date THEN
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20002, 'Booking date ' || NVL(TO_CHAR(p_booking_date, 'YYYY-MM-DD'), '(none)') ||
      ' is missing or in the past. Book today or later.');
  WHEN e_invalid_input THEN
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20006, v_msg);
  WHEN e_slot_taken THEN
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20005, 'Court ' || p_court_id || ' is already booked between ' || p_start_hour ||
      ':00 and ' || (p_start_hour + p_hours_booked) || ':00 on ' || TO_CHAR(v_booking_date, 'YYYY-MM-DD') ||
      '. Choose another time or court.');
  WHEN e_invalid_discount THEN
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20009, v_msg);
  WHEN DUP_VAL_ON_INDEX THEN
    -- Another session took the same court and hour between our check and our insert.
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20005, 'This slot was just taken by another booking. Choose another time.');
  WHEN e_check_violation THEN
    ROLLBACK TO sp_create_booking;
    RAISE_APPLICATION_ERROR(-20006, 'Booked via must be Mobile App or Web and payment method must be Card, ' ||
      'Mobile Money or Digital Wallet. Oracle said: ' || SQLERRM);
  WHEN OTHERS THEN
    ROLLBACK TO sp_create_booking;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;   -- already a clear message from one of the functions
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'prc_create_booking failed: ' || SQLERRM);
END prc_create_booking;
/
SHOW ERRORS PROCEDURE prc_create_booking
