# Appointment Flow

A Rails and React appointment-confirmation demo with synthetic patients, appointments, and SMS/email deliveries. Use a desktop browser. The app reads a separate PostgreSQL replica with a SELECT-only role and stores its own messages, confirmations, and follow-ups in another database.

## Run with Docker (Linux, macOS, or Windows)

Install Docker with Compose. From the extracted project folder:

```sh
docker compose up --build -d
```

Open [Appointment Flow](http://localhost:8174/). First startup builds React, installs Ruby dependencies, creates both databases, and seeds dates relative to setup time. The one-time `setup` container exits successfully; `app`, `worker`, `redis`, and `db` stay running. Check startup with `docker compose ps -a` and `docker compose logs setup app worker`.

Only port 8174 is published, on loopback. PostgreSQL and Redis stay on the internal Docker network. Compose contains disposable local passwords. The running app receives only its app credential and the SELECT-only replica credential; provisioning credentials belong to setup and tests.

Stop with `docker compose down`; data persists in a volume. To intentionally discard all synthetic data and generate fresh dates, run `docker compose down -v`, then start again. Set `PORT` before startup to choose another web port.

## Try the workflow

1. Open **Front desk** as **Taylor Morgan** at **Austin, TX**. In **Needs attention**, **#102** said `NO`, **#162** asked which visit the reminder meant, and **#167** replied `Yes, but call me.` Open a case, claim it, and record an attempt or outcome.
2. Spanish example: **Patient → Austin → Demo Patient #103 → Email**. A standalone `SÍ` can confirm; `Sí, pero llámame` needs staff review. Open **Patient**, pick **Austin**, then **Demo Patient #161 → Text messages**. Send `YES` to confirm. Try `Yes, but call me.` in **#102 → Email** to create review work. This is a tester's inbox selector, not production patient authentication. It replies to messages already sent by the fake adapter.
3. Open **Apex leadership** to compare the previous month's outcomes. Phoenix supplies historical data without messaging or a front-desk login. Its reply rate has no denominator. Leadership shows completed, rescheduled, canceled, and unknown results using the documented status assumptions.
4. **Reset demo** restores example conversations and follow-ups without changing source records or the date. No password, token, or typed confirmation is required. Other workspaces retain the brief's sign-in stub.

The demo assumes messaging permission is granted until revoked. Import creates SMS/email grants for new patient/clinic pairs at messaging-enabled clinics, without changing existing grants or opt-outs. These grants belong to the app database; the supplied PMS schema contains no consent fields. Guardian authorization is separate and is never granted automatically by import. Production permission provenance is not implemented. One seeded SMS conversation includes a STOP reply through the normal reply handler. Its history remains visible and its opt-out prevents further SMS to that number; STOP does not disable email.

Setup creates five appointments per open day, Monday–Saturday, with the previous month for comparison and upcoming visits through at least the next ten days. All patients are named Demo Patient with compact database IDs. Dates are set once. Past statuses are seeded directly. Future visits stay scheduled until the source changes; elapsed time alone does not establish attendance.

## Automatic work

A separate Sidekiq worker runs ReminderJob at startup and every five minutes through sidekiq-cron. Redis persists queued jobs and retry records. Failed ticks raise sanitized errors for up to five retries. The recurring schedule continues after retries are exhausted. Successful clinic batches remain committed, and their daily markers prevent resending on retries. It refreshes the shared replica cache and reconciles follow-ups even with no browser open. GET requests only read data. The visible board, calendar, case details, and leadership report reload every five minutes.

**Triggering reminders:** starting the Compose stack enables the worker; staff do not press a button. Each clinic gets one send batch per local date at 10 AM, with catch-up before 6 PM after an outage or late startup. The batch reads the source before sending. Appointments booked afterward wait until tomorrow; if they occur before then, staff handle confirmation at booking. Source appointments and send history are the backlog.

At day 7, request YES/NO by SMS (email if SMS is unavailable). At day 6, send permitted email only if the initial SMS has no reply. At day 3, send another SMS request only if no reply or confirmation exists (email if SMS is unavailable). At day 1, send a reminder: confirmed visits get the appointment time with no response requested, while unconfirmed visits still receive a confirmation request. A failed initial SMS can immediately fall back to permitted email. English and Spanish templates use the recipient's language; an authorized adult's language applies to a minor. Consent, opt-outs, current appointment revisions, and recipient checks apply to every send.

Failed source reads preserve the old cache. Staff can claim work and record contact attempts during an outage. Confirming or recording a final scheduling outcome requires a successful source read. Schedule changes happen in the existing PMS. The replica's approximate five-minute lag can add to our five-minute refresh interval; an open screen may then wait until its next five-minute reload.

## Windows launcher

Start Docker Desktop, then run from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\start.ps1
```

The launcher starts the Docker stack, including Sidekiq and Redis. Set `PORT` to choose a different web port.

For Linux or WSL development outside Docker, install Ruby 3.4, Node.js, PostgreSQL 17, and Redis 7+. From `appointment_app/`, run `bundle install`, `npm ci`, `npm run build`, and `bundle exec ruby bin/setup.rb` with `APP_ADMIN_URL`, `PMS_ADMIN_URL`, `DENTAL_DATABASE_URL`, and `PMS_READER_URL` configured. Then start Rails and the worker in separate terminals:

```sh
bundle exec puma -t 1:5 -b tcp://127.0.0.1:8174
REDIS_URL=redis://127.0.0.1:6379/0 bundle exec sidekiq -c 1
```

Runtime uses only `DENTAL_DATABASE_URL` and `PMS_READER_URL`, plus `REDIS_URL` for the worker. Provisioner credentials belong to setup and tests. The worker runs one job at a time, with its recurring schedule in `config/schedule.yml`. Inspect failures with `docker compose logs worker`.

## Tests

```sh
docker compose --profile test run --rm test
```

The suite creates isolated databases ending in `_test` and freezes time only in tests. It checks the source schema and grants, seed dates, cadence, duplicate prevention, reply matching, guardian/consent rules, outages, source changes, follow-up history, and reporting. It does not modify the running demo's databases. After code changes, run `docker compose build` before testing.

Native equivalent from `appointment_app/`: set `DENTAL_DATABASE_URL` to a disposable database ending in `_test`, set `APP_ADMIN_URL` and `PMS_READER_URL` for the same cluster, and run `ruby test/all.rb`. The app loads its locked gems through Bundler, and test setup provisions both isolated databases. Add `--verbose` to see each test's time.

### Browser checks

With the app running, from `appointment_app/`:

```sh
npm ci
npx playwright install chromium
npm run test:ui
```

Eight browser tests run at 1366×768 and 1920×1080 and check patient selection, Spanish history, free-text entry, calendar navigation, leadership reporting, resolved activity history, empty-response errors, clearing a draft when changing patients, and excluding later declines from the Confirmed filter. They do not submit replies or reset data. Backend tests cover the resulting reply transitions. Use a freshly seeded demo so patient #103 has the current Spanish fixture.

### Isolated scale check

```sh
docker compose --profile scale run --rm scale
```

This creates/replaces only `apex_scale_test` and `apex_scale_source_test`. It seeds 60 clinics and 14 open days with 4,000 appointments per day (56,000 total), times a complete replica import and a 4,000-message daily batch, then checks that repeating that batch sends zero duplicates and times leadership reporting. Output is JSON. Normal demo data and dropdowns stay small. Delivery is fake; timing does not include provider latency or prove production capacity. Full-table reads are still used, so growing historical data remains a limit to measure before production.

## Read the code

| File in `appointment_app/` | Responsibility |
| --- | --- |
| `app/services/pms_replica.rb` | Only runtime connection to the SELECT-only source. |
| `app/services/pms_snapshot.rb` | Transactional cache import. |
| `app/jobs/reminder_job.rb`, `config/schedule.yml` | Sidekiq job, retries, and five-minute schedule. |
| `app/services/reminder_runner.rb` | Automatic refresh, follow-up maintenance, daily batches. |
| `app/services/reminder_flow.rb` | Reconciles visit revisions and owns the daily batch transaction. |
| `app/services/reminder_sender.rb` | Applies recipient/schedule decisions and records fake deliveries and contact work. |
| `app/services/reminder_schedule.rb` | Day 7, 6, 3, and 1 decisions. |
| `app/services/receive_reply.rb` | Matches a sent receipt and recipient before confirming or requesting review. |
| `app/services/contact_policy.rb` | Normalizes contact fields and selects an authorized adult. |
| `app/models/visit.rb` | Converts clinic wall time and confirms only the current appointment revision. |
| `app/services/follow_up_workflow.rb` | Opens, reopens, and closes follow-up issues. |
| `app/models/`, `app/queries/`, `app/serializers/` | Records and relationships, screen reads, and explicit response fields. |
| `app/controllers/desk_controller.rb` | Front-desk appointments, board, case details, and staff actions. |
| `app/services/record_follow_up.rb` | Explicit staff-action inputs, ownership/version checks, and outcome recording. |
| `app/frontend/screens/` | One React file per screen. |
| `app/frontend/format.js` | Shared date formatting and confirmation/reply labels. |
| `test/reply_test.rb` | Bounded reply fixtures: recipient matching, ambiguity, and review transitions. |
| `test/contact_policy_test.rb` | Phone/email normalization and adult-recipient selection without a demo reset. |
| `db/migrate/`, `db/schema.rb` | Versioned app database changes and the generated Rails schema. |
| `db/seeds.rb`, `app/services/demo_seed.rb` | Load readable Ruby demo records after importing the source. |
| `db/replica/migrate/`, `db/replica/seeds.rb` | Reproduce the supplied source tables and create fake source records during setup only. |

The app uses Active Record models, plain Ruby services and serializers, esbuild, and one shared `usePage` hook. Internal workflows use model records; serializers define screen responses. Start with `ReminderSchedule` for timing, `ContactPolicy` for recipients, and `ReceiveReply` for reply handling. Rails migrations define the tables, and Ruby seeds build the examples. SQL remains for PostgreSQL database/account permissions, the bulk replica import, locks, the database clock, and the isolated scale fixture. Ordinary screens and workflow record operations use models. Full snapshot imports retain reporting history and guarantor-only patients. Measure the live dataset before designing bounded reads with explicit checks for missing tracked IDs.

For case and calendar reply status, follow `Visit#latest_patient_reply` → `AppointmentSerializer` → `confirmationLabel` in `app/frontend/format.js`. A recorded confirmation remains historical fact; an open reply review takes precedence in the displayed label. `declined_reply` identifies a whole-message NO, separately from no response.

`PmsSnapshot#refresh` owns the transaction for its lock, cached rows, and freshness timestamp. `RecordFollowUp` receives a case record and named action inputs inside the controller's transaction, after appointment reconciliation. Unexpected runner failures log the exception class, cause class, and source location; exception messages are omitted because they can contain patient text.

## Submission contents

The package contains application source, setup scripts, dependency lockfiles, tests, and these documents:

- [DECISIONS.md](DECISIONS.md): choices and tradeoffs.
- [ARCHITECTURE.md](ARCHITECTURE.md): components, data flow, and states.
- [AI_USAGE.md](AI_USAGE.md): tools, uses, and corrections.
- [Human code-quality rubric](apex-human-code-quality-rubric-2026-11-06.md): code-review criteria.
- [Project context](PROJECT_CONTEXT.md) helps reviewers find code and decisions.
- [Test performance audit](TEST_PERFORMANCE_AUDIT.md) records the test timings and run conditions.

Controller responsibilities: `ApplicationController` shares request transactions and error handling; `DeskController` handles front-desk work; `PatientsController` handles inboxes and replies; `OperationsController` handles leadership reports; `WorkspacesController` serves the React shell and workspace selection; `DemoController` handles synthetic reset controls. Existing URLs and workspace access checks are preserved.

## Database changes and demo data

First installation still starts with `docker compose up --build -d`, or the Windows launcher above. `bin/setup.rb` provisions the database accounts, runs the replica migrations and Ruby seed, then runs the app migrations and `db/seeds.rb`. PostgreSQL account creation and SELECT-only grants remain a small setup-only SQL step.

For later app-table changes, from `appointment_app/` with the app database URL configured:

```sh
bundle exec ruby bin/rails generate migration DescribeYourChange
bundle exec ruby bin/rails db:migrate
bundle exec ruby bin/rails db:migrate:status
bundle exec ruby bin/rails db:seed
```

`db:seed` leaves an already-seeded demo alone. Use **Reset demo** to rebuild example conversations and follow-ups from the current source without changing the source database. The source fixture's writable Rails models are loaded only by setup and tests; runtime still reads it through the SELECT-only login.

This version starts a new migration history. It does not upgrade the earlier SQL-based demo layout. To replace an older Docker demo, use `docker compose down -v`, then start again. This discards the disposable demo data. Normal restarts after this one-time rebuild retain data and run only pending migrations.