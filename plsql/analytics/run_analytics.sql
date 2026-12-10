-- ============================================================
-- Script     : run_analytics.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Runs the five window-function analyses and records the results.
-- Run from plsql/analytics:  sqlplus /nolog @run_analytics.sql
-- Output is written to analytics_output.txt.

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SPOOL analytics_output.txt
SHOW USER
SHOW CON_NAME

PROMPT
PROMPT ===== a1: Which courts bring in the most money, overall and within their sport? =====
@@a1_court_income_rank.sql
PROMPT
PROMPT ===== a2: Is income growing month to month for each sport? =====
@@a2_monthly_income_trend.sql
PROMPT
PROMPT ===== a3: How fast does income build up over the quarter (running total, 4-week average)? =====
@@a3_weekly_running_income.sql
PROMPT
PROMPT ===== a4: Who are our most valuable customers? =====
@@a4_customer_value_segments.sql
PROMPT
PROMPT ===== a5: Which start hours are busiest / quietest on weekdays and weekends? =====
@@a5_hourly_demand.sql

SPOOL OFF
EXIT
