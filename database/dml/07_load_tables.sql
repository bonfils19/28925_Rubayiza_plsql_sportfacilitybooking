-- ============================================================
-- Script     : 07_load_tables.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Task 9: move the clean data into the tables. Parent tables first, then child tables.
-- Run with:  sqlplus /nolog @07_load_tables.sql

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

-- ---------- 1. Parent tables with reference data ----------
INSERT INTO price_tiers (tier_id, tier_name, price_multiplier, tier_rule) VALUES ('PEAK',    'Peak (busy)',      1.30, 'Weekdays 17:00-21:59 and weekends 09:00-17:59');
INSERT INTO price_tiers (tier_id, tier_name, price_multiplier, tier_rule) VALUES ('NORMAL',  'Normal',           1.00, 'All other times');
INSERT INTO price_tiers (tier_id, tier_name, price_multiplier, tier_rule) VALUES ('OFFPEAK', 'Off-peak (quiet)', 0.80, 'Weekdays 06:00-10:59');

INSERT INTO plans (plan_id, plan_name, plan_type, discount_pct, hours_included) VALUES ('P02', 'Monthly Basic',    'Monthly', 0.10, NULL);
INSERT INTO plans (plan_id, plan_name, plan_type, discount_pct, hours_included) VALUES ('P03', 'Monthly Premium',  'Monthly', 0.20, NULL);
INSERT INTO plans (plan_id, plan_name, plan_type, discount_pct, hours_included) VALUES ('P04', '10-Hour Pack',     'Package', NULL, 10);
INSERT INTO plans (plan_id, plan_name, plan_type, discount_pct, hours_included) VALUES ('P05', 'Student Monthly',  'Monthly', 0.15, NULL);

INSERT INTO promo_codes (promo_code, discount_pct, promo_rule) VALUES ('WELCOME10',   0.10, 'First booking of a new customer');
INSERT INTO promo_codes (promo_code, discount_pct, promo_rule) VALUES ('OFFPEAK5',    0.05, 'Off-peak weekday bookings');
INSERT INTO promo_codes (promo_code, discount_pct, promo_rule) VALUES ('TEAMNIGHT10', 0.10, '2-hour bookings with 8 or more players');

INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C01', 'Football Pitch A',   'Football',   40);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C02', 'Football Pitch B',   'Football',   40);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C03', 'Basketball Court 1', 'Basketball', 30);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C04', 'Basketball Court 2', 'Basketball', 30);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C05', 'Tennis Court 1',     'Tennis',     20);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C06', 'Tennis Court 2',     'Tennis',     20);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C07', 'Tennis Court 3',     'Tennis',     22);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C08', 'Badminton Court 1',  'Badminton',  15);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C09', 'Badminton Court 2',  'Badminton',  15);
INSERT INTO courts (court_id, court_name, sport, hourly_rate) VALUES ('C10', 'Volleyball Court',   'Volleyball', 25);

-- ---------- 2. Customers (one row per customer, taken from the staging data) ----------
INSERT INTO customers (customer_id, customer_name, age_group, customer_type)
SELECT customer_id, MIN(customer_name), MIN(age_group), MIN(customer_type)
FROM stg_booking
GROUP BY customer_id;

-- ---------- 3. Bookings (child of courts, customers, price_tiers, plans, promo_codes) ----------
INSERT INTO bookings (booking_id, booking_date, start_hour, hours_booked, court_id, customer_id, booked_via, players,
                      status, cancel_reason, tier_id, original_price, discount_category, promo_code, plan_id,
                      discount_amount, reminder_opened)
SELECT s.booking_id,
       TO_DATE(s.play_date, 'YYYY-MM-DD'),
       TO_NUMBER(SUBSTR(s.start_time, 1, 2)),
       TO_NUMBER(s.hours_booked),
       c.court_id,
       s.customer_id,
       s.booked_via,
       TO_NUMBER(s.players),
       s.status,
       s.cancel_reason,
       t.tier_id,
       TO_NUMBER(s.original_price),
       s.discount_category,
       s.promo_code,
       p.plan_id,
       TO_NUMBER(s.discount_amount),
       0   -- the CSV has no reminder column, so every booking starts as "not opened"
FROM stg_booking s
JOIN courts      c ON c.court_name = s.court
JOIN price_tiers t ON t.tier_name  = s.price_time
LEFT JOIN plans  p ON p.plan_name  = s.membership_plan;

-- ---------- 4. Payments (child of bookings) ----------
INSERT INTO payments (payment_id, booking_id, payment_method, payment_status, refund_amount)
SELECT 'PAY' || SUBSTR(booking_id, 3), booking_id, payment_method, payment_status, TO_NUMBER(refund)
FROM stg_booking;

COMMIT;

-- ---------- Rows loaded ----------
SELECT 'price_tiers' AS table_name, COUNT(*) AS row_count FROM price_tiers
UNION ALL SELECT 'plans',       COUNT(*) FROM plans
UNION ALL SELECT 'promo_codes', COUNT(*) FROM promo_codes
UNION ALL SELECT 'courts',      COUNT(*) FROM courts
UNION ALL SELECT 'customers',   COUNT(*) FROM customers
UNION ALL SELECT 'bookings',    COUNT(*) FROM bookings
UNION ALL SELECT 'payments',    COUNT(*) FROM payments;
