# Phase VI Report: Advanced Programming and Auditing

| | |
|---|---|
| Student | Rubayiza Bonfils Gael |
| Student ID | 28925 |
| Group | C |
| Project | SSFMS: Smart Sports Facility Booking and Management System |
| PDB | `c_28925_gael_ssfms_db` (Oracle 21c XE), owner schema `GAEL_ADMIN` |

> Screenshots go in `screenshots/phase6/`. The list there says which shot belongs to which section. Export this file to `docs/phase6_report.pdf` once they are added.

## The rule and how it is built

**Rule:** employees may not INSERT, UPDATE or DELETE on a weekday (Monday to Friday) or on a public holiday that falls in the upcoming month. Changes are allowed only on a Saturday or Sunday that is not a holiday.

| Piece | File (`plsql/triggers/`) | Role |
|---|---|---|
| `HOLIDAYS` | `00_holidays_and_audit_log.sql` | Public holidays: date (primary key) and name. Loaded with 15 Rwandan holidays from Dec 2026 to Dec 2027. |
| `AUDIT_LOG` | same | One row per attempt: user, OS user, host, time, date the rule used, simulated Y/N, table, operation, ALLOWED/DENIED, rows affected, message, details. |
| `pkg_clock` | `01`, `03` | Gives "today". The owner can simulate a date for their own session, for testing only. |
| `fn_dml_block_reason` | `02` | The check: returns `HOLIDAY: <name>`, `WEEKDAY`, or NULL (allowed). |
| `pkg_audit` | `04` | `enforce_rule` writes the audit row in an autonomous transaction, then raises ORA-20100 (weekday) or ORA-20101 (holiday). `complete` adds the row count afterwards. |
| 6 simple triggers | `05` | BEFORE INSERT OR UPDATE OR DELETE, statement level, on COURTS, CUSTOMERS, PRICE_TIERS, PLANS, PROMO_CODES, PAYMENTS |
| Compound trigger | `06` | `trg_bookings_dml_compound` on BOOKINGS |
| `pkg_secure_search` | `07` | SQL-injection-safe search and count |
| Roles and users | `08` | `SSFMS_EMPLOYEE` / `SSFMS_STAFF`, `SSFMS_REPORTING` / `SSFMS_VIEWER` |

Install: `plsql/triggers/run_phase6.sql`. All objects are VALID, 7 triggers are ENABLED, and there are 0 invalid objects.

---

## Q1. How are holidays of the upcoming month found, and what about month and year end?

`fn_dml_block_reason(p_check_date, p_ref_date)` looks for the date in `HOLIDAYS` only inside the window **[today, ADD_MONTHS(today, 1))**:

```sql
-- v_check_date / v_ref_date = TRUNC(NVL(parameter, pkg_clock.today))
SELECT MIN(holiday_name) INTO v_holiday FROM holidays
 WHERE holiday_date  = v_check_date
   AND holiday_date >= v_ref_date
   AND holiday_date <  ADD_MONTHS(v_ref_date, 1);
```

* **Month end:** `ADD_MONTHS` moves the end back to the last day of a shorter month. From 31 Jan 2027 the window ends on 28 Feb 2027 (test R1-13). Hand-made arithmetic such as `+ 30` would drift.
* **Year end:** these are plain DATE comparisons, so they cross 31 December with no special code. On 31 Dec 2026, Saturday 2 Jan 2027 is found as a holiday (R1-08).
* **Window edges:** the end is exclusive. On 15 Jul 2027, 15 Aug 2027 (Assumption Day) is outside the window. On 16 Jul it is inside (R1-11, R1-12). Labour Day, 1 May 2027, is ignored on 10 Dec 2026 but found on 15 Apr 2027 (R1-09, R1-10).
* **Order of checks:** the holiday check runs first, so a holiday that is also a weekday gets the more specific message (Christmas, R1-07). A Saturday holiday is denied even though Saturdays are open (Boxing Day, R1-06).
* **Fails closed:** if the check itself errors, the change is denied, not allowed.
* `TRUNC` removes the time part, and a CHECK constraint on `HOLIDAYS` keeps only whole days, so 23:59 on a holiday still matches.

## Q2. Why use a compound trigger on BOOKINGS?

BOOKINGS is the busiest table and is changed in bulk (Phase V `close_court_for_day` uses FORALL). The audit needs three things that happen at different times:

