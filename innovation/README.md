# Phase VII Innovation: SSFMS Web System with Smart Automation

**Rubayiza Bonfils Gael · 28925 · Group C · PDB `c_28925_gael_ssfms_db`**

## What it is

A JavaScript full-stack system that works directly on the live PDB. It has four parts:

1. **Customer website** (`apps/web`, port 5173)
   - **Book a court**: pick a court, a date and a free start hour, then book with a customer ID or register as a new customer. The confirmation shows the customer ID to use next time and a ticket with a QR code that can be downloaded as a PDF (`qrcode` and `jspdf`, made in the browser). Calls `prc_book_online`.
   - **My bookings**: enter your customer ID and your first, last or full name to see your upcoming and past bookings, and cancel any upcoming one or download its ticket again. Calls `prc_cancel_booking`.
2. **Admin app** (`apps/admin`, port 5174), for the facility owner
   - **Dashboard**: how the facility is doing: bookings, customers, money earned, cancellations and no-shows, with charts of money earned per month and per sport and the busiest hours.
   - **Bookings**: upcoming bookings with a cancel button.
   - **Check-in**: staff scan the QR code on a ticket with the camera (`qr-scanner`), or type the booking ID and customer ID. `prc_check_in_booking` checks the ticket and marks it as used (`Completed`), so it cannot be used twice. It opens `CHECKIN_EARLY_MINUTES` (60) before the start and closes when the session ends. It changes `BOOKINGS`, so on a weekday or holiday it is refused like any other change.
   - **Customers**: every customer with their customer ID, and a search by name, so the owner can tell a customer who forgot their ID what it is.
   - **Security**: how many changes were allowed and refused, refused changes per day, and the latest changes with who made them (website, staff or database owner).
3. **API** (`apps/api`, port 3000): a NestJS server that connects to Oracle as `SSFMS_API` and returns JSON. It calls PL/SQL procedures and reads views; it never writes to a table itself.
4. **Smart automation** (`sql/01_innovation_setup.sql`): runs inside the database with `DBMS_SCHEDULER`, so it works even when the apps are closed. The apps do not show its alerts; read them in SQL*Plus with `SELECT * FROM ssfms_alerts ORDER BY alert_id DESC;`.
   - `SSFMS_JOB_ALERTS` runs every hour and calls `pkg_automation.generate_alerts`. It writes alerts for:
     - users with 3 or more denied changes in 24 hours (HIGH),
     - public holidays in the next 7 days (INFO),
     - days in the next week where less than 10% of court hours are booked (INFO, suggests the OFFPEAK5 promo),
     - sessions that already ended but are still `Booked` (WARN).
   - `SSFMS_JOB_CLOSE_OUT` runs on Saturday and Sunday at 22:30 and marks finished sessions `Completed`. It changes `BOOKINGS`, so the Phase VI rule applies to it too. On a weekday or holiday it is denied and writes a `CLOSE_OUT_BLOCKED` alert instead.

Both apps show whether changes are allowed today, from `fn_dml_block_reason`.

**Business rules stay in PL/SQL.** The apps calculate nothing themselves. Prices, discounts, free-slot checks, refunds and the weekday/holiday rule are all decided by the Phase V and VI code. A booking made on a weekday is denied with ORA-20100 and logged in `AUDIT_LOG`, exactly as it is in SQL*Plus. The app shows the database message and says nothing was saved; it never retries or works around the rule.

## Tools and versions

| Part | Tools |
|---|---|
| Runtime | Node.js 22, pnpm 10 (workspace) |
| API | NestJS 11, node-oracledb 6 (thin mode, connection pool), class-validator, TypeScript 5 strict |
| Customer website | React 19, Vite 7, Tailwind CSS 4, shadcn/ui-style components, TanStack Query, Lucide icons |
| Admin app | React 19, Vite 8, TypeScript 7 strict, Tailwind CSS 4, Recharts, TanStack Query, Lucide icons |
| Shared types | `packages/shared` (TypeScript types used by the API and both apps) |
| Database | Oracle 21c XE, PDB `c_28925_gael_ssfms_db` |

The admin app is built on the "Secure Vault" React starter by ikuzweelisa, released under CC0 1.0 (public domain); its licence is kept in `apps/admin/LICENSE`. The layout, theme, sidebar and form components come from the starter. The customer website uses the same theme so both apps look alike.

## Folder layout

```
innovation/
├── apps/
│   ├── api/          NestJS API (one module per feature, SQL in repositories)
│   ├── web/          customer website
│   └── admin/        admin app
├── packages/shared/  shared TypeScript types
├── sql/              database additions for Phase VII (run as gael_admin)
└── screenshots/      screenshots of both apps
```

## Database additions (`sql/`)

