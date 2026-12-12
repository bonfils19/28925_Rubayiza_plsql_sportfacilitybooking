# 28925_Rubayiza_plsql_sportfacilitybooking

### BPMN

Tool Name: Lucid Chart 
[Bpm Link](https://lucid.app/lucidchart/846bccb7-0693-44b3-a530-a0dda63a111d/view)

### Phase V: PL/SQL Development

- Design answers and object list: [plsql/README.md](plsql/README.md)
- Code: [plsql/functions](plsql/functions), [plsql/procedures](plsql/procedures), [plsql/packages](plsql/packages); install with `plsql/run_all.sql`
- Window-function analyses: [plsql/analytics](plsql/analytics)
- Tests and recorded results (165 checks, all passing): [tests/phase5](tests/phase5)
- Screenshots: [screenshots/phase5](screenshots/phase5)
### Phase VI: Advanced Programming and Auditing

- Report (answers Q1–Q8): [docs/phase6_report.md](docs/phase6_report.md)
- Rule (no changes on weekdays or on holidays of the upcoming month), audit, triggers, security: [plsql/triggers](plsql/triggers); install with `plsql/triggers/run_phase6.sql`
- Tests and recorded results (rule 49/49, SQL injection 14/14, access control): [tests/phase6](tests/phase6)
- Audit log queries: [queries](queries)
- SQL Trace and TKPROF comparison: [trace](trace)
- Screenshots: [screenshots/phase6](screenshots/phase6)

### Phase VII: Innovation and Presentation

A JavaScript web system on top of the database, plus smart automation inside the PDB. Full details: [innovation/README.md](innovation/README.md)

- Customer site (React, port 5173): book a court, find or cancel a booking; [innovation/apps/web](innovation/apps/web)
- Admin app (React, port 5174): dashboard, upcoming bookings, customers, security log; [innovation/apps/admin](innovation/apps/admin)
- API (NestJS, port 3000): connects as `SSFMS_API`, a role with no table privileges; every write calls a PL/SQL procedure and every value is a bind variable; [innovation/apps/api](innovation/apps/api)
- Database additions (audit module column, `prc_book_online`, API views, `ssfms_api_role`, scheduler jobs): [innovation/sql](innovation/sql); install with `innovation/sql/innovation_run_all.sql`
- The Phase VI rule still applies: a weekday booking from the website is refused with ORA-20100 and logged in `AUDIT_LOG`
- Run: `pnpm install`, then `pnpm dev` in [innovation](innovation)
- Screenshots: [innovation/screenshots](innovation/screenshots)
- Presentation (10 slides): [presentation/RBG_Sports_Booking_Phase7_Presentation.pptx](presentation/RBG_Sports_Booking_Phase7_Presentation.pptx)
