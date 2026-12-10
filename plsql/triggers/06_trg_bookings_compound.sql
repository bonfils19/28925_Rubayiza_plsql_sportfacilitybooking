-- ============================================================
-- Script     : 06_trg_bookings_compound.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- Phase VI, Task 3: the COMPOUND trigger on BOOKINGS, the busiest table
-- (pkg_court_ops.close_court_for_day changes many bookings in one FORALL statement).
--   BEFORE STATEMENT : check the rule ONCE; deny -> DENIED row + error, nothing changes;
--                      allow -> ALLOWED row, keep its audit_id
--   AFTER EACH ROW   : count the rows and collect the first 10 booking ids
--   AFTER STATEMENT  : write the row count and ids into that same audit row
-- Why compound: the three timing points share variables (audit_id, row count, id list)
-- that exist only for one firing of the statement. With simple triggers this needs
-- three separate triggers plus package global variables, which keep old values if a
-- statement fails half-way and must be reset by hand. Logging per row instead would
-- write one audit row per booking (16 for one closed court day).

CREATE OR REPLACE TRIGGER trg_bookings_dml_compound
  FOR INSERT OR UPDATE OR DELETE ON bookings
  COMPOUND TRIGGER

  c_max_ids  CONSTANT PLS_INTEGER := 10;
  g_audit_id audit_log.audit_id%TYPE;
  g_rows     PLS_INTEGER := 0;
  g_ids      VARCHAR2(400);

  BEFORE STATEMENT IS
  BEGIN
    g_rows     := 0;
    g_ids      := NULL;
    g_audit_id := pkg_audit.enforce_rule('BOOKINGS',
                    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;
    IF g_rows <= c_max_ids THEN
      g_ids := g_ids || CASE WHEN g_ids IS NOT NULL THEN ',' END || NVL(:NEW.booking_id, :OLD.booking_id);
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    pkg_audit.complete(g_audit_id, g_rows,
      CASE WHEN g_rows = 0 THEN 'no rows matched'
           ELSE 'booking_id: ' || g_ids || CASE WHEN g_rows > c_max_ids THEN ',...' END END);
  END AFTER STATEMENT;

END trg_bookings_dml_compound;
/
SHOW ERRORS TRIGGER trg_bookings_dml_compound
