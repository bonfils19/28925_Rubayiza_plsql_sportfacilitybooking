-- ============================================================
-- Script     : 00_pkg_test_util.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Test helper used by every Phase V test script. Each check prints ONE line:
--   ID | test case | expected | actual | PASS/FAIL
-- so a reader can compare the expected result with the actual result directly.
-- For an error test the Oracle message the user would see is printed under the line.
-- summary prints how many checks passed and failed.

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db

CREATE OR REPLACE PACKAGE pkg_test_util IS
  PROCEDURE start_section (p_title IN VARCHAR2);
  PROCEDURE check_text  (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2);
  PROCEDURE check_num   (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN NUMBER,   p_actual IN NUMBER);
  PROCEDURE check_error (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected_code IN VARCHAR2,
                         p_sqlcode IN NUMBER, p_sqlerrm IN VARCHAR2);
  PROCEDURE no_error    (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected_code IN VARCHAR2, p_got IN VARCHAR2);
  PROCEDURE summary;
END pkg_test_util;
/
SHOW ERRORS PACKAGE pkg_test_util

CREATE OR REPLACE PACKAGE BODY pkg_test_util IS
  g_pass PLS_INTEGER := 0;
  g_fail PLS_INTEGER := 0;

  PROCEDURE print_line (p_id VARCHAR2, p_case VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2, p_ok BOOLEAN) IS
  BEGIN
    IF p_ok THEN g_pass := g_pass + 1; ELSE g_fail := g_fail + 1; END IF;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 7) || RPAD(SUBSTR(p_case, 1, 70), 71) ||
                         RPAD(NVL(p_expected, '(null)'), 37) || RPAD(NVL(p_actual, '(null)'), 37) ||
                         CASE WHEN p_ok THEN 'PASS' ELSE 'FAIL' END);
  END print_line;

  PROCEDURE start_section (p_title IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== ' || p_title || ' ===');
    DBMS_OUTPUT.PUT_LINE(RPAD('ID', 7) || RPAD('Test case', 71) || RPAD('Expected', 37) ||
                         RPAD('Actual', 37) || 'Result');
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 158, '-'));
  END start_section;

  PROCEDURE check_text (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN VARCHAR2, p_actual IN VARCHAR2) IS
  BEGIN
    print_line(p_id, p_case, p_expected, p_actual,
               (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL));
  END check_text;

  PROCEDURE check_num (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected IN NUMBER, p_actual IN NUMBER) IS
  BEGIN
    print_line(p_id, p_case, TO_CHAR(p_expected, 'FM999999990.00'), TO_CHAR(p_actual, 'FM999999990.00'),
               (p_expected = p_actual) OR (p_expected IS NULL AND p_actual IS NULL));
  END check_num;

  PROCEDURE check_error (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected_code IN VARCHAR2,
                         p_sqlcode IN NUMBER, p_sqlerrm IN VARCHAR2) IS
    v_actual VARCHAR2(12) := 'ORA-' || LPAD(ABS(p_sqlcode), 5, '0');
  BEGIN
    print_line(p_id, p_case, p_expected_code, v_actual, v_actual = p_expected_code);
    DBMS_OUTPUT.PUT_LINE(RPAD(' ', 7) || 'message: ' || REGEXP_SUBSTR(p_sqlerrm, '[^' || CHR(10) || ']+'));  -- first line = what the user sees
  END check_error;

  -- Called when a call that should have failed did not.
  PROCEDURE no_error (p_id IN VARCHAR2, p_case IN VARCHAR2, p_expected_code IN VARCHAR2, p_got IN VARCHAR2) IS
  BEGIN
    print_line(p_id, p_case, p_expected_code, 'no error: ' || p_got, FALSE);
  END no_error;

  PROCEDURE summary IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'SUMMARY: ' || g_pass || ' passed, ' || g_fail || ' failed, ' ||
                         (g_pass + g_fail) || ' checks.');
    g_pass := 0;
    g_fail := 0;
  END summary;
END pkg_test_util;
/
SHOW ERRORS PACKAGE BODY pkg_test_util
EXIT
