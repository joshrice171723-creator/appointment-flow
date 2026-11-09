# Appointment Flow architecture

Rails serves React, and a separate Sidekiq process runs the reminder worker through a Redis queue. It reads a separate PostgreSQL replica through one SELECT-only gateway. Its own database holds a source cache and the reminder workflow. There is no source HTTP service or write API.

```mermaid
flowchart LR
    Replica[("PMS replica database")]
    Gateway["PmsReplica · SELECT only"]
    Import["Transactional cache import"]
    Store[("App database · cache and workflow")]
    Runner["Sidekiq worker · five-minute job"]
    Policy["Once-daily clinic send batch"]
    Fake["Fake SMS / email adapter"]
    React["React · staff, patient simulator, leadership"]
    Replica --> Gateway --> Import --> Store
    Runner --> Import
    Runner -->|"Reconcile follow-ups"| Store
    Runner --> Policy --> Fake --> Store
    Store -->|"GET reads"| React
    React -->|"POST replies and staff actions"| Store
```

| Owner | Records |
| --- | --- |
| PMS replica | Clinics, patients, and appointments with clinic wall-clock times. Appointment status is read as supplied; no outcome overlay or arrival-time table is required. |
| Appointment Flow | Cached source records, visit revisions, confirmations, contact permissions, opt-outs, send receipts, follow-up cases, and history. Clinic ownership comes from the source appointment. |

The demo assumes messaging permission is granted until revoked. Import creates SMS/email grants for new patient/clinic pairs at messaging-enabled clinics and preserves existing grants and opt-outs. This is an app-owned policy, not consent supplied by the PMS. Guardian authorization remains separate and defaults to absent for new pairs. Production permission provenance is not implemented.

`PmsReplica` reads the complete source in a repeatable-read, read-only transaction with a SELECT-only role and connection/statement timeouts. `PmsSnapshot#refresh` owns the app transaction covering its snapshot lock, cached rows, and freshness timestamp. Errors roll them back together. Missing scheduled appointments are marked `missing` in the app cache only after a successful complete read; they retire from outreach without becoming rescheduled outcomes. Complete reads retain guarantors without appointments.

Sidekiq runs ReminderJob at startup and sidekiq-cron enqueues it every five minutes. Failed clinic work is logged and other clinics still run, then the tick raises for retry. Source-read failures preserve cached maintenance and skip sends before raising. The job exposes sanitized failures to Sidekiq, with five retries. Existing database locks and daily markers protect repeated jobs. GET screens do not import, confirm, create cases, or close follow-ups. A failed read leaves the cache and last-success timestamp intact; once five minutes old, it is flagged stale. The replica has its own upstream lag.

The runner maintains follow-ups every five minutes. When a send batch is due, it forces a source read before sending. A clinic runs once per local date, starting at 10 AM, with catch-up before 6 PM. It refreshes the source before evaluating the upcoming reminder window. A clinic lock protects the date recorded with the batch, and a unique visit-and-purpose key prevents duplicate simulated deliveries. If the source is unavailable or stale, the batch remains due. The transport interface separates send policy from the fake adapter.

## Confirmation and follow-up

```mermaid
stateDiagram-v2
    [*] --> Unconfirmed: scheduled revision
    Unconfirmed --> Confirmed: matched affirmative reply or staff confirmation
    Unconfirmed --> Superseded: PMS changes or retires visit
    Confirmed --> Superseded: PMS changes or retires visit
    Superseded --> [*]
```

A change to the patient, clinic, time, or scheduling status retires the old revision. A routine provider or duration edit leaves it intact. A replacement on a different row starts with a new confirmation. A staff-recorded cancellation or reschedule holds the old revision while the source catches up. That action writes only to Appointment Flow.

```mermaid
stateDiagram-v2
    [*] --> Attention: unresolved contact, reply, or confirmation
    Attention --> InProgress: staff claims the case
    InProgress --> InProgress: staff records contact attempt
    InProgress --> Resolved: last open issue handled
    Attention --> Resolved: no active issues remain after sync
    InProgress --> Resolved: no active issues remain after sync
    Resolved --> Attention: new issue
```

