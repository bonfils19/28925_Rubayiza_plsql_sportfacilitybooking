# Phase V tests

**Name:** Rubayiza Bonfils Gael · **Student ID:** 28925 · **Group:** C · **Project:** SSFMS · **PDB:** `c_28925_gael_ssfms_db`

## How to run

From this folder (`tests/phase5`), after `plsql/run_all.sql`:

```
sqlplus /nolog @00_pkg_test_util.sql
sqlplus /nolog @01_test_functions.sql
sqlplus /nolog @02_test_procedures.sql
sqlplus /nolog @03_test_package.sql
sqlplus /nolog @04_test_transactions.sql
```

Each script spools its own `*_output.txt` (the recorded results), prints `SHOW USER` and `SHOW CON_NAME` at the top, and finishes with a check that the data is back to its starting state (4,820 bookings, 4,820 payments, 330 customers).

## Results

| Script | Tests | Checks | Passed | Failed | Output |
|---|---|---:|---:|---:|---|
| `01_test_functions.sql` | 6 functions (F1–F6) | 64 | 64 | 0 | [`01_test_functions_output.txt`](01_test_functions_output.txt) |
| `02_test_procedures.sql` | 4 procedures (P1–P4) | 57 | 57 | 0 | [`02_test_procedures_output.txt`](02_test_procedures_output.txt) |
| `03_test_package.sql` | `pkg_court_ops` (K1–K3) + private-member check | 31 | 31 | 0 | [`03_test_package_output.txt`](03_test_package_output.txt) |
| `04_test_transactions.sql` | SAVEPOINT / ROLLBACK / COMMIT (T1–T6) | 13 | 13 | 0 | [`04_test_transactions_output.txt`](04_test_transactions_output.txt) |
| **Total** | | **165** | **165** | **0** | |

## Answers to the testing questions

**1. Which normal inputs should succeed, and do they?**
Every subprogram has "Normal" tests, and all pass. Examples:
- a peak tennis booking is charged 26.00 and saved as `Booked` with a `Card/Paid` payment (P2-01..03);
- WELCOME10 on a new customer's first booking gives 35.10 (P2-04);
- a 10-Hour Pack booking is charged 0 and paid by package credit (P2-06);
- cancelling 48 h ahead refunds 26.00 in full (P3-01);
- closing C04 for a day cancels 3 bookings and refunds 52.80 (K1-01, K1-02).

The functions are also checked against all 4,820 loaded bookings. `fn_get_price_tier` and `fn_calc_booking_price` give 0 mismatches with the stored tier and price (F2-15, F3-06).

**2. Which edge cases sit on the boundaries of the business rules, and how does the code behave there?**

| Rule | Boundary tested | Result |
|---|---|---|
| Opening hours 06:00–22:00 | 06:00 start; 20:00–22:00 ends exactly at closing | accepted (F2-05, F6-06, P2-09) |
| | 05:00; 22:00; 21:00 + 2 h | rejected ORA-20002 (F2-16, F2-17, F6-09) |
| Price tiers | 10:00 / 11:00, 16:00 / 17:00, Sat 08:00 / 09:00, 17:00 / 18:00 | correct tier on each side (F2-06..F2-14) |
| Refund policy | exactly 24 h → full; 23 h 59 min → half; exactly 2 h → half; 1 h 59 min → 0; after start → 0 | all correct (F5-03..F5-07, P3-04, P3-05) |
| Overlap | 16:00–18:00 next to 18:00–20:00 → free; 17:00–19:00 → taken; 19:00 inside → taken | correct (F6-03..F6-05, P2-12) |
| Players | 30 (max) accepted, 31 rejected | P2-10, P2-18 |
| TEAMNIGHT10 | 7 players (one below the minimum of 8) rejected | P2-21 |
| Bulk LIMIT | 5 rows with LIMIT 2 → rounds of 2 + 2 + 1, all processed | K1-07, K1-08 |
| Price protection | rate down → re-priced; rate up → old price kept | K2-01..K2-06 |
| Others | price 0, promo typed in lower case, cancelled booking frees the slot, moving a booking onto its own slot, closing the same day twice | all handled (F4-06, F4-07, F6-08, P4-04, K1-06) |

**3. Which invalid inputs must be rejected, and what error does each one raise?**
Each invalid test expects one specific code, and the test only passes if exactly that code is raised. The user message is printed under the line. Examples: unknown court → ORA-20003; unknown customer → ORA-20004; slot taken → ORA-20005; 3 hours / 31 players / reason too long → ORA-20006; unknown booking → ORA-20007; cancel a completed or already-cancelled booking → ORA-20008; WELCOME10 on a repeat customer, OFFPEAK5 at peak, Student plan for an Individual → ORA-20009; bad age group → ORA-20010; no free slot left → ORA-20011; rate 0 → ORA-20012. The full code list is in [`plsql/README.md`](../../plsql/README.md#q4-which-oracle-errors-can-each-subprogram-raise-and-how-are-they-turned-into-messages-a-user-understands).

**4. How is each test recorded so a reader can compare expected and actual?**
`pkg_test_util` prints one line per check:

```
ID     Test case                               Expected      Actual        Result
P2-11  Invalid: same court and hour as P2-01   ORA-20005     ORA-20005     PASS
       message: ORA-20005: Court C05 is already booked between 18:00 and 19:00 on 2026-12-14. ...
```

The line has an ID (F = function, P = procedure, K = package, T = transaction), a description that starts with Normal / Edge / Invalid / Rollback, the expected value, the actual value, and PASS or FAIL. A summary line closes every script. The spooled `*_output.txt` files are the permanent record.

**5. How can you prove that a transaction which fails part-way leaves the data unchanged?**
- **P2-25..P2-27 and T1-01..T1-04:** `prc_create_booking` is called with payment method `Cash`. The booking INSERT succeeds, then the payment INSERT breaks `ck_payments_payment_method`. Afterwards the bookings and payments counts are unchanged, and the slot is still free, so `ROLLBACK TO sp_create_booking` removed the half-written booking.
- **T2-01:** a successful booking made just before the failing call is still there. The savepoint undoes only the failed call, not the caller's earlier work.
- **P3-13, P4-06, K1-13, K2-11:** after failed cancel / reschedule / close / rate-change calls, the booking, hour and rate are unchanged.
- **T3-01 / T6-01:** an autonomous transaction (which sees only committed data, like another user) cannot see a new booking until the caller commits.
- **T5:** the caller's own `SAVEPOINT sp_signup` undoes "register customer + first booking" together when the booking fails.
- Every script ends with the row counts back at 4,820 / 4,820 / 330.

## Notes

- Test dates are relative (`TRUNC(SYSDATE + 7, 'IW')` is next Monday), so the scripts work on any run date. Expected prices depend only on the day of the week.
- Booking/customer numbers taken from the sequences during tests are not reused after rollback. Gaps in BK/CU numbers are normal and harmless.