1. **BEFORE STATEMENT:** check the rule **once** and stop the statement before any row changes. A row-level trigger would check 1,000 times for a 1,000-row update.
2. **AFTER EACH ROW:** count the rows and collect the booking ids.
3. **AFTER STATEMENT:** write the totals (`rows_affected`, `booking_id: BK00001,BK00002,...`) to the audit row.

A compound trigger keeps one set of variables (`g_audit_id`, `g_rows`, `g_ids`) for the whole statement, across all of its timing points. With separate triggers this would need a package for shared state that must be reset by hand and can leak between statements after an error. Test E-05 shows `3 | booking_id: BK00001,BK00002,BK00003` for a 3-row update. E-06 shows that a 0-row update is still logged (`0 | no rows matched`). The other six tables only need the rule, so they use simple statement-level triggers.

## Q3. How are denied attempts still logged when the statement is rolled back?

When a trigger raises an error, Oracle rolls the statement back, and that would also remove a normal INSERT into AUDIT_LOG. So `pkg_audit.write_log` is declared with `PRAGMA AUTONOMOUS_TRANSACTION`. It runs in its own transaction, inserts the audit row, and **commits only that row**. Then the trigger raises ORA-20100 or ORA-20101. The user's work is rolled back, but the audit row stays.

Test A-01/A-02: a DELETE on PAYMENTS on a holiday is denied. Then the test issues a full `ROLLBACK`. The DENIED count in AUDIT_LOG is still +1, and the test customers are gone (A-03). The completion step (`pkg_audit.complete`) is autonomous too. If a statement passes the rule but then fails on a constraint, its row stays ALLOWED with `rows_affected` empty (E-11/E-12). That shows the attempt happened but changed nothing.

The audit tables cannot be tampered with: employees have no privilege on AUDIT_LOG, so a DELETE by SSFMS_STAFF gets ORA-00942 (S-07).

## Q4. TKPROF: compare the two transactions (parse, execute, fetch)

Full details are in [`trace/README.md`](../trace/README.md). Both transactions cancel and refund the same 16 bookings (total 561).

| Recursive totals | Parse | Execute | Fetch | Consistent gets |
|---|---:|---:|---:|---:|
| T1: 16 × `prc_cancel_booking` | 42 | 227 | 81 | 245 |
| T2: `pkg_court_ops.close_court_for_day` (BULK COLLECT + FORALL) | 41 | 136 | 35 | 99 |

* **Parse** is the same. Bind variables and PL/SQL's cursor cache mean each statement is parsed once (TKPROF `Parse 1` for each business statement).
* **Execute −40%, Fetch −57%, logical reads −60%.** T1 runs lock, read, refund setting and two updates for every booking. T2 runs one bulk fetch and one FORALL update per table.
* **Finding:** Oracle fires statement-level triggers **once per FORALL element**. So the audit work (32 inserts, 32 holiday checks, 16 compound-trigger updates) is the same in both traces. In T2 the triggers account for 80 of the 136 executions.
* **Improvements:** use the bulk path for multi-booking jobs; cache settings once per call; consider one audit row per batch.

## Q5. Access control

Least privilege, through roles:

| Role / user | Can | Cannot (tested) |
|---|---|---|
| `SSFMS_EMPLOYEE` → `SSFMS_STAFF` | read COURTS, PRICE_TIERS, PLANS, PROMO_CODES; read and change CUSTOMERS, BOOKINGS, PAYMENTS (subject to the rule); run the booking procedures and `pkg_secure_search` | change COURTS (ORA-01031, S-05); read or delete AUDIT_LOG (ORA-00942, S-06/S-07); add a holiday (S-08); call `pkg_clock` to fake a weekend (PLS-00201, S-09) |
| `SSFMS_REPORTING` → `SSFMS_VIEWER` | read the four `vw_*` report views | read base tables (V-02); insert (V-03); delete through a view (ORA-01031, V-04); run procedures (V-05) |
| `GAEL_ADMIN` (owner) | everything, and the only one who can read AUDIT_LOG, edit HOLIDAYS and simulate dates | the rule still applies to the owner: owner DML on a weekday is denied too |

* Privilege errors are raised before the statement runs, so S-05 to S-08 never reach a trigger and are not in AUDIT_LOG. Oracle refuses them outright.
* Rule denials are logged under the real user: SSFMS_STAFF's three weekday attempts appear in AUDIT_LOG with `db_user = SSFMS_STAFF` (02 test, Part 3).
* `pkg_clock.set_test_date` checks `SESSION_USER = owner` in its own code as well, as a second line of defence (ORA-20105).
* The simulated date only lasts for the session and is marked `date_simulated = 'Y'` in every audit row it affects. Simulated tests are always visible (audit query Q6).

