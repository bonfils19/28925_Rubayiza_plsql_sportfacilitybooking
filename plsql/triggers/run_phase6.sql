-- ============================================================
-- Script     : run_phase6.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Installs every Phase VI object in order and proves they compiled.
-- Needs the Phase V objects (plsql/run_all.sql) first.
-- Run from plsql/triggers:   sqlplus /nolog @run_phase6.sql      (writes run_phase6_output.txt)

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SPOOL run_phase6_output.txt
SHOW USER
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI Day', 'NLS_DATE_LANGUAGE=ENGLISH') AS run_at FROM dual;

PROMPT ===== 00 HOLIDAYS and AUDIT_LOG tables =====
@@00_holidays_and_audit_log.sql
PROMPT ===== 01-03 pkg_clock and fn_dml_block_reason =====
@@01_pkg_clock_spec.sql
@@02_fn_dml_block_reason.sql
@@03_pkg_clock_body.sql
PROMPT ===== 04 pkg_audit =====
@@04_pkg_audit.sql
PROMPT ===== 05 simple triggers =====
@@05_simple_triggers.sql
PROMPT ===== 06 compound trigger =====
@@06_trg_bookings_compound.sql
PROMPT ===== 07 pkg_secure_search =====
@@07_pkg_secure_search.sql
PROMPT ===== 08 roles, users and grants =====
@@08_security_roles_users.sql

PROMPT ===== Compile check: Phase VI objects =====
COLUMN object_name FORMAT A28
COLUMN object_type FORMAT A14
SELECT object_name, object_type, status
  FROM user_objects
 WHERE object_name IN ('PKG_CLOCK', 'FN_DML_BLOCK_REASON', 'PKG_AUDIT', 'PKG_SECURE_SEARCH')
    OR object_type = 'TRIGGER'
 ORDER BY object_type, object_name;

PROMPT ===== Triggers and the tables they protect =====
COLUMN trigger_name FORMAT A28
COLUMN table_name   FORMAT A12
COLUMN trigger_type FORMAT A16
COLUMN triggering_event FORMAT A28
SELECT trigger_name, table_name, trigger_type, triggering_event, status
  FROM user_triggers ORDER BY table_name;

PROMPT ===== Compile errors (expected: no rows selected) =====
SELECT name, type, line, position, text FROM user_errors ORDER BY name, type, sequence;

PROMPT ===== Invalid objects (expected: 0) =====
SELECT COUNT(*) AS invalid_objects FROM user_objects WHERE status <> 'VALID';

SPOOL OFF
EXIT
