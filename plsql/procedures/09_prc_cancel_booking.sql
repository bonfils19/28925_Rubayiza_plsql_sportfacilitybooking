-- ============================================================
-- Script     : 09_prc_cancel_booking.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Procedure  : prc_cancel_booking
-- Purpose    : A customer cancels a booked session. The booking becomes 'Cancelled' with
--              its reason, and the payment gets the refund from fn_calc_refund and the
--              matching status (Refunded / Partially Refunded / Paid / Package Credit).
-- Parameters : p_booking_id, p_cancel_reason  IN
--              p_refund_amount                OUT  money returned to the customer
--              p_cancel_time                  IN   when the customer cancelled (default now);
--                                                  lets tests and back-office staff record
--                                                  a cancellation received earlier
-- Transaction: booking UPDATE and payment UPDATE are one unit (SAVEPOINT sp_cancel_booking).
--              The booking row is locked (FOR UPDATE) so two cancellations of the same
--              booking cannot both pay a refund. The CALLER commits.
-- Errors     : ORA-20006 reason missing or too long   ORA-20007 booking or payment not found
--              ORA-20008 booking is not 'Booked' or the session has already started
--              ORA-20099 unexpected error

CREATE OR REPLACE PROCEDURE prc_cancel_booking (
  p_booking_id    IN  bookings.booking_id%TYPE,
  p_cancel_reason IN  bookings.cancel_reason%TYPE,
  p_refund_amount OUT payments.refund_amount%TYPE,
  p_cancel_time   IN  DATE DEFAULT SYSDATE
)
IS
  v_booking        bookings%ROWTYPE;
  v_reason         bookings.cancel_reason%TYPE;
  v_cancel_time    DATE := NVL(p_cancel_time, SYSDATE);
  v_price_charged  bookings.original_price%TYPE;
  v_refund         payments.refund_amount%TYPE;
  v_payment_status payments.payment_status%TYPE;
  v_msg            VARCHAR2(300);

  e_missing_reason EXCEPTION;
  e_not_cancellable EXCEPTION;
  e_payment_missing EXCEPTION;
BEGIN
  SAVEPOINT sp_cancel_booking;

  -- A reason longer than the column raises VALUE_ERROR here (handled below).
  v_reason := TRIM(p_cancel_reason);
  IF v_reason IS NULL THEN
    RAISE e_missing_reason;
  END IF;

  SELECT * INTO v_booking FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

  IF v_booking.status <> 'Booked' THEN
    v_msg := 'Booking ' || p_booking_id || ' is ' || v_booking.status || ' and can no longer be cancelled.';
    RAISE e_not_cancellable;
  END IF;
  IF v_cancel_time >= v_booking.booking_date + v_booking.start_hour / 24 THEN
    v_msg := 'Booking ' || p_booking_id || ' started at ' ||
             TO_CHAR(v_booking.booking_date + v_booking.start_hour / 24, 'YYYY-MM-DD HH24:MI') ||
             '; a session cannot be cancelled after it starts.';
    RAISE e_not_cancellable;
  END IF;

  v_price_charged := v_booking.original_price - v_booking.discount_amount;
  v_refund        := fn_calc_refund(p_booking_id, v_cancel_time);
  v_payment_status := CASE
                        WHEN v_booking.discount_category = 'Package Credit' THEN 'Package Credit'
                        WHEN v_refund = 0                                  THEN 'Paid'
                        WHEN v_refund >= v_price_charged                   THEN 'Refunded'
                        ELSE 'Partially Refunded'
                      END;

  UPDATE bookings
     SET status = 'Cancelled', cancel_reason = v_reason
   WHERE booking_id = p_booking_id;

  UPDATE payments
     SET refund_amount = v_refund, payment_status = v_payment_status
   WHERE booking_id = p_booking_id;

  IF SQL%ROWCOUNT = 0 THEN
    RAISE e_payment_missing;   -- undoes the booking update as well
  END IF;

  p_refund_amount := v_refund;
EXCEPTION
  WHEN e_missing_reason THEN
    ROLLBACK TO sp_cancel_booking;
    RAISE_APPLICATION_ERROR(-20006, 'A cancellation reason is required.');
  WHEN VALUE_ERROR THEN
    ROLLBACK TO sp_cancel_booking;
    RAISE_APPLICATION_ERROR(-20006, 'Cancellation reason is too long (max 40 characters).');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_cancel_booking;
    RAISE_APPLICATION_ERROR(-20007, 'Booking "' || p_booking_id || '" does not exist.');
  WHEN e_not_cancellable THEN
    ROLLBACK TO sp_cancel_booking;
    RAISE_APPLICATION_ERROR(-20008, v_msg);
  WHEN e_payment_missing THEN
    ROLLBACK TO sp_cancel_booking;
    RAISE_APPLICATION_ERROR(-20007, 'Booking ' || p_booking_id || ' has no payment row; nothing was cancelled.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_cancel_booking;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'prc_cancel_booking failed: ' || SQLERRM);
END prc_cancel_booking;
/
SHOW ERRORS PROCEDURE prc_cancel_booking