Delivery, confirmation, follow-up, and attendance are separate facts. A clear affirmative reply can confirm a single matching current visit when the local source snapshot is fresh. Email has receipt context. SMS matching checks the clinic sender and destination across relevant past and future sent visits. Shared contacts and competing matches can require staff review. An old reply cannot confirm a new revision. Historical events remain visible. A staff case can cover several visits and resolving one issue leaves unrelated issues open.

Each closed issue links to its resolution event. The board reads the recorded actor, outcome, and timestamp from that event. Contact decisions use stable reason codes; their displayed sentences do not control queue eligibility. The worker reconciles revisions and follow-ups independently of the send batch. Claims and contact notes may use cached records during an outage. Confirmations and final scheduling outcomes require a successful source read. That cannot eliminate upstream replica lag.

## Access and limits

The local sign-in stub scopes staff by clinic on the server. Leadership receives aggregate data. The patient simulator loads the chosen clinic and patient's conversation. Reset opens directly from Workspaces without a credential. It restores synthetic app examples only. Setup generates relative dates once; runtime uses real time. Tests freeze time with separate source and app databases.

Before production, replace the stub with Apex's identity provider and enforce clinic membership for every staff request, give leadership an explicit aggregate-reporting role, and remove the patient simulator and reset route. The granted-until-revoked policy is an assessment assumption; production needs a verified source of permission evidence. Real-provider secrets, inbound request authentication, and durable delivery reconciliation are not implemented. [DECISIONS.md](DECISIONS.md) records choices and open questions.

## Local packaging

Docker Compose runs PostgreSQL, Rails, Redis with append-only persistence, and a Sidekiq worker with concurrency one. A one-time setup container provisions both databases and roles, then exits. The app does not receive provisioner credentials. Tests use disposable databases. This is local packaging, not production deployment or infrastructure provisioning.


Reminder policy uses fixed English/Spanish templates. Day 7 requests confirmation by SMS; unanswered SMS gets permitted email on day 6. Day 3 repeats SMS only with no reply. Day 1 is an informational reminder for confirmed visits and a YES/NO request for unconfirmed visits. The optional scale profile runs the same importer and batch against disposable databases; it does not expand the interactive seed.

Reporting maps `complete` to completed, `broken` to rescheduled, and `unscheduled` to canceled under the documented demo assumptions. Past scheduled visits remain unknown. The calendar and follow-up details display the source provider name. The replica reader needs only the three supplied tables.

## Reading the Rails code

| Responsibility | Start here |
| --- | --- |
| Shared request transactions, CSRF protection, and conflict handling | `app/controllers/application_controller.rb` |
| Source records, relationships, and reconciliation selection | `app/models/appointment.rb`, `visit.rb`, `patient.rb` |
| Screen data | `app/queries/appointments_query.rb`, `board_query.rb`, `case_detail_query.rb` |
| JSON fields exposed to React | `app/serializers/` |
| Staff claim, contact attempt, and final outcome | `app/services/record_follow_up.rb` |
| Phone/email validation and adult recipient selection | `app/services/contact_policy.rb` |
| Visit reconciliation and daily batch transaction | `app/services/reminder_flow.rb` |
| Applying contact/schedule decisions and recording deliveries | `app/services/reminder_sender.rb` |
| Day 7/6/3/1 timing decisions | `app/services/reminder_schedule.rb` |
| English and Spanish message text | `app/services/message_templates.rb` |
| Reply matching, opt-outs, and reply classification | `app/services/receive_reply.rb` |
| Issue creation and automatic closure | `app/services/follow_up_workflow.rb` |
| Clinic patient roster | `app/queries/contact_profiles_query.rb` |
| Current-revision confirmation and clinic wall-clock conversion | `app/models/visit.rb` |
| Leadership counts and retained message history | `app/queries/operations_query.rb` |
| Shared model/SQL transaction | `app/services/database.rb` |
| Case/calendar reply presentation | `Visit#latest_patient_reply` → `AppointmentSerializer` → `app/frontend/format.js` |
| Bounded reply examples | `test/reply_test.rb` |

