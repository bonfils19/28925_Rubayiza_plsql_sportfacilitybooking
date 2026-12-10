-- ============================================================
-- Script     : 01_pkg_clock_spec.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Package    : pkg_clock (specification)
-- Purpose    : The single source of "today" for the weekday/holiday rule.
--              Normally today = TRUNC(SYSDATE). For TESTING ONLY, the schema owner can
--              simulate another date in its own session, so weekend and holiday
--              behaviour can be shown on a normal weekday (report question 7).
-- Security   : - only the schema owner may call set_test_date (checked inside, and no
--                EXECUTE grant is given to any employee role);
--              - the simulated date lives in package state, so it affects only the
--                session that set it, and ends when that session ends;
--              - every audit row records whether the date was simulated.

CREATE OR REPLACE PACKAGE pkg_clock AUTHID DEFINER IS

  -- The date the rule is checked against (simulated date if set, else TRUNC(SYSDATE)).
  FUNCTION today RETURN DATE;

  -- 'Y' when this session uses a simulated date.
  FUNCTION is_simulated RETURN VARCHAR2;

  -- Testing only: use p_date as "today" in this session. Owner only (ORA-20105).
  PROCEDURE set_test_date (p_date IN DATE);

  -- Back to the real date.
  PROCEDURE clear_test_date;

  -- First date from the real today on which changes are allowed (not a weekday,
  -- not a holiday). Used to run the Phase V tests on a weekday.
  FUNCTION next_open_day RETURN DATE;

END pkg_clock;
/
SHOW ERRORS PACKAGE pkg_clock
