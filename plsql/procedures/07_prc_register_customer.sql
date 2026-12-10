-- ============================================================
-- Script     : 07_prc_register_customer.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Signs up a customer and returns the new CUnnnn number. No COMMIT: the caller commits.
-- Errors: ORA-20010 invalid name, age group or customer type; ORA-20099 unexpected.

CREATE OR REPLACE PROCEDURE prc_register_customer (
  p_customer_name IN  customers.customer_name%TYPE,
  p_age_group     IN  customers.age_group%TYPE,
  p_customer_type IN  customers.customer_type%TYPE,
  p_customer_id   OUT customers.customer_id%TYPE
)
IS
  v_customer_id     customers.customer_id%TYPE;
  e_missing_name    EXCEPTION;
  e_check_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violation, -2290);
  e_null_value      EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_null_value, -1400);
  e_value_too_large EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_value_too_large, -12899);
BEGIN
  IF TRIM(p_customer_name) IS NULL THEN
    RAISE e_missing_name;
  END IF;

  v_customer_id := 'CU' || LPAD(seq_customer_no.NEXTVAL, 4, '0');

  INSERT INTO customers (customer_id, customer_name, age_group, customer_type)
  VALUES (v_customer_id, TRIM(p_customer_name), TRIM(p_age_group), TRIM(p_customer_type));

  p_customer_id := v_customer_id;
EXCEPTION
  WHEN e_missing_name THEN
    RAISE_APPLICATION_ERROR(-20010, 'Customer name is required.');
  WHEN e_check_violation THEN
    RAISE_APPLICATION_ERROR(-20010, 'Age group must be 16-20, 21-25, 26-35, 36-45 or 46+ and customer type ' ||
      'must be Individual, Student or Team/Corporate (got "' || p_age_group || '" / "' || p_customer_type || '").');
  WHEN DUP_VAL_ON_INDEX THEN
    RAISE_APPLICATION_ERROR(-20010, 'Customer number ' || v_customer_id ||
      ' already exists. SEQ_CUSTOMER_NO is behind the data; reset it.');
  WHEN e_null_value THEN
    RAISE_APPLICATION_ERROR(-20010, 'Age group and customer type are required.');
  WHEN e_value_too_large OR VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20010, 'A customer value is too long for its column (name max ' ||
      'is the size of CUSTOMERS.CUSTOMER_NAME).');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;   -- keep clear messages from triggers (e.g. the Phase VI weekday rule)
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'prc_register_customer failed: ' || SQLERRM);
END prc_register_customer;
/
SHOW ERRORS PROCEDURE prc_register_customer
