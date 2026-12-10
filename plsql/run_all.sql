-- ============================================================
-- Script     : run_all.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Installs every Phase V object in dependency order and proves that all of them compiled.
-- Run from the plsql folder:   cd plsql   then   sqlplus /nolog @run_all.sql
-- Output is written to run_all_output.txt.

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SPOOL run_all_output.txt
SHOW USER
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

PROMPT ===== 00 setup: settings table, sequences, Booked status =====
@@setup/00_settings_and_sequences.sql

PROMPT ===== Functions =====
@@functions/01_fn_get_setting.sql
@@functions/02_fn_get_price_tier.sql
@@functions/03_fn_calc_booking_price.sql
@@functions/04_fn_calc_discount.sql
@@functions/05_fn_calc_refund.sql
@@functions/06_fn_is_slot_available.sql

PROMPT ===== Procedures =====
@@procedures/07_prc_register_customer.sql
@@procedures/08_prc_create_booking.sql
@@procedures/09_prc_cancel_booking.sql
@@procedures/10_prc_reschedule_booking.sql

PROMPT ===== Package =====
@@packages/11_pkg_court_ops_spec.sql
@@packages/12_pkg_court_ops_body.sql

PROMPT ===== Compile check: every object must be VALID =====
COLUMN object_name FORMAT A26
COLUMN object_type FORMAT A14
SELECT object_name, object_type, status,
       TO_CHAR(last_ddl_time, 'YYYY-MM-DD HH24:MI') AS compiled_at
  FROM user_objects
 WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
 ORDER BY object_type, object_name;

PROMPT ===== Compile errors (expected: no rows selected) =====
COLUMN name FORMAT A26
COLUMN text FORMAT A100
SELECT name, type, line, position, text FROM user_errors ORDER BY name, type, sequence;

PROMPT ===== Invalid objects (expected: 0) =====
SELECT COUNT(*) AS invalid_objects FROM user_objects WHERE status <> 'VALID';

SPOOL OFF
EXIT
