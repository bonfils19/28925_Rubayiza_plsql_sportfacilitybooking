-- ============================================================
-- Script     : 07_pkg_secure_search.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Package    : pkg_secure_search (Phase VI, Task 6: protection against SQL injection)
-- Purpose    : The only places in SSFMS that build SQL at run time from user input:
--                find_customers - reception searches customers by part of a name and
--                                 chooses the sort column on screen
--                count_rows     - the report screen picks a table to count
-- Protection :
--   1. User VALUES are never pasted into SQL text; they are passed as BIND VARIABLES
--      (USING :b_name), so  x' OR '1'='1  is searched for literally as a name.
--   2. User IDENTIFIERS (sort column, table name) cannot be bound, so they must match a
--      WHITELIST (CASE ... ELSE error) and are then checked with DBMS_ASSERT.
--   3. Input length is limited, and every rejection raises a clear error:
--      ORA-20110 bad sort column, ORA-20111 table not allowed, ORA-20112 input too long.
--   4. AUTHID DEFINER + grants: callers get EXECUTE on this package only, never direct
--      access to the tables behind it.

CREATE OR REPLACE PACKAGE pkg_secure_search AUTHID DEFINER IS

  FUNCTION find_customers (
    p_name_part IN VARCHAR2,
    p_order_by  IN VARCHAR2 DEFAULT 'customer_name'
  ) RETURN SYS_REFCURSOR;

  FUNCTION count_rows (p_table_name IN VARCHAR2) RETURN NUMBER;

END pkg_secure_search;
/
SHOW ERRORS PACKAGE pkg_secure_search

CREATE OR REPLACE PACKAGE BODY pkg_secure_search IS

  c_max_input CONSTANT PLS_INTEGER := 50;

  FUNCTION find_customers (
    p_name_part IN VARCHAR2,
    p_order_by  IN VARCHAR2 DEFAULT 'customer_name'
  ) RETURN SYS_REFCURSOR
  IS
    v_order_col VARCHAR2(30);
    v_cursor    SYS_REFCURSOR;
  BEGIN
    IF LENGTH(p_name_part) > c_max_input THEN
      RAISE_APPLICATION_ERROR(-20112, 'Search text is too long (max ' || c_max_input || ' characters).');
    END IF;

    -- Whitelist: only these columns can be used for sorting.
    v_order_col := CASE LOWER(TRIM(p_order_by))
                     WHEN 'customer_name' THEN 'customer_name'
                     WHEN 'customer_id'   THEN 'customer_id'
                     WHEN 'customer_type' THEN 'customer_type'
                     WHEN 'age_group'     THEN 'age_group'
                   END;
    IF v_order_col IS NULL THEN
      RAISE_APPLICATION_ERROR(-20110, 'Cannot sort by "' || SUBSTR(p_order_by, 1, c_max_input) ||
        '". Choose customer_name, customer_id, customer_type or age_group.');
    END IF;

    OPEN v_cursor FOR
      'SELECT customer_id, customer_name, age_group, customer_type
         FROM customers
        WHERE UPPER(customer_name) LIKE :b_name
        ORDER BY ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_order_col)
      USING '%' || UPPER(p_name_part) || '%';
    RETURN v_cursor;
  END find_customers;

  FUNCTION count_rows (p_table_name IN VARCHAR2) RETURN NUMBER IS
    v_table VARCHAR2(30);
    v_count NUMBER;
  BEGIN
    -- Whitelist of tables the report screen may count.
    v_table := CASE UPPER(TRIM(p_table_name))
                 WHEN 'COURTS'      THEN 'COURTS'
                 WHEN 'CUSTOMERS'   THEN 'CUSTOMERS'
                 WHEN 'BOOKINGS'    THEN 'BOOKINGS'
                 WHEN 'PAYMENTS'    THEN 'PAYMENTS'
                 WHEN 'PLANS'       THEN 'PLANS'
                 WHEN 'PROMO_CODES' THEN 'PROMO_CODES'
                 WHEN 'PRICE_TIERS' THEN 'PRICE_TIERS'
               END;
    IF v_table IS NULL THEN
      RAISE_APPLICATION_ERROR(-20111, 'Table "' || SUBSTR(p_table_name, 1, c_max_input) ||
        '" cannot be counted from this screen.');
    END IF;

    -- DBMS_ASSERT confirms the name is a real object before it reaches the SQL text.
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || DBMS_ASSERT.SQL_OBJECT_NAME(v_table) INTO v_count;
    RETURN v_count;
  END count_rows;

END pkg_secure_search;
/
SHOW ERRORS PACKAGE BODY pkg_secure_search
