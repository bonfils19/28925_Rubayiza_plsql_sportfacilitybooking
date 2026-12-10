-- ============================================================
-- Script     : 00_settings_and_sequences.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase V support objects. Run once before the functions, procedures and package.
--   1. SSFMS_SETTINGS   : business values that may change (opening hours, refund rules,
--                         promo limits ...). The PL/SQL code reads them with fn_get_setting
--                         instead of writing the numbers into the code.
--   2. SEQ_BOOKING_NO / SEQ_CUSTOMER_NO : generate new BKnnnnn / CUnnnn numbers.
--                         They start after the highest number loaded in Phase IV.
--   3. Status 'Booked'  : a booking made for a future date is 'Booked' until it is played
--                         ('Completed'), missed ('No-Show') or 'Cancelled'. The Phase IV
--                         check constraint, column default and the unique "one active
--                         booking per court and hour" index are extended to include it.
-- The script is safe to run more than once.

SET SERVEROUTPUT ON

-- ---------- 1. Settings table ----------
DECLARE
  v_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM user_tables WHERE table_name = 'SSFMS_SETTINGS';
  IF v_count = 0 THEN
    EXECUTE IMMEDIATE q'[
      CREATE TABLE ssfms_settings (
        setting_key    VARCHAR2(40)  CONSTRAINT pk_ssfms_settings PRIMARY KEY USING INDEX TABLESPACE ssfms_idx,
        setting_value  NUMBER(10,2)  CONSTRAINT nn_ssfms_settings_value NOT NULL,
        description    VARCHAR2(200) CONSTRAINT nn_ssfms_settings_desc NOT NULL
      ) TABLESPACE ssfms_data]';
    DBMS_OUTPUT.PUT_LINE('Table SSFMS_SETTINGS created.');
  ELSE
    DBMS_OUTPUT.PUT_LINE('Table SSFMS_SETTINGS already exists.');
  END IF;
END;
/

MERGE INTO ssfms_settings s
USING (
  SELECT 'OPEN_HOUR'             k,  6    v, 'First hour a session may start (06:00)'                          d FROM dual UNION ALL
  SELECT 'CLOSE_HOUR',              22,      'Venue closes at 22:00; every session must end by then'             FROM dual UNION ALL
  SELECT 'MAX_HOURS_PER_BOOKING',   2,       'Longest session a customer may book, in hours'                    FROM dual UNION ALL
  SELECT 'MAX_PLAYERS',             30,      'Largest group allowed in one booking'                             FROM dual UNION ALL
  SELECT 'WD_OFFPEAK_UNTIL',        11,      'Weekdays: sessions starting before this hour are Off-peak'        FROM dual UNION ALL
  SELECT 'WD_PEAK_FROM',            17,      'Weekdays: sessions starting from this hour are Peak'              FROM dual UNION ALL
  SELECT 'WE_PEAK_FROM',            9,       'Weekends: Peak starts at this hour'                               FROM dual UNION ALL
  SELECT 'WE_PEAK_UNTIL',           18,      'Weekends: sessions starting before this hour are Peak'            FROM dual UNION ALL
  SELECT 'FULL_REFUND_HOURS',       24,      'Cancel at least this many hours before the start = full refund'   FROM dual UNION ALL
  SELECT 'HALF_REFUND_HOURS',       2,       'Cancel at least this many hours before the start = partial refund' FROM dual UNION ALL
  SELECT 'HALF_REFUND_PCT',         0.5,     'Share of the price returned for a partial refund'                 FROM dual UNION ALL
  SELECT 'TEAMNIGHT_HOURS',         2,       'TEAMNIGHT10 promo: booking must be this many hours'               FROM dual UNION ALL
  SELECT 'TEAMNIGHT_MIN_PLAYERS',   8,       'TEAMNIGHT10 promo: minimum number of players'                     FROM dual UNION ALL
  SELECT 'BULK_FETCH_LIMIT',        100,     'Rows fetched per BULK COLLECT round in pkg_court_ops'             FROM dual
) n
ON (s.setting_key = n.k)
WHEN MATCHED THEN UPDATE SET s.setting_value = n.v, s.description = n.d
WHEN NOT MATCHED THEN INSERT (setting_key, setting_value, description) VALUES (n.k, n.v, n.d);

COMMIT;

-- ---------- 2. Sequences for new booking / customer numbers ----------
DECLARE
  v_count PLS_INTEGER;
  v_start NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM user_sequences WHERE sequence_name = 'SEQ_BOOKING_NO';
  IF v_count = 0 THEN
    SELECT NVL(MAX(TO_NUMBER(SUBSTR(booking_id, 3))), 0) + 1 INTO v_start FROM bookings;
    EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_booking_no START WITH ' || v_start || ' INCREMENT BY 1 NOCACHE';
    DBMS_OUTPUT.PUT_LINE('SEQ_BOOKING_NO created, starts at ' || v_start);
  END IF;

  SELECT COUNT(*) INTO v_count FROM user_sequences WHERE sequence_name = 'SEQ_CUSTOMER_NO';
  IF v_count = 0 THEN
    SELECT NVL(MAX(TO_NUMBER(SUBSTR(customer_id, 3))), 0) + 1 INTO v_start FROM customers;
    EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_customer_no START WITH ' || v_start || ' INCREMENT BY 1 NOCACHE';
    DBMS_OUTPUT.PUT_LINE('SEQ_CUSTOMER_NO created, starts at ' || v_start);
  END IF;
END;
/

-- ---------- 3. Add the 'Booked' status ----------
ALTER TABLE bookings DROP CONSTRAINT ck_bookings_status;
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_status
  CHECK (status IN ('Booked','Completed','Cancelled','No-Show'));
ALTER TABLE bookings MODIFY (status DEFAULT 'Booked');

-- A 'Booked' session holds its court and hour exactly like a played one.
DROP INDEX idx_bookings_active_slot;
CREATE UNIQUE INDEX idx_bookings_active_slot ON bookings (
  CASE WHEN status IN ('Booked','Completed','No-Show') THEN court_id     END,
  CASE WHEN status IN ('Booked','Completed','No-Show') THEN booking_date END,
  CASE WHEN status IN ('Booked','Completed','No-Show') THEN start_hour   END
) TABLESPACE ssfms_idx;

COLUMN setting_key FORMAT A24
COLUMN description FORMAT A70
COLUMN sequence_name FORMAT A20
SELECT setting_key, setting_value, description FROM ssfms_settings ORDER BY setting_key;
SELECT sequence_name, last_number FROM user_sequences WHERE sequence_name IN ('SEQ_BOOKING_NO','SEQ_CUSTOMER_NO');
