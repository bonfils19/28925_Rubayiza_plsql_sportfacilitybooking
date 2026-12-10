-- ============================================================
-- Script     : 05_simple_triggers.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- One BEFORE statement trigger per protected table (BOOKINGS has the compound trigger in 06).

CREATE OR REPLACE TRIGGER trg_courts_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON courts
BEGIN
  pkg_audit.enforce_rule('COURTS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_courts_dml_rule;
/
SHOW ERRORS TRIGGER trg_courts_dml_rule

CREATE OR REPLACE TRIGGER trg_customers_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON customers
BEGIN
  pkg_audit.enforce_rule('CUSTOMERS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_customers_dml_rule;
/
SHOW ERRORS TRIGGER trg_customers_dml_rule

CREATE OR REPLACE TRIGGER trg_price_tiers_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON price_tiers
BEGIN
  pkg_audit.enforce_rule('PRICE_TIERS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_price_tiers_dml_rule;
/
SHOW ERRORS TRIGGER trg_price_tiers_dml_rule

CREATE OR REPLACE TRIGGER trg_plans_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON plans
BEGIN
  pkg_audit.enforce_rule('PLANS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_plans_dml_rule;
/
SHOW ERRORS TRIGGER trg_plans_dml_rule

CREATE OR REPLACE TRIGGER trg_promo_codes_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON promo_codes
BEGIN
  pkg_audit.enforce_rule('PROMO_CODES', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_promo_codes_dml_rule;
/
SHOW ERRORS TRIGGER trg_promo_codes_dml_rule

CREATE OR REPLACE TRIGGER trg_payments_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON payments
BEGIN
  pkg_audit.enforce_rule('PAYMENTS', CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_payments_dml_rule;
/
SHOW ERRORS TRIGGER trg_payments_dml_rule
