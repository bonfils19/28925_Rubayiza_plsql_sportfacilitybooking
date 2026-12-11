-- ============================================================
-- Script     : 03_prc_book_online.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- prc_book_online: one call from the website books a court for an existing customer, or
-- registers a new customer and books in the same transaction. All or nothing: on any error
-- everything since the savepoint is undone. No COMMIT: the API commits after success.
-- It adds no rules of its own; prc_register_customer and prc_create_booking (booked via
-- 'Web') check everything, and the Phase VI triggers still apply.
-- Errors: ORA-20020 give either an existing customer ID or new customer details (not both,
--         not neither); other codes come from the called procedures.
-- Run through innovation_run_all.sql (connected as gael_admin).

SPOOL 03_prc_book_online_output.txt
SHOW USER

CREATE OR REPLACE PROCEDURE prc_book_online (
  p_customer_id     IN  customers.customer_id%TYPE,
  p_customer_name   IN  customers.customer_name%TYPE,
  p_age_group       IN  customers.age_group%TYPE,
  p_customer_type   IN  customers.customer_type%TYPE,
  p_court_id        IN  bookings.court_id%TYPE,
  p_booking_date    IN  bookings.booking_date%TYPE,
  p_start_hour      IN  bookings.start_hour%TYPE,
  p_hours_booked    IN  bookings.hours_booked%TYPE,
  p_players         IN  bookings.players%TYPE,
  p_payment_method  IN  payments.payment_method%TYPE,
  p_promo_code      IN  bookings.promo_code%TYPE,
  p_out_customer_id OUT customers.customer_id%TYPE,
  p_booking_id      OUT bookings.booking_id%TYPE,
  p_price_charged   OUT bookings.original_price%TYPE
)
IS
  v_customer_id customers.customer_id%TYPE := UPPER(TRIM(p_customer_id));
  e_customer_choice EXCEPTION;
BEGIN
  SAVEPOINT sp_book_online;

  IF (v_customer_id IS NULL) = (TRIM(p_customer_name) IS NULL) THEN
    RAISE e_customer_choice;
  END IF;

  IF v_customer_id IS NULL THEN
    prc_register_customer(p_customer_name, p_age_group, p_customer_type, v_customer_id);
  END IF;

  prc_create_booking(p_customer_id    => v_customer_id,
                     p_court_id       => p_court_id,
                     p_booking_date   => p_booking_date,
                     p_start_hour     => p_start_hour,
                     p_hours_booked   => p_hours_booked,
                     p_players        => p_players,
                     p_payment_method => p_payment_method,
                     p_booking_id     => p_booking_id,
                     p_price_charged  => p_price_charged,
                     p_booked_via     => 'Web',
                     p_promo_code     => p_promo_code);

  p_out_customer_id := v_customer_id;
EXCEPTION
  WHEN e_customer_choice THEN
    ROLLBACK TO sp_book_online;
    RAISE_APPLICATION_ERROR(-20020, 'Give either an existing customer ID or the details of a new customer, not both.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_book_online;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;   -- keep the clear message from the called procedure or trigger
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'prc_book_online failed: ' || SQLERRM);
END prc_book_online;
/
SHOW ERRORS PROCEDURE prc_book_online

SELECT object_name, object_type, status FROM user_objects WHERE object_name = 'PRC_BOOK_ONLINE';

SPOOL OFF
