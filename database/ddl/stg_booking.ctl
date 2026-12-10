-- ============================================================
-- Control file: stg_booking.ctl   (used by 05_staging_load.sql)
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- ============================================================
-- Loads the raw CSV file (24 columns) into the all-text staging table. SKIP=1 ignores the header line.
-- Run from the database/ddl folder so the relative INFILE path resolves.
OPTIONS (SKIP=1)
LOAD DATA
INFILE '../../data/ssfms_dataset.csv'
TRUNCATE
INTO TABLE stg_booking
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  booking_id,
  play_date,
  day_name,
  start_time,
  hours_booked,
  court,
  sport,
  customer_id,
  customer_name,
  age_group,
  customer_type,
  booked_via,
  players,
  status,
  cancel_reason,
  price_time,
  original_price,
  discount_type,
  discount_amount,
  price_charged,
  refund,
  payment_method,
  payment_status,
  membership_plan
)
