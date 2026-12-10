# Phase VI tests

Rubayiza Bonfils Gael · 28925 · Group C · SSFMS · PDB `c_28925_gael_ssfms_db`

Run from this folder, after `plsql/triggers/run_phase6.sql` and `tests/phase5/00_pkg_test_util.sql`:

```
sqlplus /nolog @01_test_rule_and_audit.sql
sqlplus /nolog @02_test_access_control.sql
sqlplus /nolog @03_test_sql_injection.sql
```

| Script | What it proves | Recorded result |
|---|---|---|
| [01_test_rule_and_audit.sql](01_test_rule_and_audit.sql) | The check function (weekday, weekend, holiday, the upcoming-month window, month end, year end). INSERT, UPDATE and DELETE denied on a weekday. Changes allowed on a weekend. INSERT denied on a holiday. Every attempt logged with the user name. A denied row still logged after ROLLBACK. | **49/49 PASS** ([output](01_test_rule_and_audit_output.txt)) |
| [02_test_access_control.sql](02_test_access_control.sql) | As employee SSFMS_STAFF, using the real date (Thursday): DML is denied by the triggers and logged under SSFMS_STAFF. AUDIT_LOG, HOLIDAYS, pkg_clock and COURTS updates are blocked by privileges. Reporting user SSFMS_VIEWER can read the views only. | every statement gave the EXPECTED answer ([output](02_test_access_control_output.txt)) |
| [03_test_sql_injection.sql](03_test_sql_injection.sql) | An unsafe concatenated query really is injectable (it returns all 330 customers and reads AUDIT_LOG through UNION). The same inputs fail against `pkg_secure_search`. | **14/14 PASS** ([output](03_test_sql_injection_output.txt)) |

How dates are tested: `pkg_clock.set_test_date` sets a simulated date for the current session only. Only the schema owner can call it. Every audit row records `date_simulated = 'Y'` when it is used, so tests can run on a weekday and still prove the weekend and holiday cases. Script 01 uses fixed dates: Wednesday 2026-12-16, Saturday 2026-12-12 and Saturday 2026-12-26 (Boxing Day). Script 02 uses the real date and no simulation.

Business changes made by the tests are rolled back. Audit rows stay, on purpose.

The Phase V tests (`tests/phase5/01`–`04`) now set `pkg_clock.set_test_date(pkg_clock.next_open_day)` after connecting, because they change data. They still pass: 165/165.
