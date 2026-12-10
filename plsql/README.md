# Phase V: PL/SQL Development

**Name:** Rubayiza Bonfils Gael · **Student ID:** 28925 · **Group:** C
**Project:** SSFMS: Smart Sports Facility Booking and Management System
**PDB:** `c_28925_gael_ssfms_db` · **Schema:** `GAEL_ADMIN`

This phase adds the business logic of the booking app on top of the Phase IV tables: signing up customers, booking, cancelling and moving sessions, and the manager's court-level jobs.

---

## 1. What was built

| # | Script | Object | Kind | Business task |
|---|---|---|---|---|
| 00 | `setup/00_settings_and_sequences.sql` | `SSFMS_SETTINGS`, `SEQ_BOOKING_NO`, `SEQ_CUSTOMER_NO`, status `Booked` | support | Rule values, new ID numbers, status for future sessions |
| 01 | `functions/01_fn_get_setting.sql` | `fn_get_setting` | function: **lookup** | Read one business value (opening hours, refund limits ...) |
| 02 | `functions/02_fn_get_price_tier.sql` | `fn_get_price_tier` | function: **lookup** | Peak / Normal / Off-peak for a day and hour |
| 03 | `functions/03_fn_calc_booking_price.sql` | `fn_calc_booking_price` | function: **calculation** | rate × hours × multiplier |
| 04 | `functions/04_fn_calc_discount.sql` | `fn_calc_discount` | function: **calculation** | Membership / package / promo discount |
| 05 | `functions/05_fn_calc_refund.sql` | `fn_calc_refund` | function: **calculation** | Refund policy 24 h / 2 h |
| 06 | `functions/06_fn_is_slot_available.sql` | `fn_is_slot_available` | function: **validation** | Is the court free for the whole session? |
| 07 | `procedures/07_prc_register_customer.sql` | `prc_register_customer` | procedure (IN, OUT) | Sign up a customer |
| 08 | `procedures/08_prc_create_booking.sql` | `prc_create_booking` | procedure (IN, OUT) | Book a court and record the payment |
| 09 | `procedures/09_prc_cancel_booking.sql` | `prc_cancel_booking` | procedure (IN, OUT) | Cancel and refund |
| 10 | `procedures/10_prc_reschedule_booking.sql` | `prc_reschedule_booking` | procedure (IN, **IN OUT**) | Move a session to the next free slot |
| 11 | `packages/11_pkg_court_ops_spec.sql` | `pkg_court_ops` spec | package | Public court operations |
| 12 | `packages/12_pkg_court_ops_body.sql` | `pkg_court_ops` body | package | Explicit cursors, BULK COLLECT, FORALL, private helpers |
| a1–a5 | `analytics/*.sql` | 5 window-function analyses | queries | Ranking, previous-month comparison, running totals |

**Install everything:** `cd plsql` then `sqlplus /nolog @run_all.sql`. This writes [`run_all_output.txt`](run_all_output.txt).
**Run the analyses:** `cd plsql/analytics` then `sqlplus /nolog @run_analytics.sql`. This writes [`analytics_output.txt`](analytics/analytics_output.txt).
**Run the tests:** see [`../tests/phase5/README.md`](../tests/phase5/README.md).

### Parameter modes used

| Procedure | IN | OUT | IN OUT |
|---|---|---|---|
| `prc_register_customer` | name, age group, customer type | `p_customer_id` (new CUnnnn) | |
| `prc_create_booking` | customer, court, date, hour, hours, players, payment method, booked via, plan **or** promo | `p_booking_id`, `p_price_charged` | |
| `prc_cancel_booking` | booking id, reason, cancel time | `p_refund_amount` | |
| `prc_reschedule_booking` | booking id | | `p_new_date`, `p_new_start_hour`: the requested slot goes in and the slot actually given comes out |
| `pkg_court_ops.close_court_for_day` | court, date, reason | `p_cancelled_count`, `p_refund_total` | |
| `pkg_court_ops.change_court_rate` | court, new rate | `p_repriced_count` | |

### Change made to the Phase IV design

