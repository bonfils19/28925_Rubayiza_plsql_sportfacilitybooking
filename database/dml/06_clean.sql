-- ============================================================
-- Script     : 06_clean.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 8: clean the staging data. Every step writes the number of rows it changed into stg_clean_log.
-- Run with:  sqlplus /nolog @06_clean.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

TRUNCATE TABLE stg_clean_log;

DECLARE
  v_cells NUMBER := 0;

  -- Saves one line in the log. It is called straight after each UPDATE or DELETE,
  -- so SQL%ROWCOUNT is the number of rows that statement changed.
  PROCEDURE log_step (p_no NUMBER, p_name VARCHAR2, p_rows NUMBER) IS
  BEGIN
    INSERT INTO stg_clean_log (step_no, step_name, rows_changed) VALUES (p_no, p_name, p_rows);
  END;
BEGIN
  -- Step 1: trim spaces from every text column (counts the cells that changed)
  FOR c IN (SELECT column_name FROM user_tab_columns WHERE table_name = 'STG_BOOKING') LOOP
    EXECUTE IMMEDIATE 'UPDATE stg_booking SET ' || c.column_name || ' = TRIM(' || c.column_name ||
                      ') WHERE ' || c.column_name || ' <> TRIM(' || c.column_name || ')';
    v_cells := v_cells + SQL%ROWCOUNT;
  END LOOP;
  log_step(1, 'Trim leading/trailing spaces (cells changed)', v_cells);

  -- Step 2: merge spelling variants of status (for example Canceled / No Show / completed)
  UPDATE stg_booking
     SET status = CASE
           WHEN UPPER(status) LIKE 'CANCEL%'                                  THEN 'Cancelled'
           WHEN UPPER(REPLACE(REPLACE(status, '-', ''), ' ', '')) = 'NOSHOW'   THEN 'No-Show'
           WHEN UPPER(status) = 'COMPLETED'                                   THEN 'Completed'
           ELSE status END
   WHERE status NOT IN ('Completed', 'Cancelled', 'No-Show');
  log_step(2, 'Merge spelling variants of status', SQL%ROWCOUNT);

  -- Step 3: merge spelling variants of payment method
  UPDATE stg_booking
     SET payment_method = CASE UPPER(REPLACE(payment_method, ' ', ''))
           WHEN 'CARD'          THEN 'Card'
           WHEN 'MOBILEMONEY'   THEN 'Mobile Money'
           WHEN 'DIGITALWALLET' THEN 'Digital Wallet'
           WHEN 'PACKAGECREDIT' THEN 'Package Credit'
           ELSE payment_method END
   WHERE payment_method NOT IN ('Card', 'Mobile Money', 'Digital Wallet', 'Package Credit');
  log_step(3, 'Merge spelling variants of payment method', SQL%ROWCOUNT);

  -- Step 4: placeholder "-" in cancel_reason becomes a real NULL
  UPDATE stg_booking SET cancel_reason = NULL WHERE cancel_reason = '-';
  log_step(4, 'Cancel reason "-" converted to NULL', SQL%ROWCOUNT);

  -- Step 5: placeholder "None" / "No plan" becomes a real NULL
  UPDATE stg_booking SET membership_plan = NULL WHERE membership_plan IN ('None', 'No plan');
  log_step(5, 'Membership "None" converted to NULL', SQL%ROWCOUNT);

  -- Step 6: split discount_type into discount_category and promo_code
  --         ("Promo WELCOME10" -> category Promo + code WELCOME10; blank or "No discount" -> None)
  UPDATE stg_booking
     SET discount_category = CASE WHEN discount_type LIKE 'Promo %' THEN 'Promo'
                                  WHEN discount_type IS NULL OR discount_type = 'No discount' THEN 'None'
                                  ELSE discount_type END,
         promo_code        = CASE WHEN discount_type LIKE 'Promo %' THEN SUBSTR(discount_type, 7) END;
  log_step(6, 'Split discount type into category and promo code', SQL%ROWCOUNT);

  -- Step 7: convert the date from M/D/YYYY (as in the CSV, e.g. 9/1/2026) to YYYY-MM-DD
  UPDATE stg_booking
     SET play_date = TO_CHAR(TO_DATE(play_date, 'MM/DD/YYYY'), 'YYYY-MM-DD')
   WHERE REGEXP_LIKE(play_date, '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$');
  log_step(7, 'Convert date M/D/YYYY to YYYY-MM-DD', SQL%ROWCOUNT);

  -- Step 8: pad one-digit start hours with a zero (7:00:00 -> 07:00:00)
  UPDATE stg_booking
     SET start_time = '0' || start_time
   WHERE REGEXP_LIKE(start_time, '^[0-9]:[0-5][0-9]');
  log_step(8, 'Pad one-digit start hour with a leading zero', SQL%ROWCOUNT);

  -- Step 9: remove duplicate bookings (same booking_id), keep the first one
  DELETE FROM stg_booking
   WHERE ROWID NOT IN (SELECT MIN(ROWID) FROM stg_booking GROUP BY booking_id);
  log_step(9, 'Remove duplicate booking IDs (rows deleted)', SQL%ROWCOUNT);

  -- Step 10: remove rows whose date or numbers are not valid, so the type conversion cannot fail
  DELETE FROM stg_booking
   WHERE NOT REGEXP_LIKE(play_date, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
      OR NOT REGEXP_LIKE(start_time, '^[0-2][0-9]:[0-5][0-9]')
      OR NOT REGEXP_LIKE(hours_booked, '^[0-9]+$')
      OR NOT REGEXP_LIKE(players, '^[0-9]+$')
      OR NOT REGEXP_LIKE(original_price, '^[0-9]+(\.[0-9]+)?$')
      OR NOT REGEXP_LIKE(discount_amount, '^[0-9]+(\.[0-9]+)?$')
      OR NOT REGEXP_LIKE(refund, '^[0-9]+(\.[0-9]+)?$');
  log_step(10, 'Remove rows with invalid date or number (rows deleted)', SQL%ROWCOUNT);

  COMMIT;
END;
/

-- Result of the cleaning
COLUMN step_name FORMAT A60
SELECT step_no, step_name, rows_changed FROM stg_clean_log ORDER BY step_no;
SELECT COUNT(*) AS rows_after_cleaning FROM stg_booking;
