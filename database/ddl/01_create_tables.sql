-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility and Management System  | Phase IV table creation

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

CREATE TABLE courts (
  court_id           VARCHAR2(5),
  court_name         VARCHAR2(50),
  sport              VARCHAR2(20),
  hourly_rate        NUMBER(8,2)
) TABLESPACE ssfms_data;

CREATE TABLE customers (
  customer_id        VARCHAR2(10),
  customer_name      VARCHAR2(100),
  age_group          VARCHAR2(10),
  customer_type      VARCHAR2(20)
) TABLESPACE ssfms_data;

CREATE TABLE price_tiers (
  tier_id            VARCHAR2(10),
  tier_name          VARCHAR2(20),
  price_multiplier   NUMBER(3,2),
  tier_rule          VARCHAR2(100)
) TABLESPACE ssfms_data;

CREATE TABLE plans (
  plan_id            VARCHAR2(5),
  plan_name          VARCHAR2(30),
  plan_type          VARCHAR2(10),
  discount_pct       NUMBER(3,2),
  hours_included     NUMBER(3)
) TABLESPACE ssfms_data;

CREATE TABLE promo_codes (
  promo_code         VARCHAR2(20),
  discount_pct       NUMBER(3,2),
  promo_rule         VARCHAR2(100)
) TABLESPACE ssfms_data;

CREATE TABLE bookings (
  booking_id         VARCHAR2(10),
  booking_date       DATE,
  start_hour         NUMBER(2),
  hours_booked       NUMBER(1),
  court_id           VARCHAR2(5),
  customer_id        VARCHAR2(10),
  booked_via         VARCHAR2(15) DEFAULT 'Mobile App',
  players            NUMBER(3),
  status             VARCHAR2(12) DEFAULT 'Completed',
  cancel_reason      VARCHAR2(40),
  tier_id            VARCHAR2(10),
  original_price     NUMBER(8,2),
  discount_category  VARCHAR2(15) DEFAULT 'None',
  promo_code         VARCHAR2(20),
  plan_id            VARCHAR2(5),
  discount_amount    NUMBER(8,2) DEFAULT 0,
  reminder_opened    NUMBER(1) DEFAULT 0
) TABLESPACE ssfms_data;

CREATE TABLE payments (
  payment_id         VARCHAR2(10),
  booking_id         VARCHAR2(10),
  payment_method     VARCHAR2(15),
  payment_status     VARCHAR2(20) DEFAULT 'Paid',
  refund_amount      NUMBER(8,2) DEFAULT 0
) TABLESPACE ssfms_data;  

SELECT table_name, tablespace_name FROM user_tables WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS') ORDER BY table_name;
