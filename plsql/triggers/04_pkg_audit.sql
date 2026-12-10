-- ============================================================
-- Script     : 04_pkg_audit.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Package    : pkg_audit (Phase VI, Tasks 3 and 4)
-- Purpose    : Enforces the rule and logs EVERY attempt, allowed or denied.
--                enforce_rule  - called by every protected-table trigger: checks the day
--                                with fn_dml_block_reason, writes one AUDIT_LOG row
--                                (ALLOWED or DENIED) and, if denied, raises a clear error
--                complete      - adds the row count and booking ids after the statement
--                                (used by the compound trigger on BOOKINGS)
-- Denied attempts must survive the rollback that the error causes, so the private
-- procedures that write AUDIT_LOG are AUTONOMOUS TRANSACTIONS: they commit only their
-- own audit row, in a separate transaction, before the error is raised.
-- Error codes: ORA-20100 denied on a weekday, ORA-20101 denied on a holiday.

CREATE OR REPLACE PACKAGE pkg_audit AUTHID DEFINER IS

  -- Checks the rule for one statement. Returns the new audit_id when ALLOWED;
  -- writes a DENIED row and raises ORA-20100 / ORA-20101 otherwise.
  FUNCTION enforce_rule (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE
  ) RETURN audit_log.audit_id%TYPE;

  -- Same, for triggers that do not need the audit_id.
  PROCEDURE enforce_rule (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE
  );

  -- Records how many rows an allowed statement changed, and which ones.
  PROCEDURE complete (
    p_audit_id      IN audit_log.audit_id%TYPE,
    p_rows_affected IN audit_log.rows_affected%TYPE,
    p_details       IN audit_log.details%TYPE
  );

END pkg_audit;
/
SHOW ERRORS PACKAGE pkg_audit

CREATE OR REPLACE PACKAGE BODY pkg_audit IS

  -- PRIVATE: write one audit row in its own transaction and return its id.
  FUNCTION write_log (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE,
    p_result     IN audit_log.result%TYPE,
    p_message    IN audit_log.message%TYPE
  ) RETURN audit_log.audit_id%TYPE
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_audit_id audit_log.audit_id%TYPE;
  BEGIN
    INSERT INTO audit_log (db_user, os_user, client_host, rule_date, date_simulated,
                           table_name, operation, result, message)
    VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'),
            SUBSTR(SYS_CONTEXT('USERENV', 'OS_USER'), 1, 128),
            SUBSTR(SYS_CONTEXT('USERENV', 'HOST'), 1, 128),
            pkg_clock.today,
            pkg_clock.is_simulated,
            p_table_name, p_operation, p_result, SUBSTR(p_message, 1, 400))
    RETURNING audit_id INTO v_audit_id;
    COMMIT;   -- commits ONLY this audit row (autonomous transaction)
    RETURN v_audit_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20108, 'Audit log could not be written, so the change is refused: ' || SQLERRM);
  END write_log;

  FUNCTION enforce_rule (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE
  ) RETURN audit_log.audit_id%TYPE
  IS
    v_reason   VARCHAR2(200);
    v_day_text VARCHAR2(40) := TO_CHAR(pkg_clock.today, 'fmDay YYYY-MM-DD', 'NLS_DATE_LANGUAGE=ENGLISH');
    v_message  VARCHAR2(400);
    v_audit_id audit_log.audit_id%TYPE;
  BEGIN
    v_reason := fn_dml_block_reason;

    IF v_reason IS NULL THEN
      RETURN write_log(p_table_name, p_operation, 'ALLOWED', 'Allowed: ' || v_day_text || ' is a weekend day and not a holiday.');
    END IF;

    IF v_reason LIKE 'HOLIDAY:%' THEN
      v_message := p_operation || ' on ' || p_table_name || ' denied: today (' || v_day_text ||
                   ') is a public holiday - ' || SUBSTR(v_reason, 10) ||
                   '. Changes are not allowed on public holidays.';
      v_audit_id := write_log(p_table_name, p_operation, 'DENIED', v_message);
      RAISE_APPLICATION_ERROR(-20101, v_message);
    ELSE
      v_message := p_operation || ' on ' || p_table_name || ' denied: changes are not allowed on weekdays ' ||
                   '(today is ' || v_day_text || '). Please make changes on a Saturday or Sunday ' ||
                   'that is not a public holiday.';
      v_audit_id := write_log(p_table_name, p_operation, 'DENIED', v_message);
      RAISE_APPLICATION_ERROR(-20100, v_message);
    END IF;
  END enforce_rule;

  PROCEDURE enforce_rule (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE
  ) IS
    v_audit_id audit_log.audit_id%TYPE;
  BEGIN
    v_audit_id := enforce_rule(p_table_name, p_operation);
  END enforce_rule;

  PROCEDURE complete (
    p_audit_id      IN audit_log.audit_id%TYPE,
    p_rows_affected IN audit_log.rows_affected%TYPE,
    p_details       IN audit_log.details%TYPE
  ) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    UPDATE audit_log
       SET rows_affected = p_rows_affected,
           details       = SUBSTR(p_details, 1, 400)
     WHERE audit_id = p_audit_id;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20108, 'Audit log could not be completed: ' || SQLERRM);
  END complete;

END pkg_audit;
/
SHOW ERRORS PACKAGE BODY pkg_audit
