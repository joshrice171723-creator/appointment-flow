# Combined frontend and backend refactor prompt

Copy the following into a new session. This authorizes application refactoring in that session, not in the documentation session that created this file.

```text
Refactor the entire Appointment Flow application for human-readable code.
Project: C:\Users\joshr\appointment-flow

Read AGENTS.md, Ruby-and-Rails-Coding-Guide.md, and Frontend-Coding-Guide.md
completely before choosing the design. Read both rubrics:
- apex-human-code-quality-rubric-2026-11-06.md
- Frontend-Code-Quality-Rubric.md

The guides are the design authorities. The rubrics assess the resulting
code and evidence; do not optimize for a score or change these documents
to make your work pass. Frontend topic IDs are original guide topics,
not book chapters. Respect the documented source-access limitations.

I dislike the current code's readability and design. Read existing code
to understand behavior, constraints, callers, and dependencies. Do not
treat it as the preferred design exemplar. Earlier conversation examples
were untested proposals, not approved implementations to copy.

Goal
A Rails/React developer should understand a user action from screen and
state owner through request, server rule, writes, response, and visible
result. Make inputs, units, outputs, ownership, transactions, and failure
behavior obvious. Prefer familiar conventions and the smallest complete
design. Avoid new layers that merely move complexity elsewhere.

Scope
Complete one coordinated refactor across controllers, models, services,
queries, serializers, jobs, frontend screens/components/hooks, request
handling, CSS, configuration, seeds, fixtures, and tests where needed.
Review all areas; do not rewrite sound code just to make every file change.
All at once means finish the migration coherently in reviewable slices,
not one giant unverified rewrite. Do not stop after an audit or one controller.

Backend direction
- Use normal Rails connection management and Active Record where suitable.
- Investigate and remove unnecessary Database.open/custom-session plumbing.
- Preserve necessary SQL, advisory locks, transaction guarantees, and
  source-reader boundaries. Do not delete safeguards to shorten code.
- Give business rules obvious owners. Keep domain records meaningful.
- Extract a service only when it owns behavior or reduces reader effort.
- Make transaction ownership and durable failure effects visible.

Frontend direction
- Follow React conventions, not Ruby object patterns translated into JSX.
- Give draft, selection, request, and server state explicit owners.
- Derive display values; use effects for external synchronization with cleanup.
- Prevent obsolete reads or mutations from changing the wrong resource UI.
- Keep transport separate from navigation, draft reset, and recovery policy.
- Preserve drafts after rejection; distinguish rejected, accepted, and
  uncertain writes. Do not blindly retry consequential mutations.
- Preserve keyboard access, labels, focus, useful feedback, zoom, and
  reduced motion. Use native controls and coherent CSS layout.
- Keep server rules authoritative and displayed totals traceable to records.
- Measure before memoization, caches, concurrency, or dependency additions.

Preserve accepted scope
Keep the synthetic assessment experience and the two databases with a
SELECT-only external PMS boundary. Preserve recipient/permission decisions,
cadence, retries, duplicate protection, timezone meaning, reporting, and
concurrency guarantees. Do not add reviewer passwords or production gates.
Desktop targets are 1366x768 and 1920x1080; dedicated mobile/tablet layouts
are excluded. Use functional copy; no decorative marketing content.
Do not add features, migrate frameworks, adopt TypeScript/Next.js, or add
a state library merely because a book discusses them.

Important staff-action contract
Check access before triggering source-refresh side effects. Recheck
mutable business state at the write boundary. Preserve a successful source
import when a later action is rejected. Preserve the distinction between
returned conflicts that allow reconciliation to commit and raised errors
that roll back the action. The UI must reflect those actual outcomes.
Do not present a failed refresh after a successful save as a rolled-back save.

Execution
1. Verify checkout, remote/default branch, local commits, and dirty files.
   Follow AGENTS.md synchronization rules while preserving unrelated work.
   Do not publish unrelated local commits. Use isolation when needed.
2. Map the app and trace workspace entry, appointment browsing, staff
   follow-up, patient reply, reminder execution, and reporting.
3. State a concise design map, concrete comprehension problems, guide
   sections, and compatibility constraints. Proceed without waiting for
   routine approval; ask only for genuinely missing decisions/blockers.
4. Establish focused regression checks before changing risky boundaries.
   Preserve meaningful existing concurrency, retry, and integration tests.
5. Implement coherent slices, migrate every affected caller, and remove
   superseded paths. Temporary migration adapters must be removed before
   completion unless a concrete compatibility need is explained.
6. Run focused checks during work. For this cross-cutting refactor, finish
   the relevant full backend/frontend suites, frontend build, setup/seed
   checks, real API browser flows, and supported desktop/keyboard checks.
   Include stale-response races, rejected saves, draft retention, uncertain
   writes, and accepted-save/failed-refresh behavior where applicable.
7. Review frontend with its guide/rubric and backend with its guide/rubric.
   Use focused review by default. If publishing numerical scores, complete
   each rubric's mandatory evidence first. Never invent missing scores,
   average away a failure, or alter scope to chase points.
8. Follow repository commit/push instructions for task-owned work only.
   Preserve unrelated changes and report any publication limit precisely.

Finish the whole agreed refactor unless a genuine blocker requires input.
Resolve failures automatically where possible, then rerun relevant checks.
Do not claim human acceptance from tests or another agent's assessment.

Final handoff
- Major comprehension problems removed, with representative before/after
  traces across frontend and backend.
- New state/rule owners and transaction/failure boundaries.
- Decisions retained, reasons, and any necessary compatibility exceptions.
- Exact checks, revision, results, and important unverified paths.
- Separate source, build, stubbed tests, real integration, browser,
  accessibility, packaged artifact, and human acceptance evidence.
- Commit/publication status and how to run and review the application.
```
