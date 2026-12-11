-- ============================================================
-- Script     : 02_audit_module.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Records which app made each change. Adds AUDIT_LOG.MODULE and fills it from the session's
-- module name (the API sets ssfms-web or ssfms-admin). Phase VI code is not changed: a
-- BEFORE INSERT trigger on AUDIT_LOG fills the column, including for DENIED rows, which
-- pkg_audit writes in its own autonomous transaction in the same session.
-- Safe to run more than once. Run through innovation_run_all.sql (connected as gael_admin).

SPOOL 02_audit_module_output.txt
SHOW USER

DECLARE
  v_n NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_n FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'MODULE';
  IF v_n = 0 THEN
    EXECUTE IMMEDIATE 'ALTER TABLE audit_log ADD (module VARCHAR2(64))';
    DBMS_OUTPUT.PUT_LINE('Column AUDIT_LOG.MODULE added.');
  ELSE
    DBMS_OUTPUT.PUT_LINE('Column AUDIT_LOG.MODULE already exists.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_audit_log_module
BEFORE INSERT ON audit_log
FOR EACH ROW
WHEN (NEW.module IS NULL)
BEGIN
  :NEW.module := SUBSTR(SYS_CONTEXT('USERENV', 'MODULE'), 1, 64);
END;
/
SHOW ERRORS TRIGGER trg_audit_log_module

CREATE OR REPLACE VIEW vw_audit_recent AS
SELECT audit_id, action_time, db_user, module, table_name, operation, result, date_simulated, message
  FROM audit_log
 WHERE action_time >= SYSTIMESTAMP - INTERVAL '14' DAY
WITH READ ONLY;

COLUMN column_name FORMAT A12
COLUMN data_type FORMAT A10
SELECT column_name, data_type, data_length FROM user_tab_columns
 WHERE table_name = 'AUDIT_LOG' AND column_name = 'MODULE';
SELECT object_name, object_type, status FROM user_objects
 WHERE object_name IN ('TRG_AUDIT_LOG_MODULE', 'VW_AUDIT_RECENT') ORDER BY object_name;

SPOOL OFF
