# Phase VI, Task 5: SQL Trace and TKPROF

Rubayiza Bonfils Gael · 28925 · Group C · SSFMS · PDB `c_28925_gael_ssfms_db`

## What was traced

Both transactions do the same business job. A court (C04) closes for a day (next Saturday), so its 16 one-hour bookings are cancelled and the customers are refunded. Both refund 16 bookings for a total of **561**.

| | T1, row by row | T2, bulk |
|---|---|---|
| Script | [t1_cancel_row_by_row.sql](t1_cancel_row_by_row.sql) | [t2_close_court_bulk.sql](t2_close_court_bulk.sql) |
| Code | a loop that calls `prc_cancel_booking` 16 times | one call to `pkg_court_ops.close_court_for_day` (explicit cursor, `BULK COLLECT ... LIMIT`, `FORALL`) |
| Raw trace | `xe_ora_140_ssfms_t1_row_by_row.trc` | `xe_ora_15064_ssfms_t2_bulk.trc` |
| TKPROF | [t1_row_by_row_tkprof.txt](t1_row_by_row_tkprof.txt) | [t2_bulk_tkprof.txt](t2_bulk_tkprof.txt) |

How it was done (see [run_trace.ps1](run_trace.ps1)):

1. Each transaction runs in its own session. The 16 bookings are created first, without tracing.
2. `ALTER SESSION SET tracefile_identifier = 'ssfms_t1_row_by_row'` (or `ssfms_t2_bulk`) names the trace file.
3. `DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)` starts the trace. `SESSION_TRACE_DISABLE` stops it.
4. The file is found with `v$diag_info` ("Default Trace File") and the session is rolled back, so no data changes.
5. `tkprof <file> <out> sys=no aggregate=yes sort=prsela,exeela,fchela` formats the file.

Both run on a simulated open day (`pkg_clock.set_test_date(pkg_clock.next_open_day)`), because the Phase VI rule blocks changes on weekdays.

To run again: `cd trace` then `.\run_trace.ps1`.

## Parse / Execute / Fetch comparison

These are TKPROF's "OVERALL TOTALS FOR ALL RECURSIVE STATEMENTS", which cover the SQL run inside PL/SQL and triggers.

| | Parse | Execute | Fetch | Query (consistent gets) | Current gets | Rows |
|---|---:|---:|---:|---:|---:|---:|
| T1 row by row | 42 | **227** | **81** | **245** | 479 | 178 |
| T2 bulk | 41 | **136** | **35** | **99** | 477 | 132 |
| Change | −2% | **−40%** | **−57%** | **−60%** | 0% | |

Statement by statement:

| Statement | T1 executions | T2 executions |
|---|---:|---:|
| `UPDATE bookings SET status = 'Cancelled' ...` | 16 | **1** (FORALL, 16 rows) |
| `UPDATE payments SET refund_amount ...` | 16 | **1** (FORALL, 16 rows) |
| Read the booking (`SELECT * ... FOR UPDATE`) | 16 + 16 | 1 cursor, 1 fetch of 16 rows |
| `SELECT setting_value FROM ssfms_settings` (refund policy) | 16 | 1 |
| Phase VI: `INSERT INTO audit_log` | 32 | 32 |
| Phase VI: `SELECT MIN(holiday_name) FROM holidays` | 32 | 32 |
| Phase VI: `UPDATE audit_log` (compound trigger, rows affected) | 16 | 16 |

## What the numbers say

* **Parse is almost the same (42 vs 41).** PL/SQL keeps its cursors open and uses bind variables, so each statement is hard-parsed once and then reused. TKPROF shows `Parse 1` for each business statement in both traces. This is the cursor cache doing its job.
* **Execute and Fetch drop by 40% and 57%.** T1 makes one round of SQL per booking: lock, read, refund setting, update booking, update payment. T2 reads all 16 rows with one `BULK COLLECT` fetch and changes them with one `FORALL` per table. Fewer executions means fewer switches between the PL/SQL engine and the SQL engine.
* **Logical reads drop by 60% (245 to 99 consistent gets).** T1 visits the same index and table blocks again for every booking. Current gets (blocks changed) stay the same, because both change the same 32 rows.
* **Time is too small to compare.** With 16 rows both take about 0.06 to 0.07 s of CPU. The gap in executions grows with the number of rows. For a full day on many courts the bulk path would scale far better.
* **Finding: statement triggers fire for each FORALL element.** Oracle runs a `FORALL` as one execution of the SQL, but it fires BEFORE/AFTER STATEMENT triggers once per element. So the audit work (32 inserts, 32 holiday checks, 16 compound-trigger updates) is the same in both traces, and AUDIT_LOG gets one row per booking with `rows_affected = 1` (see `queries/phase6_audit_queries_output.txt`, Q7). The rule is still enforced correctly. It is just that the audit trigger, not the business SQL, now takes most of T2's executions (80 of 136).

## Improvements this suggests

1. Use the bulk path (`close_court_for_day`) for any multi-booking job. Keep `prc_cancel_booking` for a single customer request.
2. Cache the refund settings in a package variable, once per call, instead of running `fn_get_setting` for every booking.
3. If audit volume matters, check the rule once in a package before a FORALL, or audit with one row for the whole batch. That would cut T2's 80 trigger executions to about five.
