# Phase V screenshots

Each screenshot must show the PDB name (`SHOW CON_NAME` → `C_28925_GAEL_SSFMS_DB`). Run the script in SQL*Plus or SQL Developer and capture the window.

| File to save here | What to capture | Script |
|---|---|---|
| `01_compile_valid.png` | `USER_OBJECTS` list: 12 objects, all `VALID`; `USER_ERRORS` → no rows selected | `plsql/run_all.sql` |
| `02_test_functions.png` | Top of the output (CON_NAME) and the `SUMMARY: 64 passed, 0 failed` line | `tests/phase5/01_test_functions.sql` |
| `03_test_procedures.png` | CON_NAME and the `SUMMARY: 57 passed, 0 failed` line, plus the P2-25..P2-27 rollback lines | `tests/phase5/02_test_procedures.sql` |
| `04_test_package.png` | K1 bulk-close lines, the PLS-00302 private-member error, `SUMMARY: 31 passed` | `tests/phase5/03_test_package.sql` |
| `05_test_transactions.png` | Row counts before and after, and the T1–T6 lines | `tests/phase5/04_test_transactions.sql` |
| `06_analytics.png` | One or more analysis results (a1–a5) | `plsql/analytics/run_analytics.sql` |
