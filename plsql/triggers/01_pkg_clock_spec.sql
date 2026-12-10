-- ============================================================
-- Script     : 01_pkg_clock_spec.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- The single source of "today" for the rule. For testing only, the owner can simulate a
-- date in their own session; audit rows record when that happens.

CREATE OR REPLACE PACKAGE pkg_clock AUTHID DEFINER IS

  FUNCTION today RETURN DATE;

  FUNCTION is_simulated RETURN VARCHAR2;

  -- Testing only: use p_date as "today" in this session. Owner only (ORA-20105).
  PROCEDURE set_test_date (p_date IN DATE);

  PROCEDURE clear_test_date;

  -- First date from the real today on which changes are allowed (not a weekday,
  -- not a holiday). Used to run the Phase V tests on a weekday.
  FUNCTION next_open_day RETURN DATE;

END pkg_clock;
/
SHOW ERRORS PACKAGE pkg_clock
