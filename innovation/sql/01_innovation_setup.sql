-- ============================================================
-- Script     : 01_innovation_setup.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VII innovation, database side (safe to run more than once):
--   1. SSFMS_ALERTS table and the alert settings
--   2. pkg_automation: alert generator and weekend close-out of finished sessions
--   3. DBMS_SCHEDULER jobs that run them automatically
--   4. read-only views used by the web API
--   5. SSFMS_API, the account the web API connects with (its privileges: 05_api_role.sql)
-- Passwords are passed as arguments, never stored in the script:
--   sqlplus /nolog @01_innovation_setup.sql <gael_admin_password> <new_ssfms_api_password>

SET VERIFY OFF
CONNECT gael_admin/&1@localhost:1521/c_28925_gael_ssfms_db
SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SPOOL 01_innovation_setup_output.txt
SHOW USER
SHOW CON_NAME

PROMPT ===== 1. Alerts table and settings =====
DECLARE
  v_n NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_n FROM user_tables WHERE table_name = 'SSFMS_ALERTS';
  IF v_n = 0 THEN
    EXECUTE IMMEDIATE q'[
      CREATE TABLE ssfms_alerts (
        alert_id    NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_ssfms_alerts PRIMARY KEY,
        created_at  TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
        alert_type  VARCHAR2(30)  NOT NULL,
        severity    VARCHAR2(5)   NOT NULL CONSTRAINT ck_ssfms_alerts_severity CHECK (severity IN ('INFO', 'WARN', 'HIGH')),
        message     VARCHAR2(400) NOT NULL,
        source      VARCHAR2(40)  NOT NULL
      )]';
    EXECUTE IMMEDIATE 'CREATE INDEX idx_ssfms_alerts_time ON ssfms_alerts (created_at)';
  END IF;
END;
/

MERGE INTO ssfms_settings s
USING (
  SELECT 'ALERT_DENIED_THRESHOLD' k, 3 v,  'Alert when one user has this many denied changes in 24 hours' d FROM dual UNION ALL
  SELECT 'ALERT_HOLIDAY_DAYS',       7,    'Warn about public holidays this many days ahead'                FROM dual UNION ALL
  SELECT 'ALERT_LOW_DEMAND_PCT',     10,   'Low-demand alert when less than this % of court hours is booked' FROM dual
) n
ON (s.setting_key = n.k)
WHEN NOT MATCHED THEN INSERT (setting_key, setting_value, description) VALUES (n.k, n.v, n.d);
COMMIT;

PROMPT ===== 2. pkg_automation =====
CREATE OR REPLACE PACKAGE pkg_automation AUTHID DEFINER IS
  -- Scans the audit log, holidays and bookings and writes new alerts (once per day each).
  PROCEDURE generate_alerts (p_source IN VARCHAR2 DEFAULT 'SCHEDULER');
  -- Marks sessions that have already ended as Completed. It changes BOOKINGS, so the
  -- Phase VI rule applies: on a weekday or holiday it is denied, and an alert says so.
  PROCEDURE close_out_past_sessions (p_source IN VARCHAR2 DEFAULT 'SCHEDULER');
  -- Status and last run of the two SSFMS jobs (definer rights, so the web account can see them).
  FUNCTION job_status RETURN SYS_REFCURSOR;
END pkg_automation;
/
SHOW ERRORS PACKAGE pkg_automation

