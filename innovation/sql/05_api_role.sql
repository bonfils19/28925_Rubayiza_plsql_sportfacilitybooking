-- ============================================================
-- Script     : 05_api_role.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- ssfms_api_role: everything the web API may do, and nothing more. SSFMS_API gets this role
-- only (the employee and reporting roles are revoked), so it has no table privileges: it can
-- only call procedures and functions and read views. Its password is not changed here.
-- Run through innovation_run_all.sql (connected as gael_admin).

SPOOL 05_api_role_output.txt
SHOW USER

DECLARE
  PROCEDURE run_ddl (p_sql VARCHAR2, p_ignore NUMBER) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE <> p_ignore THEN RAISE; END IF;
  END run_ddl;
BEGIN
  run_ddl('CREATE ROLE ssfms_api_role', -1921);                        -- role already exists
  run_ddl('REVOKE ssfms_employee  FROM ssfms_api', -1951);             -- role not granted
  run_ddl('REVOKE ssfms_reporting FROM ssfms_api', -1951);
  run_ddl('REVOKE SELECT ON ssfms_alerts FROM ssfms_api_role', -1927);   -- not granted (the view is used instead)
  FOR r IN (SELECT table_name, privilege FROM user_tab_privs
             WHERE grantee = 'SSFMS_API' AND grantor = USER) LOOP
    EXECUTE IMMEDIATE 'REVOKE ' || r.privilege || ' ON ' || DBMS_ASSERT.SIMPLE_SQL_NAME(r.table_name) || ' FROM ssfms_api';
  END LOOP;
END;
/

GRANT EXECUTE ON prc_book_online      TO ssfms_api_role;
GRANT EXECUTE ON prc_cancel_booking   TO ssfms_api_role;
GRANT EXECUTE ON fn_is_slot_available TO ssfms_api_role;
GRANT EXECUTE ON fn_dml_block_reason  TO ssfms_api_role;
GRANT EXECUTE ON pkg_secure_search    TO ssfms_api_role;
GRANT EXECUTE ON pkg_automation       TO ssfms_api_role;
GRANT SELECT ON vw_court_list         TO ssfms_api_role;
GRANT SELECT ON vw_customer_options   TO ssfms_api_role;
GRANT SELECT ON vw_booking_lookup     TO ssfms_api_role;
GRANT SELECT ON vw_dashboard_kpis     TO ssfms_api_role;
GRANT SELECT ON vw_monthly_income     TO ssfms_api_role;
GRANT SELECT ON vw_court_summary      TO ssfms_api_role;
GRANT SELECT ON vw_hourly_demand      TO ssfms_api_role;
GRANT SELECT ON vw_upcoming_bookings  TO ssfms_api_role;
GRANT SELECT ON vw_audit_daily        TO ssfms_api_role;
GRANT SELECT ON vw_audit_recent       TO ssfms_api_role;
GRANT SELECT ON vw_alerts             TO ssfms_api_role;

GRANT CREATE SESSION TO ssfms_api;
GRANT ssfms_api_role TO ssfms_api;

COLUMN granted_role FORMAT A20
COLUMN privilege FORMAT A16
COLUMN table_name FORMAT A24
SELECT granted_role, default_role FROM dba_role_privs WHERE grantee = 'SSFMS_API' ORDER BY granted_role;
SELECT privilege FROM dba_sys_privs WHERE grantee = 'SSFMS_API';
SELECT COUNT(*) AS direct_object_grants FROM dba_tab_privs WHERE grantee = 'SSFMS_API';
SELECT p.table_name, p.privilege, o.object_type
  FROM dba_tab_privs p
  JOIN user_objects o ON o.object_name = p.table_name
 WHERE p.grantee = 'SSFMS_API_ROLE' AND o.object_type <> 'PACKAGE BODY'
 ORDER BY o.object_type, p.table_name;
PROMPT Table privileges of SSFMS_API_ROLE (expected: no rows):
SELECT p.table_name, p.privilege
  FROM dba_tab_privs p
  JOIN user_tables t ON t.table_name = p.table_name
 WHERE p.grantee = 'SSFMS_API_ROLE';

SPOOL OFF
