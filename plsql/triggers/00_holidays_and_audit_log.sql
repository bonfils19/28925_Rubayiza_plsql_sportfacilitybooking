-- ============================================================
-- Script     : 00_holidays_and_audit_log.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI, Task 1.
--   HOLIDAYS  : public holiday dates (Rwanda) used by the weekday/holiday rule.
--   AUDIT_LOG : one row per INSERT / UPDATE / DELETE attempt on a protected table:
--               who, when, which table, which operation, ALLOWED or DENIED, why,
--               and (for BOOKINGS) how many rows and which booking ids.
-- Safe to run more than once: tables are created only if missing, holidays are MERGEd.

SET SERVEROUTPUT ON

DECLARE
  PROCEDURE create_if_missing (p_table VARCHAR2, p_ddl VARCHAR2) IS
    v_count PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM user_tables WHERE table_name = p_table;
    IF v_count = 0 THEN
      EXECUTE IMMEDIATE p_ddl;
      DBMS_OUTPUT.PUT_LINE('Table ' || p_table || ' created.');
    ELSE
      DBMS_OUTPUT.PUT_LINE('Table ' || p_table || ' already exists.');
    END IF;
  END create_if_missing;
BEGIN
  create_if_missing('HOLIDAYS', q'[
    CREATE TABLE holidays (
      holiday_date  DATE         CONSTRAINT pk_holidays PRIMARY KEY USING INDEX TABLESPACE ssfms_idx,
      holiday_name  VARCHAR2(60) CONSTRAINT nn_holidays_name NOT NULL,
      CONSTRAINT ck_holidays_whole_day CHECK (holiday_date = TRUNC(holiday_date))
    ) TABLESPACE ssfms_data]');

  create_if_missing('AUDIT_LOG', q'[
    CREATE TABLE audit_log (
      audit_id       NUMBER GENERATED ALWAYS AS IDENTITY
                     CONSTRAINT pk_audit_log PRIMARY KEY USING INDEX TABLESPACE ssfms_idx,
      db_user        VARCHAR2(128) CONSTRAINT nn_audit_log_user NOT NULL,
      os_user        VARCHAR2(128),
      client_host    VARCHAR2(128),
      action_time    TIMESTAMP     DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_time NOT NULL,
      rule_date      DATE          CONSTRAINT nn_audit_log_rule_date NOT NULL,
      date_simulated CHAR(1)       DEFAULT 'N' CONSTRAINT nn_audit_log_simulated NOT NULL,
      table_name     VARCHAR2(30)  CONSTRAINT nn_audit_log_table NOT NULL,
      operation      VARCHAR2(10)  CONSTRAINT nn_audit_log_operation NOT NULL,
      result         VARCHAR2(7)   CONSTRAINT nn_audit_log_result NOT NULL,
      rows_affected  NUMBER,
      message        VARCHAR2(400),
      details        VARCHAR2(400),
      CONSTRAINT ck_audit_log_operation CHECK (operation IN ('INSERT','UPDATE','DELETE')),
      CONSTRAINT ck_audit_log_result    CHECK (result IN ('ALLOWED','DENIED')),
      CONSTRAINT ck_audit_log_simulated CHECK (date_simulated IN ('Y','N'))
    ) TABLESPACE ssfms_data]');
END;
/

-- Indexes for the audit queries (by time, and by user / result).
DECLARE
  v_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM user_indexes WHERE index_name = 'IDX_AUDIT_LOG_TIME';
  IF v_count = 0 THEN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_audit_log_time ON audit_log (action_time) TABLESPACE ssfms_idx';
  END IF;
  SELECT COUNT(*) INTO v_count FROM user_indexes WHERE index_name = 'IDX_AUDIT_LOG_USER_RESULT';
  IF v_count = 0 THEN
    EXECUTE IMMEDIATE 'CREATE INDEX idx_audit_log_user_result ON audit_log (db_user, result) TABLESPACE ssfms_idx';
  END IF;
END;
/

-- Rwanda public holidays, December 2026 to December 2027 (fixed and Easter dates;
-- Eid dates depend on the moon and are added when announced).
MERGE INTO holidays h
USING (
  SELECT DATE '2026-12-25' d, 'Christmas Day'                          n FROM dual UNION ALL
  SELECT DATE '2026-12-26',   'Boxing Day'                               FROM dual UNION ALL
  SELECT DATE '2027-01-01',   'New Year''s Day'                          FROM dual UNION ALL
  SELECT DATE '2027-01-02',   'Day after New Year'                       FROM dual UNION ALL
  SELECT DATE '2027-02-01',   'National Heroes'' Day'                    FROM dual UNION ALL
  SELECT DATE '2027-03-26',   'Good Friday'                              FROM dual UNION ALL
  SELECT DATE '2027-03-29',   'Easter Monday'                            FROM dual UNION ALL
  SELECT DATE '2027-04-07',   'Genocide against the Tutsi Memorial Day'  FROM dual UNION ALL
  SELECT DATE '2027-05-01',   'Labour Day'                               FROM dual UNION ALL
  SELECT DATE '2027-07-01',   'Independence Day'                         FROM dual UNION ALL
  SELECT DATE '2027-07-04',   'Liberation Day'                           FROM dual UNION ALL
  SELECT DATE '2027-08-06',   'Umuganura Day'                            FROM dual UNION ALL
  SELECT DATE '2027-08-15',   'Assumption Day'                           FROM dual UNION ALL
  SELECT DATE '2027-12-25',   'Christmas Day'                            FROM dual UNION ALL
  SELECT DATE '2027-12-26',   'Boxing Day'                               FROM dual
) n
ON (h.holiday_date = n.d)
WHEN MATCHED THEN UPDATE SET h.holiday_name = n.n
WHEN NOT MATCHED THEN INSERT (holiday_date, holiday_name) VALUES (n.d, n.n);

COMMIT;

COLUMN holiday_name FORMAT A42
SELECT holiday_date, TO_CHAR(holiday_date, 'Dy', 'NLS_DATE_LANGUAGE=ENGLISH') AS day, holiday_name
  FROM holidays ORDER BY holiday_date;
