-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility and Management System  | Phase IV constraint verification

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

ALTER TABLE courts ADD CONSTRAINT pk_courts PRIMARY KEY (court_id) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE customers ADD CONSTRAINT pk_customers PRIMARY KEY (customer_id) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE price_tiers ADD CONSTRAINT pk_price_tiers PRIMARY KEY (tier_id) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE plans ADD CONSTRAINT pk_plans PRIMARY KEY (plan_id) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE promo_codes ADD CONSTRAINT pk_promo_codes PRIMARY KEY (promo_code) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE bookings ADD CONSTRAINT pk_bookings PRIMARY KEY (booking_id) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE payments ADD CONSTRAINT pk_payments PRIMARY KEY (payment_id) USING INDEX TABLESPACE ssfms_idx;

ALTER TABLE courts ADD CONSTRAINT uq_courts_court_name UNIQUE (court_name) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE price_tiers ADD CONSTRAINT uq_price_tiers_tier_name UNIQUE (tier_name) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE plans ADD CONSTRAINT uq_plans_plan_name UNIQUE (plan_name) USING INDEX TABLESPACE ssfms_idx;
ALTER TABLE payments ADD CONSTRAINT uq_payments_booking_id UNIQUE (booking_id) USING INDEX TABLESPACE ssfms_idx;

ALTER TABLE courts MODIFY (
  court_name CONSTRAINT nn_courts_court_name NOT NULL,
  sport CONSTRAINT nn_courts_sport NOT NULL,
  hourly_rate CONSTRAINT nn_courts_hourly_rate NOT NULL
);
ALTER TABLE customers MODIFY (
  customer_name CONSTRAINT nn_customers_customer_name NOT NULL,
  age_group CONSTRAINT nn_customers_age_group NOT NULL,
  customer_type CONSTRAINT nn_customers_customer_type NOT NULL
);
ALTER TABLE price_tiers MODIFY (
  tier_name CONSTRAINT nn_price_tiers_tier_name NOT NULL,
  price_multiplier CONSTRAINT nn_price_tiers_multiplier NOT NULL,
  tier_rule CONSTRAINT nn_price_tiers_tier_rule NOT NULL
);
ALTER TABLE plans MODIFY (
  plan_name CONSTRAINT nn_plans_plan_name NOT NULL,
  plan_type CONSTRAINT nn_plans_plan_type NOT NULL
);
ALTER TABLE promo_codes MODIFY (
  discount_pct CONSTRAINT nn_promo_codes_discount_pct NOT NULL,
  promo_rule CONSTRAINT nn_promo_codes_promo_rule NOT NULL
);
ALTER TABLE bookings MODIFY (
  booking_date CONSTRAINT nn_bookings_booking_date NOT NULL,
  start_hour CONSTRAINT nn_bookings_start_hour NOT NULL,
  hours_booked CONSTRAINT nn_bookings_hours_booked NOT NULL,
  court_id CONSTRAINT nn_bookings_court_id NOT NULL,
  customer_id CONSTRAINT nn_bookings_customer_id NOT NULL,
  booked_via CONSTRAINT nn_bookings_booked_via NOT NULL,
  players CONSTRAINT nn_bookings_players NOT NULL,
  status CONSTRAINT nn_bookings_status NOT NULL,
  tier_id CONSTRAINT nn_bookings_tier_id NOT NULL,
  original_price CONSTRAINT nn_bookings_original_price NOT NULL,
  discount_category CONSTRAINT nn_bookings_discount_category NOT NULL,
  discount_amount CONSTRAINT nn_bookings_discount_amount NOT NULL,
  reminder_opened CONSTRAINT nn_bookings_reminder_opened NOT NULL
);
ALTER TABLE payments MODIFY (
  booking_id CONSTRAINT nn_payments_booking_id NOT NULL,
  payment_method CONSTRAINT nn_payments_payment_method NOT NULL,
  payment_status CONSTRAINT nn_payments_payment_status NOT NULL,
  refund_amount CONSTRAINT nn_payments_refund_amount NOT NULL
);