| Script | Adds |
|---|---|
| `01_innovation_setup.sql` | `SSFMS_ALERTS`, `pkg_automation`, the two scheduler jobs, the dashboard views |
| `02_audit_module.sql` | `AUDIT_LOG.MODULE` and a trigger that fills it from `SYS_CONTEXT('USERENV','MODULE')`, so each audit row shows which app made it (`ssfms-web`, `ssfms-admin`) |
| `03_prc_book_online.sql` | `prc_book_online`: registers a new customer if needed, then calls `prc_create_booking` with `p_booked_via => 'Web'`, all inside one savepoint |
| `04_api_views.sql` | `vw_court_list`, `vw_customer_options`, `vw_booking_lookup`, `vw_alerts` |
| `05_api_role.sql` | `ssfms_api_role`: only EXECUTE on the procedures and functions the API uses and SELECT on views; no table privileges |
| `07_max_hours.sql` | raises the `MAX_HOURS_PER_BOOKING` setting from 2 to 4, so a customer can book up to 4 hours in one session; the PL/SQL checks already read this setting, so no code changes |
| `08_prc_check_in.sql` | `prc_check_in_booking` and the `CHECKIN_EARLY_MINUTES` setting: marks a ticket as used when its QR code is scanned; errors ORA-20030 (no booking matches), ORA-20031 (cancelled or already used), ORA-20032 (too early or session over) |
| `06_api_account_tests.sql` | tests run as `ssfms_api`: table access denied, views work, weekday booking denied, injection returns nothing |

## How to run

1. As `gael_admin`, run the database scripts once (from `innovation/sql`):
   ```powershell
   sqlplus -S /nolog "@innovation_run_all.sql" <gael_admin_password>
   ```
2. Create `apps/api/.env` from `apps/api/.env.example` and put the `ssfms_api` password in it:
   ```
   ORACLE_USER=ssfms_api
   ORACLE_PASSWORD=<your_password>
   ORACLE_CONNECT_STRING=localhost:1521/c_28925_gael_ssfms_db
   ORACLE_SCHEMA=GAEL_ADMIN
   PORT=3000
   CORS_ORIGINS=http://localhost:5173,http://localhost:5174
   ```
   `.env` is listed in `.gitignore` and is never committed.
3. From `innovation`, install and start everything:
   ```powershell
   pnpm install
   pnpm dev
   ```
4. Open http://localhost:5173 (customer website) and http://localhost:5174 (admin app).

## API endpoints

All paths start with `/api`.

| Method and path | Does |
|---|---|
| `GET /health` | pool state, PDB name and database user |
| `GET /rule-status` | `fn_dml_block_reason`: allowed today, or WEEKDAY / HOLIDAY |
| `GET /courts`, `GET /options` | `vw_court_list`, `vw_customer_options` (form choices) |
| `GET /availability?courtId=C01&date=2026-12-12` | `fn_is_slot_available` for every hour from 06:00 to 21:00 |
| `POST /bookings` | `prc_book_online` |
| `GET /bookings?customerId=&name=` | `vw_booking_lookup`: that customer's latest 50 bookings, only when the name is the full name or one whole word of it |
| `POST /bookings/:id/cancel` | `prc_cancel_booking`, only when the name matches |
| `GET /admin/dashboard/summary`, `/monthly`, `/by-sport`, `/hourly` | `vw_dashboard_kpis`, `vw_monthly_income`, `vw_court_summary`, `vw_hourly_demand` |
| `GET /admin/customers?q=` | `pkg_secure_search.find_customers` |
| `GET /admin/bookings/upcoming` | `vw_upcoming_bookings` |
| `POST /admin/bookings/:id/cancel` | `prc_cancel_booking` with the owner's reason |
| `POST /admin/check-in` | `prc_check_in_booking` with the scanned code `RBG-TICKET:<booking ID>:<customer ID>` |
| `GET /admin/security` | `vw_audit_daily`, `vw_audit_recent` |

Database errors come back as JSON with the Oracle code and message: ORA-20000 to ORA-20999 (business rules) as HTTP 409, ORA-00942 / ORA-01031 (no access) as HTTP 403.

## Security

| Threat | What the system does |
|---|---|
| Password leak | No password in the code or in git. The API reads it from `apps/api/.env`, which is git-ignored; `.env.example` holds only `<your_password>`. |
| Too much access | The API connects as `SSFMS_API`, never as `GAEL_ADMIN`. Its only role, `ssfms_api_role`, has no table privileges, so even a bug in the API cannot write to a table directly (ORA-00942). |
| SQL injection | Every value is a bind variable (`:name`). Request bodies and query strings are validated with class-validator, and unknown fields are refused. Searching for `x' OR 1=1--` returns an empty list. |
| Business rule bypass | Every change goes through the PL/SQL procedures and the Phase VI triggers. On a weekday the API returns HTTP 409 with ORA-20100, and the attempt is stored in `AUDIT_LOG` with user `SSFMS_API` and its module. |
| Reading other people's bookings | A customer sees or cancels a booking only with both the booking ID and the matching name. |
| Exposure to the network | The API listens on `127.0.0.1` only and accepts browser requests only from the two app origins (CORS). |
| Harmful text | Database text is shown as normal React text, never as HTML. |

## Screenshots

| File | Shows |
|---|---|
| `screenshots/admin_01_dashboard.png` | The six figures and the three charts |
| `screenshots/admin_02_bookings.png` | Weekday banner and upcoming bookings |
| `screenshots/admin_04_customers.png` | Customers page: search by name to find a customer ID |
| `screenshots/admin_03_security.png` | Allowed and refused totals, refused changes per day, and the latest changes |
| `screenshots/web_01_book.png` | The booking form with free hours |
| `screenshots/web_02_book_denied.png` | A booking on Friday 2026-12-11 denied by the database with ORA-20100 |
| `screenshots/web_03_my_booking.png` | Looking up booking BK00505 |