For an appointment page, trace controller access checks → `AppointmentsQuery` → appointment/visit models → `AppointmentSerializer` → React. For reconciliation, trace `ReminderFlow#reconcile_appointments` → `Appointment.needing_reconciliation` → `Visit#matches_appointment?`. The old visit is retired under a database lock before a replacement revision is created. Patient, clinic, and time changes require a new confirmation; provider and duration edits do not.

Runtime models connect only to the application database. `PmsRecord` marks source-cache models read-only for ordinary model writes, while the transactional importer uses bulk SQL to update that cache. `PmsReplica` reads the separate source using its SELECT-only role. The database session shares one connection between SQL and Active Record; provisioning uses a separate admin connection.


The visit loader returns `Visit` models with related records preloaded. `ContactPolicy` owns adult/guarantor checks and returns a named `Recipient` value. Serializers format screen responses. Case and calendar queries use `Visit#latest_patient_reply` and `AppointmentSerializer` for shared reply fields, including `declined_reply`. Both screens use `confirmationLabel` from `app/frontend/format.js`. An open review takes display precedence over a recorded confirmation without deleting that confirmation.

Clinic and staff access checks retain `Clinic` and `StaffMember` records. `Clinic.messaging_enabled` selects the usable workspaces; `ClinicSerializer` adds timezone and sender only at the response boundary. The controller's `with_database_transaction` name makes request transaction ownership visible. Reply requests call `ReceiveReply` directly; follow-up mutations call `FollowUpWorkflow` directly instead of forwarding through `ReminderFlow`.

`ReminderSchedule` receives a visit, time, sent messages, response state, and email availability explicitly. `ReceiveReply` uses sent-message records to identify candidates, then confirms through `Visit#confirm!` or creates staff work through `FollowUpWorkflow`. The controller reconciles source changes before passing the case record and explicit staff identity, version, outcome, issue ID, and note to `RecordFollowUp`. The action locks/reloads the case before checking ownership and version. A stale-action result allows reconciliation's automatic closures to commit.

`ReminderFlow#run_daily_batch` owns the transaction covering its date marker and fake deliveries; `ReceiveReply#reply` owns its reply transaction. Staff actions run inside the controller's transaction. Clinic locks serialize sending, replies, and staff changes. `Database.open` supplies the app session; `Database.provision` opens the setup connection. Bulk SQL and Active Record share the app session's connection and rollback. Unexpected runner failures log exception class, cause class, and source location, omitting exception messages that could contain patient text.

These transaction guarantees apply to the fake adapter. A real provider cannot undo a delivered message when our database rolls back; a production adapter needs a durable delivery/reconciliation design.

The report reads appointments in batches and counts the supplied statuses in Ruby. Sent-message history is keyed by appointment, patient, clinic, and original time, so moving an appointment does not move its historical replies. The scale command measures this read too; retained history increases its cost.

Rails migrations own table definitions and version history. Ruby seeds build the synthetic records and walkthrough history. SQL remains at PostgreSQL-specific boundaries: database/account permissions, the separate SELECT-only reader, bulk cache import, concurrency locks, database-clock freshness, and the isolated scale fixture. Controllers, screen queries, reply matching, and follow-up operations use model records.

Controller responsibilities: `ApplicationController` shares request transactions and error handling; `DeskController` handles front-desk work; `PatientsController` handles inboxes and replies; `OperationsController` handles leadership reports; `WorkspacesController` serves the React shell and workspace selection; `DemoController` handles synthetic reset controls. Existing URLs and workspace access checks are preserved.


Database setup: `bin/setup.rb` provisions accounts, calls `bin/setup_replica.rb` for the separate source migrations and `db/replica/seeds.rb`, runs `db/migrate/`, and loads `db/seeds.rb`. `DemoSeed` creates app examples using Active Record. Demo reset clears app records in foreign-key order, imports the current source again, and reloads those examples; it does not recreate tables. There is no compatibility path for older SQL-based demos.