The Phase IV data only describes sessions that already happened (`Completed`, `Cancelled`, `No-Show`). A booking made today for next week has not been played yet, so marking it `Completed` would be wrong. `00_settings_and_sequences.sql` therefore adds a fourth status, **`Booked`**. It extends `ck_bookings_status`, makes `Booked` the column default, and adds it to the unique index `idx_bookings_active_slot` so that a booked session holds its court and hour exactly like a played one. None of the 4,820 loaded rows change.

---

## 2. Design questions

### Q1. Which business problem does each procedure and function solve, and why should that logic live in the database?

| Object | Problem it solves |
|---|---|
| `fn_get_setting` | The venue's rules (06:00–22:00, 24 h / 2 h refund, 8 players for TEAMNIGHT10 ...) change over time. All code reads them from one table. |
| `fn_get_price_tier` | The app must show the right price before the customer pays. The tier depends on weekday/weekend and the hour. The rule matches all 4,820 loaded bookings (test F2-15). |
| `fn_calc_booking_price` | Price = court rate × hours × tier multiplier. It matches the stored `original_price` of every loaded booking (test F3-06). |
| `fn_calc_discount` | Turns "Monthly Basic", "10-Hour Pack" or "WELCOME10" into money, using the percentages in `PLANS` / `PROMO_CODES`. |
| `fn_calc_refund` | Applies the refund policy: full refund 24 h or more before the start, half from 2 h, nothing later. Customers argue about refunds, so it must be exact and identical everywhere. |
| `fn_is_slot_available` | Stops double-booking. The Phase IV unique index only blocks two sessions that **start** at the same hour; this function also blocks a booking that overlaps a 2-hour session (tests F6-03, F6-04, P2-12). |
| `prc_register_customer` | Sign-up: creates the next CUnnnn number and checks age group / type. |
| `prc_create_booking` | The core task of the app. It checks the customer, date, players and free slot, prices the session, applies the single allowed discount with its rules (Student plan only for students, WELCOME10 only on a first booking, OFFPEAK5 only off-peak, TEAMNIGHT10 only 2 h with 8+ players), then saves the booking **and** its payment. |
| `prc_cancel_booking` | Cancels, works out the refund and sets the payment status (Refunded / Partially Refunded / Paid / Package Credit). |
| `prc_reschedule_booking` | Moves a session. If the requested hour is taken, it finds the next free hour that day and re-prices the session for its new tier. |
| `pkg_court_ops.close_court_for_day` | A court is shut (repair, rain): every booking on it that day is cancelled with a full refund, because the venue is at fault. |
| `pkg_court_ops.change_court_rate` | The manager changes a rate. Upcoming bookings get the new price only if it is **lower** (price protection: a customer never pays more than they were quoted). |
| `pkg_court_ops.court_occupancy_pct` | Share of opening hours a court was in use, for reports. |

**Why in the database and not the app:** customers book from both the **Mobile App** and the **Web** (`booked_via`). If the price, discount and refund rules lived in each app, the two would drift apart and the same session could cost different amounts. In the database there is one copy of each rule, and both apps call it. Other reasons:
- **Atomicity.** A booking and its payment are saved in one call, inside the same transaction as the checks. An app that does "check slot", then "insert booking", then "insert payment" over the network can leave a booking with no payment if the connection drops.
- **Concurrency.** The slot check and the insert run next to the data. `FOR UPDATE` locks a booking before a cancel or a move, so two refunds of the same booking are impossible. The unique index catches the last-moment race (`DUP_VAL_ON_INDEX` becomes ORA-20005).
- **Fewer round trips.** `close_court_for_day` cancels a whole day in a few bulk statements instead of one request per booking.
- **Security.** The app account can be given `EXECUTE` on the procedures only, never direct `UPDATE` on `payments`.

### Q2. How will the code keep working if a column's data type or size changes?

