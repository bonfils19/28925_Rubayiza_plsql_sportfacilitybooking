-- ============================================================
-- Script     : 02_test_access_control.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI tests: who can do what (run with the REAL date, no simulation).
--   Part 1  SSFMS_STAFF (employee): weekday DML is denied by the triggers and logged
--           under the employee's own name; tables outside the role, AUDIT_LOG,
--           HOLIDAYS and pkg_clock are blocked by privileges.
--   Part 2  SSFMS_VIEWER (reporting): may read the report views only.
--   Part 3  GAEL_ADMIN reads the audit rows written for SSFMS_STAFF.
-- Each statement is echoed, followed by Oracle's answer. "EXPECTED" lines say what must
-- happen. The weekday results assume the script runs Monday-Friday (as recorded); on a
-- weekend the three DML statements in Part 1 are allowed instead and rolled back.
-- Run from tests/phase6:  sqlplus /nolog @02_test_access_control.sql

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SPOOL 02_test_access_control_output.txt

PROMPT ================================================================
PROMPT  Part 1: employee SSFMS_STAFF
PROMPT ================================================================
CONNECT ssfms_staff/"Staff#28925"@localhost:1521/c_28925_gael_ssfms_db
SHOW USER
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD Day', 'NLS_DATE_LANGUAGE=ENGLISH') AS real_today FROM dual;
SELECT role FROM session_roles;
SET ECHO OFF

PROMPT
PROMPT S-01 EXPECTED: allowed (SELECT is granted)
SELECT COUNT(*) AS bookings_visible FROM gael_admin.bookings;

PROMPT
PROMPT S-02 EXPECTED on a weekday: ORA-20100 INSERT on CUSTOMERS denied ... (trigger)
INSERT INTO gael_admin.customers (customer_id, customer_name, age_group, customer_type)
VALUES ('CUS001', 'Staff Test', '21-25', 'Individual');

PROMPT
PROMPT S-03 EXPECTED on a weekday: ORA-20100 UPDATE on BOOKINGS denied ... (compound trigger)
UPDATE gael_admin.bookings SET reminder_opened = 1 WHERE booking_id = 'BK00001';

PROMPT
PROMPT S-04 EXPECTED on a weekday: ORA-20100 DELETE on PAYMENTS denied ... (trigger)
DELETE FROM gael_admin.payments WHERE payment_id = 'PAY00001';

ROLLBACK;

PROMPT
PROMPT S-05 EXPECTED: ORA-01031 insufficient privileges (employee may only read COURTS)
UPDATE gael_admin.courts SET hourly_rate = 1 WHERE court_id = 'C01';

PROMPT
PROMPT S-06 EXPECTED: ORA-00942 (employee cannot read the audit log)
SELECT COUNT(*) FROM gael_admin.audit_log;

PROMPT
PROMPT S-07 EXPECTED: ORA-00942 (employee cannot delete audit rows to hide an attempt)
DELETE FROM gael_admin.audit_log;

PROMPT
PROMPT S-08 EXPECTED: ORA-00942 (employee cannot add or remove holidays)
INSERT INTO gael_admin.holidays VALUES (DATE '2026-12-11', 'Fake holiday');

PROMPT
PROMPT S-09 EXPECTED: PLS-00201 (employee cannot simulate a weekend to bypass the rule)
EXEC gael_admin.pkg_clock.set_test_date(DATE '2026-12-12')

PROMPT
PROMPT S-10 EXPECTED: allowed; an injection attempt through the secure search returns no rows
VARIABLE rc REFCURSOR
EXEC :rc := gael_admin.pkg_secure_search.find_customers('x'' OR ''1''=''1')
PRINT rc
SET ECHO OFF

PROMPT ================================================================
PROMPT  Part 2: reporting user SSFMS_VIEWER
PROMPT ================================================================
CONNECT ssfms_viewer/"Viewer#28925"@localhost:1521/c_28925_gael_ssfms_db
SHOW USER
SHOW CON_NAME
SELECT role FROM session_roles;
SET ECHO OFF

PROMPT
PROMPT V-01 EXPECTED: allowed (report view)
SELECT booking_month, total_bookings, income_kept FROM gael_admin.vw_monthly_income ORDER BY booking_month;

PROMPT
PROMPT V-02 EXPECTED: ORA-00942 (no access to the base table)
SELECT COUNT(*) FROM gael_admin.bookings;

PROMPT
PROMPT V-03 EXPECTED: ORA-00942 (no change rights at all)
INSERT INTO gael_admin.customers (customer_id, customer_name, age_group, customer_type)
VALUES ('CUV001', 'Viewer Test', '21-25', 'Individual');

PROMPT
PROMPT V-04 EXPECTED: ORA-01031 (the view is granted for SELECT only)
DELETE FROM gael_admin.vw_cancelled_bookings;

PROMPT
PROMPT V-05 EXPECTED: PLS-00201 (booking procedures are for employees only)
VARIABLE bk VARCHAR2(10)
VARIABLE pr NUMBER
EXEC gael_admin.prc_create_booking('CU0016', 'C01', SYSDATE + 7, 10, 1, 4, 'Card', :bk, :pr)
SET ECHO OFF

PROMPT ================================================================
PROMPT  Part 3: owner reads the audit rows written for SSFMS_STAFF
PROMPT ================================================================
CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SHOW USER
SHOW CON_NAME
COLUMN db_user    FORMAT A12
COLUMN table_name FORMAT A10
COLUMN operation  FORMAT A9
COLUMN result     FORMAT A8
COLUMN message    FORMAT A80 TRUNCATED
SELECT audit_id, db_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_time, date_simulated AS sim,
       table_name, operation, result, message
  FROM audit_log
 WHERE db_user = 'SSFMS_STAFF'
   AND action_time > SYSTIMESTAMP - INTERVAL '10' MINUTE
 ORDER BY audit_id;

PROMPT Note: S-05 to S-08 never reach a trigger. Oracle refuses them while checking
PROMPT privileges, before the statement runs, so they do not appear in AUDIT_LOG.

SPOOL OFF
EXIT