ALTER TABLE courts ADD CONSTRAINT ck_courts_sport CHECK (sport IN ('Football','Basketball','Tennis','Badminton','Volleyball'));
ALTER TABLE courts ADD CONSTRAINT ck_courts_hourly_rate CHECK (hourly_rate > 0);
ALTER TABLE customers ADD CONSTRAINT ck_customers_age_group CHECK (age_group IN ('16-20','21-25','26-35','36-45','46+'));
ALTER TABLE customers ADD CONSTRAINT ck_customers_customer_type CHECK (customer_type IN ('Individual','Student','Team/Corporate'));
ALTER TABLE price_tiers ADD CONSTRAINT ck_price_tiers_multiplier CHECK (price_multiplier > 0);
ALTER TABLE plans ADD CONSTRAINT ck_plans_plan_type CHECK (plan_type IN ('Monthly','Package'));
ALTER TABLE plans ADD CONSTRAINT ck_plans_discount_pct CHECK (discount_pct BETWEEN 0 AND 1);
ALTER TABLE plans ADD CONSTRAINT ck_plans_hours_included CHECK (hours_included > 0);
ALTER TABLE plans ADD CONSTRAINT ck_plans_type_rule CHECK ((plan_type = 'Monthly' AND discount_pct IS NOT NULL AND hours_included IS NULL) OR (plan_type = 'Package' AND hours_included IS NOT NULL AND discount_pct IS NULL));
ALTER TABLE promo_codes ADD CONSTRAINT ck_promo_codes_discount_pct CHECK (discount_pct > 0 AND discount_pct <= 1);
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_booking_date CHECK (booking_date >= DATE '2026-01-01');
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_start_hour CHECK (start_hour BETWEEN 6 AND 21);
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_hours_booked CHECK (hours_booked IN (1, 2));
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_end_hour CHECK (start_hour + hours_booked <= 22);
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_players CHECK (players BETWEEN 1 AND 30);
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_status CHECK (status IN ('Completed','Cancelled','No-Show'));
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_booked_via CHECK (booked_via IN ('Mobile App','Web'));
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_cancel_reason CHECK ((status = 'Cancelled' AND cancel_reason IS NOT NULL) OR (status <> 'Cancelled' AND cancel_reason IS NULL));
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_original_price CHECK (original_price >= 0);
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_discount_category CHECK (discount_category IN ('None','Membership','Package Credit','Promo'));
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_discount_amount CHECK (discount_amount >= 0 AND discount_amount <= original_price);
ALTER TABLE bookings ADD CONSTRAINT ck_bookings_reminder_opened CHECK (reminder_opened IN (0, 1));
ALTER TABLE payments ADD CONSTRAINT ck_payments_payment_method CHECK (payment_method IN ('Card','Mobile Money','Digital Wallet','Package Credit'));
ALTER TABLE payments ADD CONSTRAINT ck_payments_payment_status CHECK (payment_status IN ('Paid','Partially Refunded','Refunded','Package Credit'));
ALTER TABLE payments ADD CONSTRAINT ck_payments_refund_amount CHECK (refund_amount >= 0);

ALTER TABLE bookings ADD CONSTRAINT fk_bookings_courts FOREIGN KEY (court_id) REFERENCES courts (court_id);   -- NO ACTION
ALTER TABLE bookings ADD CONSTRAINT fk_bookings_customers FOREIGN KEY (customer_id) REFERENCES customers (customer_id);   -- NO ACTION
ALTER TABLE bookings ADD CONSTRAINT fk_bookings_price_tiers FOREIGN KEY (tier_id) REFERENCES price_tiers (tier_id);   -- NO ACTION
ALTER TABLE bookings ADD CONSTRAINT fk_bookings_plans FOREIGN KEY (plan_id) REFERENCES plans (plan_id) ON DELETE SET NULL;   -- SET NULL
ALTER TABLE bookings ADD CONSTRAINT fk_bookings_promo_codes FOREIGN KEY (promo_code) REFERENCES promo_codes (promo_code) ON DELETE SET NULL;   -- SET NULL
ALTER TABLE payments ADD CONSTRAINT fk_payments_bookings FOREIGN KEY (booking_id) REFERENCES bookings (booking_id) ON DELETE CASCADE;   -- CASCADE

COLUMN constraint_name FORMAT A32
COLUMN table_name      FORMAT A14
COLUMN delete_rule     FORMAT A10
SELECT constraint_name, constraint_type, table_name, status, validated, delete_rule
FROM user_constraints
WHERE table_name IN ('COURTS','CUSTOMERS','PRICE_TIERS','PLANS','PROMO_CODES','BOOKINGS','PAYMENTS')
ORDER BY table_name, constraint_type, constraint_name;