- **Every** parameter, variable and return type that holds column data is anchored with `%TYPE`, for example `p_booking_id IN bookings.booking_id%TYPE` and `RETURN payments.refund_amount%TYPE`. If `booking_id` grows from `VARCHAR2(10)` to `VARCHAR2(12)`, the code picks it up on recompile with no edit.
- Whole rows are read into `%ROWTYPE` records (`v_booking bookings%ROWTYPE`, `v_plan plans%ROWTYPE`, `courts%ROWTYPE` in the package), so added columns need no change.
- The package's collections are typed from columns: `TYPE t_id_tab IS TABLE OF bookings.booking_id%TYPE`.
- Size problems are caught, not left to crash. Assigning a too-long reason to `v_reason bookings.cancel_reason%TYPE` raises `VALUE_ERROR`, which becomes the message "reason is too long (max 40 characters)" (tests P3-12, K1-11). Oracle invalidates dependent objects after a column change, and `run_all.sql` recompiles them and lists any that are not `VALID`.

### Q3. Which values might change, and how are they kept out of the code?

| Value | Where it lives | Read by |
|---|---|---|
| Opening hours 06:00–22:00 | `SSFMS_SETTINGS.OPEN_HOUR / CLOSE_HOUR` | tier, slot, reschedule, occupancy |
| Max hours per booking (2), max players (30) | `MAX_HOURS_PER_BOOKING`, `MAX_PLAYERS` | price, slot, create booking |
| Tier hour limits (11, 17, 9, 18) | `WD_OFFPEAK_UNTIL`, `WD_PEAK_FROM`, `WE_PEAK_FROM`, `WE_PEAK_UNTIL` | `fn_get_price_tier` |
| Refund policy (24 h, 2 h, 50 %) | `FULL_REFUND_HOURS`, `HALF_REFUND_HOURS`, `HALF_REFUND_PCT` | `fn_calc_refund` |
| TEAMNIGHT10 limits (2 h, 8 players) | `TEAMNIGHT_HOURS`, `TEAMNIGHT_MIN_PLAYERS` | `prc_create_booking` |
| Bulk batch size (100) | `BULK_FETCH_LIMIT` | `pkg_court_ops` |
| Court rates | `COURTS.hourly_rate` (changed by `change_court_rate`) | `fn_calc_booking_price` |
| Tier multipliers | `PRICE_TIERS.price_multiplier` | `fn_calc_booking_price` |
| Plan / promo percentages | `PLANS.discount_pct`, `PROMO_CODES.discount_pct` | `fn_calc_discount` |
| New ID numbers | `SEQ_BOOKING_NO`, `SEQ_CUSTOMER_NO` (start after the loaded maximum) | create / register |

Changing a rule is one `UPDATE ssfms_settings ...` with no recompile. Test K1-07 does exactly that: it sets `BULK_FETCH_LIMIT` to 2 to force several fetch rounds. Two things stay in code on purpose. One is the **names** of tiers and statuses (`'PEAK'`, `'Booked'`), which are keys that check constraints already fix. The other is the eligibility rule of each promo code, which is real logic rather than a number. Each one sits in a single place, with a comment.

### Q4. Which Oracle errors can each subprogram raise, and how are they turned into messages a user understands?

Every subprogram has an exception section. Predefined exceptions (`NO_DATA_FOUND`, `DUP_VAL_ON_INDEX`, `VALUE_ERROR`), Oracle errors given names with `PRAGMA EXCEPTION_INIT` (ORA-02290 check constraint, ORA-01400 NOT NULL, ORA-12899 value too large) and user-defined exceptions (`e_slot_taken`, `e_invalid_discount`, `e_not_cancellable`, `e_no_free_slot`, `e_bad_rate` ...) all end in `RAISE_APPLICATION_ERROR` with a fixed code and a plain sentence that names the bad value:

