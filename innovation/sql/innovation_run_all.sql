-- ============================================================
-- Script     : innovation_run_all.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Installs the Milestone 1 database additions for the web API, in order. Run it after
-- 01_innovation_setup.sql, from the innovation/sql folder:
--   sqlplus /nolog @innovation_run_all.sql <gael_admin_password>
-- Each script writes its own *_output.txt file.

SET VERIFY OFF
CONNECT gael_admin/&1@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON

@@02_audit_module.sql
@@03_prc_book_online.sql
@@04_api_views.sql
@@05_api_role.sql
@@07_max_hours.sql
@@08_prc_check_in.sql

EXIT
