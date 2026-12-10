# Phase VI screenshots

Rubayiza Bonfils Gael · 28925 · Group C · SSFMS · PDB `c_28925_gael_ssfms_db`

Each shot shows the PDB name (`SHOW CON_NAME` gives `C_28925_GAEL_SSFMS_DB`) and the output file it comes from. They are console windows showing the recorded output of the runs on 2026-12-10, captured on 2026-12-10.

| # | File | What it shows | Produced by (run from the folder shown) |
|---|---|---|---|
| 1 | `01_install_valid.png` | Objects VALID, 7 triggers ENABLED, 0 invalid objects | `plsql/triggers`: `sqlplus /nolog @run_phase6.sql` |
| 2 | `02_holidays_table.png` | HOLIDAYS of the upcoming month (Q1) | `queries`: `sqlplus /nolog @phase6_audit_queries.sql` |
| 3 | `03_weekday_denied.png` | W-01 to W-14: INSERT, UPDATE and DELETE denied, with the message | `tests/phase6`: `sqlplus /nolog @01_test_rule_and_audit.sql` |
| 4 | `04_weekend_allowed.png` | E-01 to E-12: weekend INSERT, UPDATE and DELETE allowed | same output |
| 5 | `05_holiday_denied.png` | H-01 to H-05: Boxing Day INSERT denied | same output |
| 6 | `06_audit_log_rows.png` | Audit rows of the test run: user, time, table, operation, result. Also A-02 (denied row kept after ROLLBACK) and the 49/49 summary | same output |
| 7 | `07_staff_denied.png` | SSFMS_STAFF on the real weekday: S-02 to S-04, ORA-20100 | `tests/phase6`: `sqlplus /nolog @02_test_access_control.sql` |
| 8 | `08a_no_privileges_staff.png`, `08b_no_privileges_viewer.png` | S-05 to S-10 (staff) and V-01 to V-05 (viewer): ORA-01031, ORA-00942, PLS-00201 | same output |
| 9 | `09_audit_by_user.png` | Owner view of SSFMS_STAFF's rows (Part 3), and attempts by user (Q5) | same output, and the audit queries |
| 10 | `10_sql_injection.png` | J-01 to J-14: the unsafe query leaks, the safe package refuses | `tests/phase6`: `sqlplus /nolog @03_test_sql_injection.sql` |
| 11 | `11_tkprof_t1.png` | T1 statements and OVERALL TOTALS | `trace/t1_row_by_row_tkprof.txt` |
| 12 | `12_tkprof_t2.png` | T2 statements and OVERALL TOTALS | `trace/t2_bulk_tkprof.txt` |