## Q6. SQL injection

Static SQL in PL/SQL is safe by design: values are always bound. The risk is dynamic SQL built from user text. `pkg_secure_search` shows the three defences:

1. **Bind variables for values.** The name search is `... WHERE UPPER(customer_name) LIKE :b_name`, opened `USING '%' || UPPER(p_name_part) || '%'`. The input is data and is never parsed as SQL.
2. **Whitelist for identifiers.** A sort column or table name cannot be bound. So it must match a fixed list (`customer_name`, `customer_id`, `customer_type`, `age_group`, and 7 tables). Anything else gets ORA-20110 or ORA-20111 with a clear message.
3. **DBMS_ASSERT** (`SIMPLE_SQL_NAME`, `SQL_OBJECT_NAME`) as a second check on the whitelisted name, plus a length limit (50 characters, ORA-20112).

Proof (`tests/phase6/03_test_sql_injection.sql`, 14/14):

| Input | Unsafe concatenation | `pkg_secure_search` |
|---|---|---|
| `x' OR '1'='1` as a name | returns **all 330** customers (J-01) | 0 rows, treated as text (J-06) |
| `bookings WHERE 1=0` as a table | count falsified to 0 (J-02) | ORA-20111 (J-10) |
| `courts HAVING 1=0 UNION ALL SELECT COUNT(*) FROM audit_log` | reads the hidden AUDIT_LOG (J-03) | ORA-20111 (J-11) |
| `customer_name; DROP TABLE courts` as a sort | n/a | ORA-20110 (J-07); COURTS still has 10 rows (J-14) |

Privileges are the last line of defence: even a successful injection in SSFMS_STAFF's session could not read AUDIT_LOG.

## Q7. How were weekend and holiday cases tested on a weekday?

The real date was Thursday 10 December 2026. Waiting for Saturday is not a test strategy, so all date logic reads "today" from `pkg_clock.today`:

* Normally it returns `TRUNC(SYSDATE)`.
* The **owner** can call `pkg_clock.set_test_date(DATE '2026-12-12')` for **their own session only**. Other sessions and employees are not affected and cannot call it.
* Every audit row stores the date the rule used and whether it was simulated. Testing never hides the real behaviour.
* The pure function also takes the dates as parameters, `fn_dml_block_reason(check_date, ref_date)`, so edge dates (month end, year end, window limits) are tested directly with no clock at all (R1-01 to R1-13).
* The real-date path was also tested. SSFMS_STAFF, who cannot simulate dates, was denied on the real Thursday (S-02 to S-04, `date_simulated = 'N'`).
* `pkg_clock.next_open_day` finds the next weekend day that is not a holiday. The Phase V tests use it so they keep passing (165/165) now that the rule is active.

## Q8. Feedback

* **What worked:** separating *the decision* (a pure function), *the clock* (a package) and *the logging* (an autonomous package) made each piece small and testable. The triggers became one line each.
* **What surprised me:**
  * Adding the rule broke my own Phase V tests and the bulk procedure on weekdays. A rule like this affects batch jobs and admins, not only employees, so it needs a controlled way to test.
  * TKPROF showed that statement triggers fire once per FORALL element, which multiplies audit rows for bulk jobs.
  * Oracle also wraps the clear message in ORA-04088 and ORA-06512 lines. The application should show only the first line.
* **What I would change in a real system:**
  * add an approved-exception table (an emergency change window signed off by a manager) instead of disabling triggers;
  * load holidays from an official calendar each year;
  * archive AUDIT_LOG by month;
  * move the audit to one row per batch for bulk jobs.

---

## Test evidence summary

| Area | Result |
|---|---|
| Install (`run_phase6.sql`) | all VALID, 7 triggers ENABLED, 0 invalid |
| Rule and audit tests | 49/49 PASS |
| Access control | every EXPECTED answer matched (ORA-20100, ORA-01031, ORA-00942, PLS-00201) |
| SQL injection | 14/14 PASS |
| Phase V regression | 165/165 PASS |
| TKPROF | `trace/t1_row_by_row_tkprof.txt`, `trace/t2_bulk_tkprof.txt` |
| Audit queries | `queries/phase6_audit_queries.sql` with output |
