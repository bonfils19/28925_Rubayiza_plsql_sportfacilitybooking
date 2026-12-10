-- ============================================================
-- Script     : 01_fn_get_setting.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Function   : fn_get_setting  (LOOKUP)
-- Purpose    : Returns one business value from SSFMS_SETTINGS (opening hours, refund
--              limits, promo limits ...). Every other subprogram calls it, so a rule
--              change is an UPDATE on the table, not a code change.
-- Called from: all functions, procedures and pkg_court_ops.
-- Errors     : ORA-20001  the setting does not exist (NO_DATA_FOUND)
--              ORA-20006  no key was given

CREATE OR REPLACE FUNCTION fn_get_setting (
  p_setting_key IN ssfms_settings.setting_key%TYPE
) RETURN ssfms_settings.setting_value%TYPE
IS
  v_setting_value ssfms_settings.setting_value%TYPE;
  e_missing_key   EXCEPTION;
BEGIN
  IF TRIM(p_setting_key) IS NULL THEN
    RAISE e_missing_key;
  END IF;

  SELECT setting_value
    INTO v_setting_value
    FROM ssfms_settings
   WHERE setting_key = UPPER(TRIM(p_setting_key));

  RETURN v_setting_value;
EXCEPTION
  WHEN e_missing_key THEN
    RAISE_APPLICATION_ERROR(-20006, 'A setting name is required.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001, 'Setting "' || p_setting_key ||
      '" is not defined. Add it to SSFMS_SETTINGS.');
END fn_get_setting;
/
SHOW ERRORS FUNCTION fn_get_setting
