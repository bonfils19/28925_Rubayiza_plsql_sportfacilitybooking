-- ============================================================
-- Script     : 05_staging_load.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 7: create the staging tables, then load data/ssfms_dataset.csv into stg_booking.

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

-- Staging table: one text column for each of the 24 columns of the raw file (data/ssfms_dataset.csv).
-- The last two columns are helper columns filled during cleaning (06_clean.sql).
CREATE TABLE stg_booking (
  booking_id         VARCHAR2(200),
  play_date          VARCHAR2(200),
  day_name           VARCHAR2(200),
  start_time         VARCHAR2(200),
  hours_booked       VARCHAR2(200),
  court              VARCHAR2(200),
  sport              VARCHAR2(200),
  customer_id        VARCHAR2(200),
  customer_name      VARCHAR2(200),
  age_group          VARCHAR2(200),
  customer_type      VARCHAR2(200),
  booked_via         VARCHAR2(200),
  players            VARCHAR2(200),
  status             VARCHAR2(200),
  cancel_reason      VARCHAR2(200),
  price_time         VARCHAR2(200),
  original_price     VARCHAR2(200),
  discount_type      VARCHAR2(200),
  discount_amount    VARCHAR2(200),
  price_charged      VARCHAR2(200),
  refund             VARCHAR2(200),
  payment_method     VARCHAR2(200),
  payment_status     VARCHAR2(200),
  membership_plan    VARCHAR2(200),
  discount_category  VARCHAR2(30),
  promo_code         VARCHAR2(30)
) TABLESPACE ssfms_data;

-- Log of the cleaning steps (filled by 06_clean.sql)
CREATE TABLE stg_clean_log (
  step_no       NUMBER(3),
  step_name     VARCHAR2(120),
  rows_changed  NUMBER(8),
  logged_at     DATE DEFAULT SYSDATE
) TABLESPACE ssfms_data;

-- ------------------------------------------------------------
-- LOAD THE RAW FILE. Use ONE of the two methods:
--
-- Method 1 - SQL*Loader (command line, run from the database/ddl folder, outside SQL*Plus):
--   sqlldr userid=gael_admin/gael@//localhost:1521/c_28925_gael_ssfms_db control=stg_booking.ctl log=stg_booking.log
--   (the control file stg_booking.ctl reads ../../data/ssfms_dataset.csv)
--
-- Method 2 - SQL Developer Import Data wizard:
--   Right-click the table STG_BOOKING > Import Data > choose data/ssfms_dataset.csv >
--   tick "Header" > map the 24 columns in order > Finish.
-- ------------------------------------------------------------

-- After the load, check the number of rows (expected: 4820)
SELECT COUNT(*) AS rows_in_staging FROM stg_booking;
SELECT * FROM stg_booking WHERE ROWNUM <= 5;
