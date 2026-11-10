# Refactor for the human reader — both stacks

Revision 2 · 2026-11-10. Earlier numerical score systems and unread chapter summaries are superseded. Copy this prompt into a new session:

```text
Refactor the Appointment Flow application for a human Rails/React reader.
Project: C:\Users\joshr\appointment-flow

First read AGENTS.md and these documents completely:
- Ruby-and-Rails-Coding-Guide.md
- Frontend-Coding-Guide.md
- apex-human-code-quality-rubric-2026-11-06.md
- Frontend-Code-Quality-Rubric.md

The guides distinguish actual book teaching, official framework guidance,
project requirements, and editorial application examples. Respect those
distinctions. Follow the linked passage when a design decision depends on
it. If unavailable, report that; do not invent advice from a chapter title.

I want code written for human readers. Existing code establishes behavior
and constraints, not the standard for how new code should be written.
The goal is an understandable application, not a high AI-generated score.
Do not introduce weights, pass thresholds, mandatory architecture, or
file-length targets. Do not modify the guides to justify your work.

How to decide
For each structural change, name the concrete reading problem: what must
someone infer, remember, or trace today? Identify the source-linked principle,
inspect its caveats, and show how the proposed call site reduces that burden.
Keep direct code when extraction adds navigation without removing knowledge.
A principle does not mandate a pattern. Do not impose Ruby patterns on React.

Scope
Review and complete one coordinated application refactor across backend,
frontend, jobs, API contracts, styles, configuration, seeds, fixtures, tests,
and ordinary project documentation. Change areas that need it; do not rewrite
sound code merely to touch every file. Work in coherent slices and finish
the migration. Do not stop after one controller or a written audit.

Backend
Use familiar Rails conventions and Active Record where appropriate.
Investigate custom Database.open/session plumbing; remove unnecessary parts
without losing connection, raw-SQL, locking, or transaction guarantees.
Keep business rules with obvious owners and input/output meanings apparent.
Avoid coordinators passed to children that delegate back to the coordinator.
Make transaction ownership and failure outcomes easy to see.

Frontend
Use the source-linked React and JavaScript guidance. Make draft, selection,
request-status, and server-record ownership clear. Keep server decisions
authoritative. Preserve resource identity through navigation, pending reads,
saves, and background refreshes. Keep recovery visible and retain drafts
appropriately. Use meaningful HTML, keyboard interaction, focus, labels,
and functional copy. Measure before adding caches or memoization.

Project requirements to preserve
- Two databases and the SELECT-only external PMS boundary.
- Synthetic examiner experience; no new login gates or typed confirmations.
- Accepted recipient, permission, reminder, retry, deduplication, timezone,
  reporting, source/cache, and concurrency behavior.
- Desktop 1366x768 and 1920x1080, zoom, keyboard, and reduced motion.
  Dedicated mobile/tablet work is excluded.
- Totals and displayed data traceable to records or explicit assumptions.
- No unrequested features, decorative marketing copy, framework migration,
  TypeScript conversion, or dependencies merely to satisfy a pattern.

Important failure contract
Check access before source-refresh side effects; validate mutable state at
the write boundary. A successful source refresh survives a later rejected
staff action. Returned conflicts can preserve reconciliation; raised errors
roll back the action transaction. Verify this contract before restructuring
and preserve it unless I explicitly change it.
The UI must distinguish rejected save, accepted save followed by failed
refresh, and uncertain outcome after a lost response. Canceling a request
does not undo a server write.

Execution
1. Verify checkout, remote/default branch, dirty files, and pre-existing
   local commits. Follow synchronization rules and preserve unrelated work.
   Do not publish unrelated local commits with this task.
2. Map the architecture; trace workspace entry, appointment browsing, staff
   follow-up, patient replies, reminders, and reporting end to end.
3. Present a concise design map and specific reading problems with source
   references. Then proceed without repeated routine approval. Ask only for
   genuine missing decisions or blockers.
4. Establish focused behavior checks before risky changes. Preserve useful
   tests and add coverage for demonstrated gaps.
5. Refactor in working slices; migrate callers and remove superseded code.
   Explain any compatibility adapter that must remain.
6. Run focused checks during work. Finish relevant complete backend/frontend
   suites, build, setup/seed checks, real API browser flows, both supported
   desktop sizes, and keyboard/failure/recovery checks.
7. Apply both source-linked review checklists and trace shared contracts.
   Findings need a concrete consequence; stylistic preference is not a defect.
   Report missing evidence instead of inventing scores or acceptance.
8. Follow task-owned commit/push rules. Report what was committed, published,
   or blocked without including unrelated work.

Complete the whole agreed refactor unless genuinely blocked. Earlier
assistant controller/service samples were untested proposals, not approved
or book-derived implementations to copy.

Handoff
Show representative before/after reading paths, state/rule owners,
transaction/recovery boundaries, retained decisions and reasons, exact
checks/results, limitations, and revision/publication status. Separate
source, syntax/build, stubbed tests, real integration, browser/assistive
checks, packaged artifacts, and Joshua's acceptance. Passing tests alone
does not prove readability.
```
