-- ============================================================
-- Script     : 03_test_sql_injection.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI tests: SQL injection.
-- First a deliberately UNSAFE version (string concatenation, written only inside this
-- test block, never installed) shows that the attacks really work. Then the same
-- inputs are sent to the installed pkg_secure_search, where they fail.
-- Only SELECTs run here; nothing is changed.
-- Run from tests/phase6:  sqlplus /nolog @03_test_sql_injection.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SPOOL 03_test_sql_injection_output.txt
SHOW USER
SHOW CON_NAME

DECLARE
  c_attack_value CONSTANT VARCHAR2(50) := 'x'' OR ''1''=''1';                -- x' OR '1'='1
  c_attack_sort  CONSTANT VARCHAR2(80) := 'customer_name; DROP TABLE courts';
  c_attack_sub   CONSTANT VARCHAR2(80) := '(SELECT MAX(holiday_name) FROM holidays)';
  c_attack_table CONSTANT VARCHAR2(80) := 'bookings WHERE 1=0';
  c_attack_union CONSTANT VARCHAR2(90) := 'courts HAVING 1=0 UNION ALL SELECT COUNT(*) FROM audit_log';
  v_num   NUMBER;
  v_total NUMBER;
  v_rc    SYS_REFCURSOR;

  -- Rows returned by a customer cursor.
  FUNCTION rows_of (p_rc IN OUT SYS_REFCURSOR) RETURN NUMBER IS
    v_id   customers.customer_id%TYPE;
    v_name customers.customer_name%TYPE;
    v_age  customers.age_group%TYPE;
    v_type customers.customer_type%TYPE;
    v_n    NUMBER := 0;
  BEGIN
    LOOP
      FETCH p_rc INTO v_id, v_name, v_age, v_type;
      EXIT WHEN p_rc%NOTFOUND;
      v_n := v_n + 1;
    END LOOP;
    CLOSE p_rc;
    RETURN v_n;
  END rows_of;

  -- UNSAFE on purpose: the user's text is glued into the SQL.
  FUNCTION unsafe_find (p_name VARCHAR2) RETURN NUMBER IS
    v_rc SYS_REFCURSOR;
  BEGIN
    OPEN v_rc FOR 'SELECT customer_id, customer_name, age_group, customer_type FROM customers ' ||
                  'WHERE customer_name = ''' || p_name || '''';
    RETURN rows_of(v_rc);
  END unsafe_find;

  -- UNSAFE on purpose: the table name is glued into the SQL.
  FUNCTION unsafe_count (p_table VARCHAR2) RETURN NUMBER IS
    v_n NUMBER;
  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || p_table INTO v_n;
    RETURN v_n;
  END unsafe_count;
BEGIN
  SELECT COUNT(*) INTO v_total FROM customers;

  -- =================================================================
  pkg_test_util.start_section('The threat: an UNSAFE concatenated query (test-only code)');
  pkg_test_util.check_num('J-01', 'Unsafe search for "' || c_attack_value || '" returns EVERY customer',
                          v_total, unsafe_find(c_attack_value));
  pkg_test_util.check_num('J-02', 'Unsafe count of "' || c_attack_table || '" is falsified to 0',
                          0, unsafe_count(c_attack_table));
  SELECT COUNT(*) INTO v_num FROM audit_log;
  pkg_test_util.check_num('J-03', 'Unsafe count via UNION reads the hidden AUDIT_LOG instead',
                          v_num, unsafe_count(c_attack_union));

  -- =================================================================
  pkg_test_util.start_section('The protection: pkg_secure_search (bind variables + whitelist + DBMS_ASSERT)');
  SELECT COUNT(*) INTO v_num FROM customers WHERE UPPER(customer_name) LIKE '%OTIENO%';
  v_rc := pkg_secure_search.find_customers('otieno');
  pkg_test_util.check_num('J-04', 'Normal: search "otieno" finds the same rows as plain SQL', v_num, rows_of(v_rc));
  v_rc := pkg_secure_search.find_customers('', 'customer_type');
  pkg_test_util.check_num('J-05', 'Normal: empty search, sorted by customer_type = all customers', v_total, rows_of(v_rc));
  v_rc := pkg_secure_search.find_customers(c_attack_value);
  pkg_test_util.check_num('J-06', 'Attack "' || c_attack_value || '" is just text: 0 rows', 0, rows_of(v_rc));
  BEGIN
    v_rc := pkg_secure_search.find_customers('a', c_attack_sort);
    pkg_test_util.no_error('J-07', 'Sort by "' || c_attack_sort || '"', 'ORA-20110', 'cursor opened');
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('J-07', 'Sort by "' || c_attack_sort || '"', 'ORA-20110', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_rc := pkg_secure_search.find_customers('a', c_attack_sub);
    pkg_test_util.no_error('J-08', 'Sort by a sub-query that reads HOLIDAYS', 'ORA-20110', 'cursor opened');
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('J-08', 'Sort by a sub-query that reads HOLIDAYS', 'ORA-20110', SQLCODE, SQLERRM);
  END;
  pkg_test_util.check_num('J-09', 'Normal: count_rows(''bookings'')', 4820, pkg_secure_search.count_rows('bookings'));
  BEGIN
    v_num := pkg_secure_search.count_rows(c_attack_table);
    pkg_test_util.no_error('J-10', 'Count "' || c_attack_table || '"', 'ORA-20111', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('J-10', 'Count "' || c_attack_table || '"', 'ORA-20111', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := pkg_secure_search.count_rows(c_attack_union);
    pkg_test_util.no_error('J-11', 'Count with UNION into AUDIT_LOG', 'ORA-20111', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('J-11', 'Count with UNION into AUDIT_LOG', 'ORA-20111', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_num := pkg_secure_search.count_rows('audit_log');
    pkg_test_util.no_error('J-12', 'Count a real table that is not on the whitelist (AUDIT_LOG)', 'ORA-20111', v_num);
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('J-12', 'Count a real table that is not on the whitelist (AUDIT_LOG)', 'ORA-20111', SQLCODE, SQLERRM);
  END;
  BEGIN
    v_rc := pkg_secure_search.find_customers(RPAD('a', 60, 'a'));
    pkg_test_util.no_error('J-13', 'Edge: 60-character search text (max 50)', 'ORA-20112', 'cursor opened');
  EXCEPTION WHEN OTHERS THEN
    pkg_test_util.check_error('J-13', 'Edge: 60-character search text (max 50)', 'ORA-20112', SQLCODE, SQLERRM);
  END;
  SELECT COUNT(*) INTO v_num FROM courts;
  pkg_test_util.check_num('J-14', 'COURTS still has its 10 rows after the attacks', 10, v_num);

  pkg_test_util.summary;
END;
/

SPOOL OFF
EXIT
