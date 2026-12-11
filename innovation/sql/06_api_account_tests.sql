-- ============================================================
-- Script     : 06_api_account_tests.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Proves what SSFMS_API can and cannot do, connected exactly as the web API connects.
-- Run from innovation/sql:   sqlplus /nolog @06_api_account_tests.sql <ssfms_api_password>
-- Expected on a weekday: tables are invisible (ORA-00942), bookings are denied by the
-- Phase VI rule (ORA-20100), and the audit log shows the denials with module ssfms-web.

SET VERIFY OFF
CONNECT ssfms_api/&1@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SPOOL 06_api_account_tests_output.txt
SHOW USER
ALTER SESSION SET CURRENT_SCHEMA = GAEL_ADMIN;
EXEC DBMS_APPLICATION_INFO.SET_MODULE('ssfms-web', NULL)
SELECT TO_CHAR(SYSDATE, 'fmDay YYYY-MM-DD', 'NLS_DATE_LANGUAGE=ENGLISH') AS today, fn_dml_block_reason AS block_reason FROM dual;

PROMPT ===== Test 1: no direct table access (expected ORA-00942) =====
SELECT COUNT(*) FROM bookings;
INSERT INTO customers (customer_id, customer_name, age_group, customer_type) VALUES ('CU9999', 'Direct Insert', '26-35', 'Individual');

PROMPT ===== Test 2: views and functions work =====
SELECT COUNT(*) AS courts, MIN(court_id) AS first_court FROM vw_court_list;
SELECT fn_is_slot_available('C01', DATE '2026-12-12', 10, 1) AS c01_sat_10h_free FROM dual;
SELECT total_bookings, income_kept FROM vw_dashboard_kpis;

PROMPT ===== Test 3: SQL injection text is only data (expected 0 rows) =====
VARIABLE rc REFCURSOR
EXEC :rc := pkg_secure_search.find_customers('x'' OR 1=1--')
PRINT rc

PROMPT ===== Test 4: book for an existing customer on a weekday (expected ORA-20100) =====
DECLARE
  v_cust VARCHAR2(10); v_id VARCHAR2(10); v_price NUMBER;   -- plain types: SSFMS_API cannot see the tables
BEGIN
  prc_book_online('CU0016', NULL, NULL, NULL, 'C01', DATE '2026-12-12', 10, 1, 4, 'Card', NULL, v_cust, v_id, v_price);
  DBMS_OUTPUT.PUT_LINE('Booked ' || v_id || ' (unexpected on a weekday)');
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SUBSTR(SQLERRM, 1, 200));
END;
/

PROMPT ===== Test 5: new customer and booking on a weekday (expected ORA-20100 on CUSTOMERS, nothing saved) =====
DECLARE
  v_cust VARCHAR2(10); v_id VARCHAR2(10); v_price NUMBER;   -- plain types: SSFMS_API cannot see the tables
BEGIN
  prc_book_online(NULL, 'Web Test Customer', '26-35', 'Individual', 'C01', DATE '2026-12-12', 11, 1, 4, 'Card', NULL, v_cust, v_id, v_price);
  DBMS_OUTPUT.PUT_LINE('Booked ' || v_id || ' (unexpected on a weekday)');
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SUBSTR(SQLERRM, 1, 200));
END;
/

PROMPT ===== Test 6: customer ID and new details together (expected ORA-20020) =====
DECLARE
  v_cust VARCHAR2(10); v_id VARCHAR2(10); v_price NUMBER;   -- plain types: SSFMS_API cannot see the tables
BEGIN
  prc_book_online('CU0016', 'Someone Else', '26-35', 'Individual', 'C01', DATE '2026-12-12', 12, 1, 4, 'Card', NULL, v_cust, v_id, v_price);
EXCEPTION
  WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SUBSTR(SQLERRM, 1, 200));
END;
/

PROMPT ===== Test 7: the denials in the audit log, with the module =====
COLUMN db_user FORMAT A10
COLUMN module FORMAT A10
COLUMN table_name FORMAT A10
COLUMN message FORMAT A70
SELECT audit_id, db_user, module, table_name, operation, result, SUBSTR(message, 1, 70) AS message
  FROM vw_audit_recent
 WHERE db_user = 'SSFMS_API'
 ORDER BY audit_id DESC FETCH FIRST 3 ROWS ONLY;

SPOOL OFF
EXIT