| Code | Meaning | Raised by (examples) | Example message (from the test output) |
|---|---|---|---|
| ORA-20001 | Setting missing | `fn_get_setting` | Setting "NOT_A_SETTING" is not defined. Add it to SSFMS_SETTINGS. |
| ORA-20002 | Date / time not allowed | tier, slot, create, reschedule, package | Booking date 2026-12-09 is missing or in the past. Book today or later. |
| ORA-20003 | Court not found | price, slot, package | Court "C99" does not exist. |
| ORA-20004 | Customer not found | `prc_create_booking` | Customer "CU9999" does not exist. |
| ORA-20005 | Slot taken | create, reschedule | Court C05 is already booked between 18:00 and 19:00 on 2026-12-14. Choose another time or court. |
| ORA-20006 | Invalid input value | price, discount, create, cancel, package | Players must be between 1 and 30 (got 31). |
| ORA-20007 | Booking / payment not found | refund, cancel, reschedule | Booking "BK99999" does not exist. |
| ORA-20008 | Booking state forbids the action | cancel, reschedule | Booking BK00001 is Completed and can no longer be cancelled. |
| ORA-20009 | Discount not allowed | discount, create | WELCOME10 is only for a new customer's first booking; CU0016 already has 39. |
| ORA-20010 | Invalid customer data | `prc_register_customer` | Age group must be 16-20, 21-25, 26-35, 36-45 or 46+ ... |
| ORA-20011 | No free slot left that day | `prc_reschedule_booking` | Court C10 has no free 2-hour slot on 2026-12-15 from 20:00 onwards. Try another day. |
| ORA-20012 | Rate not positive | `change_court_rate` | Hourly rate must be greater than zero (got 0). |
| ORA-20099 | Unexpected error (original `SQLERRM` attached) | all procedures, `WHEN OTHERS` | prc_create_booking failed: ORA-... |

Rules followed everywhere:
- A procedure's `WHEN OTHERS` first rolls back to its savepoint. It then **re-raises** errors already in the −20000…−20999 range unchanged (so the clear message from a function reaches the user) and wraps anything else as ORA-20099. Errors are never swallowed.
- The package closes its explicit cursor in the handler (`IF c_day_bookings%ISOPEN THEN CLOSE ...`), so a failed call cannot leave the cursor open and break the next call with ORA-06511.
- The app shows the message text and can branch on the code (for example ORA-20005 → "show other free hours").

### Q5. Where should each COMMIT happen: inside the procedure or in the caller? Why?

**In the caller. No Phase V subprogram commits.** Each one that changes data starts with a `SAVEPOINT` (`sp_create_booking`, `sp_cancel_booking`, `sp_reschedule`, `sp_close_court`, `sp_change_rate`) and, on any error, does `ROLLBACK TO` that savepoint before raising.

Why:
- **The caller knows the full unit of work.** A walk-in customer is registered and booked in one visit. If the booking fails, the sign-up should not stay half-done. The caller wraps both calls in its own `SAVEPOINT sp_signup` and rolls back the pair (test T5). If `prc_register_customer` committed by itself, that would be impossible.
- **A procedure undoes only its own work.** `ROLLBACK TO sp_create_booking` removes the booking row whose payment failed. A plain `ROLLBACK` inside the procedure would also wipe out the caller's earlier, successful work (test T1/T2 shows the first booking survives a second booking's failure).
- **Locks are held until the decision.** `FOR UPDATE` locks taken by cancel/reschedule/close stay until the caller commits, so nobody can change those rows in between.
- Tests T3 and T6 prove it: right after a call, a separate (autonomous) transaction cannot see the new booking; after the caller's `COMMIT` it can.

The only `COMMIT`s in Phase V are in the one-off setup script and in the caller code of `04_test_transactions.sql`.

**Units that must succeed or fail together:**

| Unit | Statements | Guarantee |
|---|---|---|
| Create booking | INSERT booking + INSERT payment | `SAVEPOINT sp_create_booking` + rollback on error (tests P2-25..27, T1) |
| Cancel booking | UPDATE booking + UPDATE payment | `SAVEPOINT sp_cancel_booking`, row locked; a missing payment row undoes the booking update |
| Close a court | FORALL UPDATE bookings + FORALL UPDATE payments, in batches | `SAVEPOINT sp_close_court`: all batches or none |
| Change a rate | UPDATE court + FORALL re-price | `SAVEPOINT sp_change_rate` (test K2-11) |
| Sign-up + first booking | register + create | the caller's own savepoint (test T5) |

### Q6. What does each window-function result say about the business, and what decision could it support?

Results are recorded in [`analytics/analytics_output.txt`](analytics/analytics_output.txt) (data from 1 Sep to 30 Nov 2026).