CREATE OR REPLACE PACKAGE BODY pkg_automation IS

  -- Adds an alert unless the same one was already raised today. Commits nothing.
  PROCEDURE add_alert (p_type VARCHAR2, p_severity VARCHAR2, p_message VARCHAR2, p_source VARCHAR2) IS
  BEGIN
    INSERT INTO ssfms_alerts (alert_type, severity, message, source)
    SELECT p_type, p_severity, SUBSTR(p_message, 1, 400), p_source FROM dual
     WHERE NOT EXISTS (SELECT 1 FROM ssfms_alerts
                        WHERE alert_type = p_type AND message = SUBSTR(p_message, 1, 400)
                          AND created_at >= TRUNC(SYSTIMESTAMP));
  END add_alert;

  PROCEDURE generate_alerts (p_source IN VARCHAR2 DEFAULT 'SCHEDULER') IS
    v_open_hours NUMBER := fn_get_setting('CLOSE_HOUR') - fn_get_setting('OPEN_HOUR');
    v_courts     NUMBER;
    v_overdue    NUMBER;
  BEGIN
    FOR r IN (SELECT db_user, COUNT(*) AS denied,
                     LISTAGG(DISTINCT table_name, ', ') WITHIN GROUP (ORDER BY table_name) AS tables
                FROM audit_log
               WHERE result = 'DENIED' AND action_time >= SYSTIMESTAMP - INTERVAL '1' DAY
               GROUP BY db_user
              HAVING COUNT(*) >= fn_get_setting('ALERT_DENIED_THRESHOLD')) LOOP
      add_alert('DENIED_ATTEMPTS', 'HIGH',
                r.db_user || ' had ' || r.denied || ' denied changes in the last 24 hours (' || r.tables || ').',
                p_source);
    END LOOP;

    FOR r IN (SELECT holiday_date, holiday_name FROM holidays
               WHERE holiday_date >= TRUNC(SYSDATE)
                 AND holiday_date <  TRUNC(SYSDATE) + fn_get_setting('ALERT_HOLIDAY_DAYS')
               ORDER BY holiday_date) LOOP
      add_alert('HOLIDAY_AHEAD', 'INFO',
                r.holiday_name || ' on ' || TO_CHAR(r.holiday_date, 'Dy DD Mon YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') ||
                ': no data changes allowed that day.', p_source);
    END LOOP;

    SELECT COUNT(*) INTO v_courts FROM courts;
    FOR r IN (SELECT d.day, NVL(SUM(b.hours_booked), 0) AS hours
                FROM (SELECT TRUNC(SYSDATE) + LEVEL AS day FROM dual CONNECT BY LEVEL <= 7) d
                LEFT JOIN bookings b ON b.booking_date = d.day AND b.status = 'Booked'
               GROUP BY d.day
              HAVING NVL(SUM(b.hours_booked), 0) * 100 < fn_get_setting('ALERT_LOW_DEMAND_PCT') * v_courts * v_open_hours
               ORDER BY d.day) LOOP
      add_alert('LOW_DEMAND', 'INFO',
                'Low demand on ' || TO_CHAR(r.day, 'Dy DD Mon', 'NLS_DATE_LANGUAGE=ENGLISH') || ': ' || r.hours ||
                ' of ' || v_courts * v_open_hours || ' court hours booked. Consider promoting OFFPEAK5.', p_source);
    END LOOP;

    SELECT COUNT(*) INTO v_overdue FROM bookings
     WHERE status = 'Booked' AND booking_date + (start_hour + hours_booked) / 24 <= SYSDATE;
    IF v_overdue > 0 THEN
      add_alert('OVERDUE_SESSIONS', 'WARN',
                v_overdue || ' session(s) have ended but are still Booked; the weekend close-out job will complete them.',
                p_source);
    END IF;
    COMMIT;
  END generate_alerts;

  PROCEDURE close_out_past_sessions (p_source IN VARCHAR2 DEFAULT 'SCHEDULER') IS
    v_rows NUMBER;
  BEGIN
    UPDATE bookings SET status = 'Completed'
     WHERE status = 'Booked' AND booking_date + (start_hour + hours_booked) / 24 <= SYSDATE;
    v_rows := SQL%ROWCOUNT;
    add_alert('CLOSE_OUT', 'INFO', 'Weekend close-out completed ' || v_rows || ' finished session(s).', p_source);
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      IF SQLCODE IN (-20100, -20101) THEN
        add_alert('CLOSE_OUT_BLOCKED', 'WARN',
                  'Close-out postponed by the Phase VI rule: ' || REGEXP_SUBSTR(SQLERRM, '[^' || CHR(10) || ']+'), p_source);
        COMMIT;
      ELSE
        RAISE;
      END IF;
  END close_out_past_sessions;

  FUNCTION job_status RETURN SYS_REFCURSOR IS
    v_rc SYS_REFCURSOR;
  BEGIN
    OPEN v_rc FOR
      SELECT j.job_name, j.state, j.repeat_interval,
             TO_CHAR(j.next_run_date, 'YYYY-MM-DD HH24:MI') AS next_run,
             TO_CHAR(j.last_start_date, 'YYYY-MM-DD HH24:MI') AS last_run,
             (SELECT MAX(d.status) KEEP (DENSE_RANK LAST ORDER BY d.log_id) FROM user_scheduler_job_run_details d
               WHERE d.job_name = j.job_name) AS last_status,
             j.run_count, j.comments
        FROM user_scheduler_jobs j
       WHERE j.job_name LIKE 'SSFMS%'
       ORDER BY j.job_name;
    RETURN v_rc;
  END job_status;

END pkg_automation;
/
SHOW ERRORS PACKAGE BODY pkg_automation

PROMPT ===== 3. Scheduler jobs =====
DECLARE
  PROCEDURE recreate (p_name VARCHAR2, p_action VARCHAR2, p_interval VARCHAR2, p_comment VARCHAR2) IS
  BEGIN
    BEGIN
      DBMS_SCHEDULER.DROP_JOB(p_name, force => TRUE);
    EXCEPTION WHEN OTHERS THEN
      IF SQLCODE <> -27475 THEN RAISE; END IF;   -- job does not exist yet
    END;
    -- start_date carries the server's time zone (+02:00); without it the scheduler's
    -- default time zone (US/Mountain on this install) would shift every run.
    DBMS_SCHEDULER.CREATE_JOB(job_name => p_name, job_type => 'STORED_PROCEDURE', job_action => p_action,
                              start_date => SYSTIMESTAMP, repeat_interval => p_interval,
                              enabled => TRUE, comments => p_comment);
  END recreate;
