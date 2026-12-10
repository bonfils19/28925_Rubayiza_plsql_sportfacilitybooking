-- ============================================================
-- Script     : 11_pkg_court_ops_spec.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Package    : pkg_court_ops (specification = the PUBLIC part)
-- Purpose    : Court-level operations for the venue manager. Each one works on a whole
--              court, so it can touch many bookings at once:
--                close_court_for_day  - court shut (maintenance, rain on an outdoor pitch):
--                                       cancel every booking on it that day with a full refund
--                change_court_rate    - new hourly rate; upcoming bookings are re-priced
--                                       when the new price is LOWER (price protection:
--                                       a customer never pays more than they were quoted)
--                court_occupancy_pct  - share of opening hours a court was booked
-- Hidden     : the explicit cursors, collection types, get_court and trace live only in
--              the body; other users cannot call them or depend on them.

CREATE OR REPLACE PACKAGE pkg_court_ops AUTHID DEFINER IS

  -- Cancels all 'Booked' sessions of one court on one day and refunds them in full.
  -- Uses an explicit cursor with BULK COLLECT ... LIMIT and FORALL.
  PROCEDURE close_court_for_day (
    p_court_id        IN  courts.court_id%TYPE,
    p_close_date      IN  bookings.booking_date%TYPE,
    p_reason          IN  bookings.cancel_reason%TYPE,
    p_cancelled_count OUT PLS_INTEGER,
    p_refund_total    OUT NUMBER
  );

  -- Sets a court's hourly rate and lowers the price of upcoming bookings if the new
  -- price is cheaper. Uses an explicit cursor with BULK COLLECT ... LIMIT and FORALL.
  PROCEDURE change_court_rate (
    p_court_id       IN  courts.court_id%TYPE,
    p_new_rate       IN  courts.hourly_rate%TYPE,
    p_repriced_count OUT PLS_INTEGER
  );

  -- Percentage (0-100, one decimal) of opening hours in the period that the court was
  -- booked (Booked, Completed or No-Show sessions). Can be used in SELECT.
  FUNCTION court_occupancy_pct (
    p_court_id  IN courts.court_id%TYPE,
    p_from_date IN DATE,
    p_to_date   IN DATE
  ) RETURN NUMBER;

END pkg_court_ops;
/
SHOW ERRORS PACKAGE pkg_court_ops