| # | Question | Window functions | What the result shows | Decision it supports |
|---|---|---|---|---|
| a1 | Which courts earn most, overall and within their sport? | `RANK`, `DENSE_RANK … PARTITION BY sport`, `RATIO_TO_REPORT` | The two football pitches earn **38.8 %** of all income (19.4 % each). The two badminton courts together earn only **9.7 %**. Inside each sport the twin courts are almost equal (Football 50/50, Basketball 51/49), so customers do not avoid one court. | Football is the money-maker: protect its peak slots and consider a third pitch. Badminton needs promotion or a lower rate rather than more courts. |
| a2 | Is income growing month to month per sport? | `LAG … PARTITION BY sport` | Every sport grew strongly from Sep to Oct (+22.7 % to +30.3 %). Growth then slowed in Nov (+5.1 % to +10.9 %). Volleyball is the only sport that fell (**−1.1 %**, −37.88). Tennis grew most in both months. | Watch volleyball before it becomes a trend (marketing, a league night). Tennis demand supports adding peak capacity. |
| a3 | How fast does income build up, and is the weekly trend up? | `SUM … ROWS UNBOUNDED PRECEDING`, `AVG … ROWS 3 PRECEDING` | Running income reaches **152,279.19**, matching the dataset card. The 4-week moving average climbs every week, from 7,809 to about 13,243. The last value (10,341) dips only because 30 Nov is a single day. | Income is on a steady upward path, so a target of roughly 13,000+ per week is realistic for planning cash flow and staffing. |
| a4 | Who are the most valuable customers, and how concentrated is income? | `ROW_NUMBER`, cumulative `SUM … OVER`, `NTILE(4)`, `RATIO_TO_REPORT` | The top 10 customers (3 % of customers) bring in **21.1 %** of income. The first quartile (83 customers) brings **67.7 %**, while the bottom quartile brings 3.1 %. The top customer is a Team/Corporate account (CU0031, 5,788.30). | Build a loyalty / priority-booking offer for the top quartile, and a re-activation campaign (for example a WELCOME-style promo) for the bottom quartile. Losing a few top customers would hurt badly. |
| a5 | Which hours are busiest and quietest, weekday vs weekend? | `RANK … PARTITION BY day_type`, `LEAD` | Weekdays: 17:00 is the busiest hour (rank 1, 374), and 17:00–20:00 hold the top 4. Demand jumps **+190** from 16:00 to 17:00 and falls **−187** from 20:00 to 21:00. 12:00–13:00 are the quietest (48–50). Weekends are flat, peaking at 14:00 (136), with 06:00 nearly empty (33). | Roster most staff for 16:00–21:00 on weekdays. Target OFFPEAK5-style promotions at weekday 12:00–15:00, which are not covered by the current off-peak tier (that ends at 11:00). Weekend 06:00 could open later. |

### Q7. How do you prove that every object compiled without errors?

1. Every script ends with `SHOW ERRORS <type> <name>`. In [`run_all_output.txt`](run_all_output.txt) each object reports `No errors.`
2. `run_all.sql` then queries the data dictionary:
   - `USER_OBJECTS`: all 12 Phase V objects (6 functions, 4 procedures, package spec and body) are listed with `STATUS = VALID`.
   - `USER_ERRORS`: `no rows selected`.
   - `COUNT(*) … WHERE status <> 'VALID'` returns **0**.
3. The tests actually run every object (165 checks, all PASS), which a stub that only compiled could not pass.
4. Screenshots of these queries, with the PDB name visible, are in `screenshots/phase5/`.

### Q8. Naming convention, and why it matters

