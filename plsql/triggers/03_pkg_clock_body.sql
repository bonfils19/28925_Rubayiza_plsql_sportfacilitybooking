-- ============================================================
-- Script     : 03_pkg_clock_body.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Package    : pkg_clock (body). See 01_pkg_clock_spec.sql.

CREATE OR REPLACE PACKAGE BODY pkg_clock IS

  g_test_date DATE;   -- NULL = use the real date (per session)

  FUNCTION today RETURN DATE IS
  BEGIN
    RETURN NVL(g_test_date, TRUNC(SYSDATE));
  END today;

  FUNCTION is_simulated RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE WHEN g_test_date IS NULL THEN 'N' ELSE 'Y' END;
  END is_simulated;

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    -- $$PLSQL_UNIT_OWNER is the schema that owns this package (GAEL_ADMIN).
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> $$PLSQL_UNIT_OWNER THEN
      RAISE_APPLICATION_ERROR(-20105, 'Only the schema owner may simulate the date (testing only). ' ||
        'User ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ' is not allowed.');
    END IF;
    IF p_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20106, 'A test date is required; use clear_test_date to go back to the real date.');
    END IF;
    g_test_date := TRUNC(p_date);
    DBMS_OUTPUT.PUT_LINE('[pkg_clock] simulated date set to ' ||
      TO_CHAR(g_test_date, 'fmDay YYYY-MM-DD', 'NLS_DATE_LANGUAGE=ENGLISH'));
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
  END clear_test_date;

  FUNCTION next_open_day RETURN DATE IS
    v_day DATE := TRUNC(SYSDATE);
  BEGIN
    FOR i IN 0 .. 400 LOOP
      IF fn_dml_block_reason(v_day + i, v_day + i) IS NULL THEN
        RETURN v_day + i;
      END IF;
    END LOOP;
    RAISE_APPLICATION_ERROR(-20107, 'No open day found in the next 400 days. Check the HOLIDAYS table.');
  END next_open_day;

END pkg_clock;
/
SHOW ERRORS PACKAGE BODY pkg_clock
