-- ============================================================
-- Script     : phase6_audit_queries.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI: queries on AUDIT_LOG and HOLIDAYS (owner only; employees cannot read them).
--   Q1  holidays of the upcoming month (the window the rule checks)
--   Q2  the 20 most recent attempts
--   Q3  every DENIED attempt with the user who tried
--   Q4  attempts by table, operation and result
--   Q5  attempts by user and result
--   Q6  real date vs simulated (test) date
--   Q7  allowed booking changes with row counts (compound trigger)
-- Read-only. Run from the queries folder:  sqlplus /nolog @phase6_audit_queries.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 220
SET PAGESIZE 200
SPOOL phase6_audit_queries_output.txt
SHOW USER
SHOW CON_NAME

COLUMN db_user      FORMAT A12
COLUMN os_user      FORMAT A20 TRUNCATED
COLUMN rule_date    FORMAT A14
COLUMN table_name   FORMAT A12
COLUMN operation    FORMAT A9
COLUMN result       FORMAT A8
COLUMN sim          FORMAT A3
COLUMN holiday_name FORMAT A30
COLUMN day_name     FORMAT A9
COLUMN message      FORMAT A90 TRUNCATED
COLUMN details      FORMAT A60 TRUNCATED

PROMPT
PROMPT Q1. Holidays in the upcoming month: [today, today + 1 month)
SELECT holiday_date, TO_CHAR(holiday_date, 'Day', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_name, holiday_name
  FROM holidays
 WHERE holiday_date >= TRUNC(SYSDATE)
   AND holiday_date <  ADD_MONTHS(TRUNC(SYSDATE), 1)
 ORDER BY holiday_date;

PROMPT
PROMPT Q2. The 20 most recent attempts
SELECT *
  FROM (SELECT audit_id, db_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_time,
               table_name, operation, result, rows_affected, message
          FROM audit_log
         ORDER BY audit_id DESC)
 WHERE ROWNUM <= 20
 ORDER BY audit_id;

PROMPT
PROMPT Q3. Every denied attempt, with the user who tried
SELECT audit_id, db_user, os_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS action_time,
       TO_CHAR(rule_date, 'YYYY-MM-DD Dy', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date,
       table_name, operation, message
  FROM audit_log
 WHERE result = 'DENIED'
 ORDER BY audit_id;

PROMPT
PROMPT Q4. Attempts by table, operation and result
SELECT table_name, operation,
       SUM(CASE WHEN result = 'ALLOWED' THEN 1 ELSE 0 END) AS allowed,
       SUM(CASE WHEN result = 'DENIED'  THEN 1 ELSE 0 END) AS denied,
       COUNT(*) AS total
  FROM audit_log
 GROUP BY ROLLUP (table_name, operation)
 ORDER BY table_name NULLS LAST, operation NULLS LAST;

PROMPT
PROMPT Q5. Attempts by user and result
SELECT db_user, result, COUNT(*) AS attempts,
       TO_CHAR(MIN(action_time), 'YYYY-MM-DD HH24:MI') AS first_try,
       TO_CHAR(MAX(action_time), 'YYYY-MM-DD HH24:MI') AS last_try
  FROM audit_log
 GROUP BY db_user, result
 ORDER BY db_user, result;

PROMPT
PROMPT Q6. Real date vs simulated test date (date_simulated = Y means pkg_clock was used)
SELECT date_simulated AS sim, TO_CHAR(rule_date, 'YYYY-MM-DD Dy', 'NLS_DATE_LANGUAGE=ENGLISH') AS rule_date,
       result, COUNT(*) AS attempts
  FROM audit_log
 GROUP BY date_simulated, rule_date, result
 ORDER BY date_simulated, rule_date, result;

PROMPT
PROMPT Q7. The 10 latest allowed BOOKINGS changes, with the rows each statement touched
SELECT *
  FROM (SELECT audit_id, db_user, operation, rows_affected, details
          FROM audit_log
         WHERE table_name = 'BOOKINGS' AND result = 'ALLOWED'
         ORDER BY audit_id DESC)
 WHERE ROWNUM <= 10
 ORDER BY audit_id;

SPOOL OFF
EXIT