| Item | Convention | Example |
|---|---|---|
| Standalone procedure | `prc_<verb>_<noun>` | `prc_create_booking` |
| Standalone function | `fn_<verb/what>_<noun>` | `fn_calc_refund`, `fn_is_slot_available` |
| Package | `pkg_<area>` | `pkg_court_ops` |
| Package members | verb_noun, no prefix (the package name is the prefix) | `pkg_court_ops.close_court_for_day` |
| Explicit cursor | `c_<what>` | `c_day_bookings`, `c_upcoming` |
| Cursor parameter | `cp_<name>` | `cp_court_id` |
| User-defined exception | `e_<condition>` | `e_slot_taken`, `e_invalid_discount` |
| Parameter | `p_<column or meaning>` | `p_booking_id`, `p_new_start_hour` |
| Local variable | `v_<name>` | `v_price_charged` |
| Constant | `c_<name>` (local) | `c_peak` |
| Collection type | `t_<what>_tab` | `t_id_tab` |
| Savepoint | `sp_<task>` | `sp_create_booking` |
| Sequence | `seq_<what>_no` | `seq_booking_no` |
| Error codes | fixed per meaning (table in Q4) | ORA-20005 = slot taken |

**Why it matters:**
- **Readability.** The prefix tells you the kind of object at a glance: `fn_` can go inside a `SELECT`, `prc_` cannot.
- **Avoiding bugs.** In `WHERE booking_id = p_booking_id`, if the parameter were also called `booking_id`, Oracle would compare the column with **itself** (always true) and update every row. The `p_` / `v_` prefixes make that mistake impossible.
- **Consistency.** It continues the Phase IV naming (`pk_`, `fk_`, `ck_`, `idx_`).
- **Maintainability.** Another developer can guess names, and keeping one code per meaning lets the apps handle errors reliably.

---

## 3. Cursors and bulk processing

**Which process handles many rows?** Two of the manager's court-level jobs:
- `close_court_for_day` cancels and refunds every `Booked` session of a court on a day (up to 16 one-hour sessions, more if several days are closed).
- `change_court_rate` re-prices every upcoming booking of a court. Over a booking horizon of weeks this can be hundreds of rows.

**How:** both use a **private explicit cursor** declared in the package body (`c_day_bookings`, `c_upcoming`, both `FOR UPDATE`), opened with `OPEN`, read with `FETCH … BULK COLLECT INTO … LIMIT v_limit` inside a loop that ends when a batch is empty, written back with **`FORALL`**, and closed with `CLOSE` (also in the error handler).

**When is bulk faster than row by row?** Each SQL statement run from PL/SQL costs a switch between the PL/SQL and SQL engines. Row by row, 100 bookings means 100 fetches + 200 updates, which is about 300 switches. With BULK COLLECT + FORALL it is 1 fetch + 2 FORALL statements per batch, about 3 switches. `LIMIT` (from `BULK_FETCH_LIMIT`) keeps memory bounded however many rows there are. Test K1-07 forces `LIMIT 2` on 5 bookings to prove the loop handles several rounds and a final partial batch. For a single booking (create, cancel, move), one plain SQL statement is already the fastest, so those procedures do not use bulk code.

`change_court_rate` also shows why a cursor is needed rather than one `UPDATE`: the new price comes from PL/SQL functions (`fn_calc_booking_price`, `fn_calc_discount`) run for each row between the fetch and the `FORALL`.

## 4. Package design (public vs private)

| Part | Visibility | Why |
|---|---|---|
| `close_court_for_day`, `change_court_rate`, `court_occupancy_pct` | **public** (in the spec) | The tasks the manager's screen calls |
| `get_court` | **private** (body only) | Internal check used by all three; callers should not rely on its row format |
| `trace` | **private** | Internal logging to `DBMS_OUTPUT` |
| `c_day_bookings`, `c_upcoming` | **private** cursors | Their `FOR UPDATE` locking must only be used inside a controlled transaction |
| `t_*_tab` collection types | **private** | Implementation detail of the bulk code |

`03_test_package.sql` proves the hiding: calling `pkg_court_ops.get_court` from outside fails to compile with **PLS-00302: component 'GET_COURT' must be declared**.

## 5. Files produced by running the scripts

| File | Contains |
|---|---|
| [`run_all_output.txt`](run_all_output.txt) | Install log, `No errors.` per object, `USER_OBJECTS` VALID list, empty `USER_ERRORS` |
| [`analytics/analytics_output.txt`](analytics/analytics_output.txt) | Results of a1–a5 |
| `../tests/phase5/*_output.txt` | Test results, Expected vs Actual |