BEGIN
  recreate('SSFMS_JOB_ALERTS', 'PKG_AUTOMATION.GENERATE_ALERTS', 'FREQ=HOURLY;BYMINUTE=0',
           'Every hour: alerts for denied attempts, holidays ahead, low demand and overdue sessions');
  recreate('SSFMS_JOB_CLOSE_OUT', 'PKG_AUTOMATION.CLOSE_OUT_PAST_SESSIONS', 'FREQ=WEEKLY;BYDAY=SAT,SUN;BYHOUR=22;BYMINUTE=30',
           'Saturday and Sunday 22:30: mark finished sessions Completed (weekend only, as the rule requires)');
END;
/

PROMPT ===== 4. Views for the web API =====
CREATE OR REPLACE VIEW vw_dashboard_kpis AS
SELECT (SELECT COUNT(*) FROM bookings)                                              AS total_bookings,
       (SELECT COUNT(*) FROM customers)                                             AS customers,
       (SELECT SUM(income_kept) FROM vw_monthly_income)                             AS income_kept,
       (SELECT ROUND(100 * SUM(CASE WHEN status = 'Cancelled' THEN 1 ELSE 0 END) / COUNT(*), 1) FROM bookings) AS cancel_rate_pct,
       (SELECT ROUND(100 * SUM(CASE WHEN status = 'No-Show' THEN 1 ELSE 0 END) / COUNT(*), 1) FROM bookings)   AS no_show_rate_pct,
       (SELECT COUNT(*) FROM bookings WHERE status = 'Booked' AND booking_date >= TRUNC(SYSDATE))              AS upcoming_booked
  FROM dual;

CREATE OR REPLACE VIEW vw_hourly_demand AS
SELECT CASE WHEN TO_CHAR(booking_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') IN ('SAT', 'SUN') THEN 'Weekend' ELSE 'Weekday' END AS day_type,
       start_hour, COUNT(*) AS sessions
  FROM bookings
 WHERE status IN ('Completed', 'No-Show')
 GROUP BY CASE WHEN TO_CHAR(booking_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') IN ('SAT', 'SUN') THEN 'Weekend' ELSE 'Weekday' END,
          start_hour;

CREATE OR REPLACE VIEW vw_upcoming_bookings AS
SELECT b.booking_id, b.booking_date, b.start_hour, b.hours_booked, c.court_name, c.sport,
       u.customer_id, u.customer_name, b.original_price - b.discount_amount AS price_charged
  FROM bookings b
  JOIN courts c    ON c.court_id = b.court_id
  JOIN customers u ON u.customer_id = b.customer_id
 WHERE b.status = 'Booked' AND b.booking_date >= TRUNC(SYSDATE)
WITH READ ONLY;

CREATE OR REPLACE VIEW vw_audit_daily AS
SELECT TRUNC(action_time) AS day, db_user, table_name, operation, result, COUNT(*) AS attempts
  FROM audit_log
 GROUP BY TRUNC(action_time), db_user, table_name, operation, result;

CREATE OR REPLACE VIEW vw_audit_recent AS
SELECT audit_id, action_time, db_user, table_name, operation, result, date_simulated, message
  FROM audit_log
 WHERE action_time >= SYSTIMESTAMP - INTERVAL '14' DAY
WITH READ ONLY;

PROMPT ===== 5. Web API account (least privilege) =====
DECLARE
  v_n NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_n FROM dba_users WHERE username = 'SSFMS_API';
  IF v_n = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER ssfms_api IDENTIFIED BY "&2" DEFAULT TABLESPACE ssfms_data QUOTA 0 ON ssfms_data';
  ELSE
    EXECUTE IMMEDIATE 'ALTER USER ssfms_api IDENTIFIED BY "&2"';
  END IF;
END;
/
GRANT CREATE SESSION TO ssfms_api;
-- Object privileges come from ssfms_api_role (05_api_role.sql), never from tables directly.

PROMPT ===== Evidence =====
EXEC pkg_automation.generate_alerts('SETUP')
COLUMN job_name FORMAT A22
COLUMN repeat_interval FORMAT A50
COLUMN next_run FORMAT A20
SELECT job_name, enabled, state, repeat_interval, TO_CHAR(next_run_date, 'YYYY-MM-DD HH24:MI') AS next_run
  FROM user_scheduler_jobs WHERE job_name LIKE 'SSFMS%' ORDER BY job_name;
COLUMN privilege FORMAT A30
COLUMN table_name FORMAT A24
SELECT table_name, privilege FROM dba_tab_privs WHERE grantee = 'SSFMS_API' ORDER BY table_name;
SELECT granted_role FROM dba_role_privs WHERE grantee = 'SSFMS_API' ORDER BY granted_role;
COLUMN message FORMAT A100
SELECT alert_id, severity, alert_type, message FROM ssfms_alerts ORDER BY alert_id;
SELECT object_name, object_type, status FROM user_objects
 WHERE object_name IN ('PKG_AUTOMATION', 'SSFMS_ALERTS', 'VW_DASHBOARD_KPIS', 'VW_HOURLY_DEMAND',
                       'VW_UPCOMING_BOOKINGS', 'VW_AUDIT_DAILY', 'VW_AUDIT_RECENT')
 ORDER BY object_type, object_name;

SPOOL OFF
EXIT
