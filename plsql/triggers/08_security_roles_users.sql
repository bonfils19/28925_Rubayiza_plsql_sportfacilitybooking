-- ============================================================
-- Script     : 08_security_roles_users.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI, Task 6: access control (least privilege, through roles).
--
--   Account        Role                Can do
--   -------------  ------------------  -----------------------------------------------
--   GAEL_ADMIN     owner (DBA)         owns all objects; maintains HOLIDAYS; reads AUDIT_LOG
--   SSFMS_STAFF    SSFMS_EMPLOYEE      employee: read all business tables; INSERT/UPDATE/
--                                      DELETE bookings, payments, customers (subject to the
--                                      weekday/holiday rule); run the booking procedures and
--                                      the secure search
--   SSFMS_VIEWER   SSFMS_REPORTING     read the 4 report views and use the secure search;
--                                      no table access, no changes
--
--   Nobody but the owner can touch AUDIT_LOG, HOLIDAYS, SSFMS_SETTINGS, pkg_clock or
--   pkg_audit, so an employee can neither hide an attempt nor change the rule.
--   The passwords below are TEST passwords for this local practice PDB only.
-- Safe to run more than once.

SET SERVEROUTPUT ON

DECLARE
  PROCEDURE run_ddl (p_sql VARCHAR2, p_ignore NUMBER) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE <> p_ignore THEN RAISE; END IF;   -- "already exists" is fine
  END run_ddl;
BEGIN
  run_ddl('CREATE ROLE ssfms_employee',  -1921);
  run_ddl('CREATE ROLE ssfms_reporting', -1921);
  run_ddl('CREATE USER ssfms_staff  IDENTIFIED BY "Staff#28925"  DEFAULT TABLESPACE ssfms_data', -1920);
  run_ddl('CREATE USER ssfms_viewer IDENTIFIED BY "Viewer#28925" DEFAULT TABLESPACE ssfms_data', -1920);
END;
/

-- ---------- Employee role ----------
GRANT SELECT ON courts      TO ssfms_employee;
GRANT SELECT ON price_tiers TO ssfms_employee;
GRANT SELECT ON plans       TO ssfms_employee;
GRANT SELECT ON promo_codes TO ssfms_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON customers TO ssfms_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON bookings  TO ssfms_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON payments  TO ssfms_employee;
GRANT EXECUTE ON prc_register_customer  TO ssfms_employee;
GRANT EXECUTE ON prc_create_booking     TO ssfms_employee;
GRANT EXECUTE ON prc_cancel_booking     TO ssfms_employee;
GRANT EXECUTE ON prc_reschedule_booking TO ssfms_employee;
GRANT EXECUTE ON fn_is_slot_available   TO ssfms_employee;
GRANT EXECUTE ON fn_calc_refund         TO ssfms_employee;
GRANT EXECUTE ON pkg_secure_search      TO ssfms_employee;

-- ---------- Reporting role ----------
GRANT SELECT ON vw_booking_details    TO ssfms_reporting;
GRANT SELECT ON vw_monthly_income     TO ssfms_reporting;
GRANT SELECT ON vw_court_summary      TO ssfms_reporting;
GRANT SELECT ON vw_cancelled_bookings TO ssfms_reporting;
GRANT EXECUTE ON pkg_secure_search    TO ssfms_reporting;

-- ---------- Users ----------
GRANT CREATE SESSION TO ssfms_staff;
GRANT CREATE SESSION TO ssfms_viewer;
GRANT ssfms_employee  TO ssfms_staff;
GRANT ssfms_reporting TO ssfms_viewer;

-- ---------- Evidence ----------
COLUMN grantee   FORMAT A16
COLUMN privilege FORMAT A10
COLUMN object    FORMAT A26
PROMPT Object privileges of the two roles:
SELECT grantee, table_name AS object, privilege
  FROM dba_tab_privs
 WHERE grantee IN ('SSFMS_EMPLOYEE', 'SSFMS_REPORTING')
 ORDER BY grantee, table_name, privilege;

PROMPT Users and their roles:
SELECT grantee, granted_role FROM dba_role_privs
 WHERE grantee IN ('SSFMS_STAFF', 'SSFMS_VIEWER') ORDER BY grantee;
