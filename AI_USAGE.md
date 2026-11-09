# AI usage

This record was compiled from the project history with AI assistance.

## Tools used and their roles

| Tool | Role |
| --- | --- |
| Codex | Interpreting the brief, exploring approaches, writing Rails/React code and synthetic data, refactoring, tests, debugging, and drafting technical documentation. |
| Codex subagents | Separate frontend, backend, readability, and review tasks during earlier passes. These were AI agents, not other developers. |
| Muse | An additional AI review of the packaged work. Codex was asked to check the findings against the code. |
| Gemini | Additional AI assistance during development. |
| RubyMine | Opening the active checkout, reading and navigating Rails code and routes, and viewing app output in the Run console while comparing behavior in Chrome. |
| PowerShell, PostgreSQL, Docker, and Playwright/Chrome | Running setup, builds, database checks, backend tests, scale measurements, and browser checks. These are verification tools, not independent AI reviewers. |

Josh set the product and engineering direction, reviewed the app and its code, and evaluated proposed changes against the assessment. The implementation was written for this exercise with synthetic data; it was not copied from a current or former employer. Several AI agents provided additional feedback.

## Why RubyMine became part of the workflow

RubyMine and Chrome were used to verify the active checkout directly. RubyMine brought the project files, controller navigation, Git changes, run configuration, and Rails request output into one development environment. Tracing a browser request through its route, controller action, and server output made it possible to compare what the code did with what the app showed.

Reading the code in RubyMine exposed concerns that the AI's earlier reviews had not resolved: the responsibilities combined in DeskController, the behavior hidden behind a custom transaction helper, and the difficulty scanning the routes file. That direct inspection helped guide the next changes. RubyMine provided a way to inspect the code; readability still required human judgment.

## Reusing the rubric

The human code-quality rubric is intended for future projects as well as this take-home. The rubric now treats clear controller responsibilities and easy-to-find routes as part of the standard for readable code. The reusable standard is whether a human engineer can find entry points, understand responsibilities, and trace and change behavior. Project-specific examples and exclusions should be adapted before reviewing another project; the rubric's evidence requirements still apply.

## How Josh used AI during development

1. **Meta-prompting / reverse prompting.** AI helped draft prompts that probe edge cases, untested assumptions, and gaps in the design.
2. **Requirements audits.** AI compared the implementation and submission documents with the assessment to flag missing requirements or contradictions.
3. **Adversarial review.** Review prompts asked AI to challenge design choices and identify ways the system could fail.
4. **Multi-agent review.** Separate agents checked implementations and proposed fixes. One agent also verified another agent's criticism against the code.
5. **Iterative refinement.** Repeated rounds of building, reviewing, correcting, and verifying removed work that did not justify its complexity.
6. **Rubric-guided evaluation.** The [human code-quality rubric](apex-human-code-quality-rubric-2026-11-06.md) set a written standard for readability, maintainability, correctness, and proportion. High grades were challenged when the evidence did not support them.
7. **Edge-case analysis.** AI investigated ambiguous replies, shared numbers, missing records, guardians, permissions, and time zones.
8. **Regression testing.** AI helped turn demonstrated defects into tests and check that fixes preserved existing behavior.
9. **Performance benchmarking.** AI helped run and interpret scale checks, measure processing times, and check for duplicate sends on repeated reminder runs.
10. **Consistency reviews.** AI looked for discrepancies across code, screens, documentation, fixtures, tests, and observed behavior.
11. **Decision challenges and research.** AI helped test the reasoning behind technical choices, including vendor eligibility and the source-system boundary.
12. **Evidence-based verification.** Findings needed code references, reproducible examples, and executed checks. Scores and agreement among agents served as feedback.
13. **Human-directed oversight.** Product direction and final decisions stayed with the developer, who reviewed results and corrected or rejected suggestions.
14. **Interview preparation.** AI helped identify the decisions and code paths to explain, defend, and be ready to change in the interview.
15. **Implementation assistance.** AI helped implement the project by writing and revising code, tests, synthetic data, and technical documentation.

## Product and engineering decisions

These examples show how the developer evaluated AI suggestions, tested assumptions, and decided what belonged in the final app.

### Scope and the examiner's experience

1. **The demo clock.** A second clock made the examiner reconcile real sync timestamps with simulated dates. Advancing the day to update fake PMS outcomes was explored, then dropped as unnecessary complexity. Setup now generates dates relative to the current time, and runtime uses real time. The old clock controls and outcome simulator are no longer relevant to the final workflow; frozen time remains useful in tests.

2. **Growing the clinic hierarchy.** Early designs explored organizations, clinics, locations, partner leadership, and feature pilots. The location table and related behavior were removed because the extra hierarchy weakened alignment with the supplied schema. This was a deliberate scope reduction, not an AI-only invention. The final app uses clinics directly.

3. **Putting the full workload in the demo.** The interactive demo uses two clinics so the examiner need not navigate 60 to see the workflow. A separate performance test uses the stated workload. The large fixture remains relevant to measurement, but not to normal dropdowns or the walkthrough.

4. **An extra Reviewer persona.** The assignment named three audiences. The demo keeps distinct entrances for Patient, Front desk, and Leadership and leaves patient-simulator links off staff screens. The simulator is intentionally separate so reviewers can experience the patient side without confusing it with a staff action.

5. **Extra dashboards and controls.** The demo dropped communication-cost reporting, feature-pilot/settings controls, the general Demo Tools section, and time-spent entry. Some supported earlier explorations, but did not earn their place in this small confirmation tool. Cost remains a vendor-selection consideration; an expense-reporting feature does not.

6. **Passwords and typed Reset confirmation.** After an audit recommendation, Codex added a reset token, credential checks, and session hashing. The reset gate and typed RESET were removed because they added friction to a disposable assessment with synthetic data. Reset is direct; ordinary request protection and the source database permission boundary remain. The removed gate is evidence of evaluating an audit suggestion against the actual assignment rather than accepting it automatically.

7. **Promotional copy and unnecessary mobile work.** Promotional copy was removed from the tool, and mobile support was taken out of the assessment scope. The accepted target is standard desktop monitors with functional labels, useful tooltips, and keyboard access.

### Respecting the supplied source and real data problems

8. **Building more of the PMS than requested.** Booking, rescheduling, and a PMS editing website exceeded the requested scope. Developers control the synthetic seed; Appointment Flow only reads the source. An early design used two apps and an API to make that boundary visible. The later audit simplified that demonstration to one Rails app reading two databases with a SELECT-only source role. The boundary remains; the extra service is no longer needed.

9. **An extra attendance/outcomes model.** Codex argued that showing leadership results required another table and introduced arrival times and synthetic outcome overlays. The final design removed the extra tables and used the supplied statuses, with broken = rescheduled and unscheduled = canceled as demo assumptions. On-time reporting and runtime-invented outcomes became irrelevant because the source does not supply arrival timestamps. Those status meanings remain assumptions to confirm, and the resulting completion measure cannot establish exact no-show reduction.

10. **Uniform phone numbers and unsafe cleanup.** The original seed missed the brief's free-text phone field. Fixtures added punctuation variants, country prefixes, missing data, junk, and malformed email addresses. The app cannot enforce how PMS staff enter data. The system must preserve the source, normalize recognizable formatting, reject unsafe destinations, and use another permitted channel when available.

11. **Hiding the original invalid number.** The staff view originally hid the PMS entry behind the message "No valid phone number." The staff view now shows the original entry and separately indicates whether it can be used for SMS. Rejecting it for automatic delivery should not erase information staff need to inspect.

12. **Contacting a child or overlooking the guarantor.** The workflow follows the minor's guarantor link and uses the adult's contact information even if the child has a number. The implementation also checks adult authorization and channel permissions. If the birthdate is missing, the system cannot determine whether the patient is a child or an adult, so automatic outreach is blocked and the front desk gets a task to fix the birthdate instead.

13. **A patient link revealing details.** Simple SMS and email simulations with free-text input replaced a confirmation portal that showed patient names. Names, procedures, and confirmation links were removed from the reminder content; clinic/date/time remain. This was a privacy-risk and scope correction, not an independently established legal finding about HIPAA.

14. **Unrealistic or hard-to-follow fixtures.** The fixtures use the same Demo Patient name for everyone, distinguish patients by database ID, and sort numerically. This replaced mixed real-looking and demo names, long generated names, and alphabetical ordering. Patient reuse is limited while still allowing multiple visits in one week.

15. **Empty histories behind impressive totals.** Leadership showed replies and confirmations with few resolved cases and gaps in conversation history. The demo added historical messages, reviewed declines, unclear responses, and resolved follow-ups, including roughly 10% historical negative replies in Austin's messaging cohort. Phoenix stays comparison-only. A direct YES does not require a resolved staff ticket; a staff-handled concern should have a traceable outcome.

### Outreach and the work staff actually need to do

16. **Checking everything every 30 seconds.** The review questioned frequent full pulls, manual rescans, and how new appointments would enter the sending backlog. The app now refreshes automatically every five minutes and runs a daily clinic send batch at 10 AM with catch-up before 6 PM. Appointments and send history provide the backlog. The earlier estimate equating daily appointment volume with snapshot size was also corrected; those are different quantities.

17. **Testing the first reminder cadence.** An audit challenged three early ideas: Friday bulk outreach, grouped weekly visits, and a rolling window. The accepted policy became day-7 SMS, unanswered day-6 email, unanswered day-3 request, and day-1 reminder/request. Earlier weekly grouping is no longer the current behavior and must not imply that one ambiguous YES confirms several appointments.

18. **Keeping the day-before courtesy reminder.** The day-before courtesy reminder stays useful even after early confirmation. It does not ask for another reply; recent emergency bookings helped illustrate why another request can be unnecessary. The review corrected two Codex mistakes: email on the wrong day and a reply request in the confirmed courtesy template. The final schedule balances message cost with usable reminders rather than minimizing sends alone.

19. **Treating every YES-containing message as confirmation.** Simple affirmative variants can confirm; "yes but call me," NO, and unclear wording go to staff. Free-text input lets the tester try responses beyond fixed buttons. Later matching checks addressed shared numbers and multiple appointments so the selected simulator screen could not stand in for a real, unambiguous reply match.

20. **Mixing a decline, cancellation, and no-show.** A row showing Replied NO beside a no-show outcome exposed the need to separate reply handling from attendance. The correction separates what the patient said from what staff/PMS recorded. NO needs review; it does not itself modify the booking or establish whether the patient attended. The later status assumptions also limit which attendance claims the report can make.

21. **Past appointments remaining in the active queue.** The active queue serves upcoming visits. Post-visit recovery was excluded because calling about an already completed or missed appointment cannot fill that time slot. Past or otherwise finished work leaves the active queue, while its history and any unrelated upcoming appointment work remain.

22. **Unclear reasons for Needs attention.** Blocked-contact work was initially excluded, then added alongside appointment follow-up. Distinct labels identify a reply needing review, no response within 48 hours, and reminders blocked by missing or unsafe data. The board also has reason filters and a dynamic "appointment in X hrs" label, with nearest unanswered appointments first. The label changes; the 48-hour entry rule does not.

23. **Duplicate forms and irrelevant ownership labels.** Separate contact-attempt and outcome forms repeated the same selector and notes. They became one form where an attempt keeps work open and a final outcome closes the relevant issue. Resolved cards identify the resolver and outcome, including automatic closure.

24. **Arbitrary deadlines and fragmented activity.** The old due timestamp appeared unrelated to the appointment, and passing it did not change the workflow. The UI now emphasizes the appointment time and reason for action; internal timestamps can still order work. Message receipts moved into the activity log. The date-driven appointment view shows replies, separate PMS outcomes, and the provider name staff need on a call.

### Judging and directing the AI's work

25. **The Rails migration losing the original experience.** The move to Rails and React was checked against the earlier Flask experience: the board, visual status distinctions, detail layout, and leadership comparison. Codex restored those concepts; changing frameworks was not a reason to lower usability.

26. **Making execution paths easier to follow.** The request for readable Active Record code exposed revisions that still used dense SQL or left old paths in place. The review expanded from one query to how the frontend and backend worked together. The review found that splitting code into services, models, and serializers had not made the request flow clear. Later work removed internal flattened hashes, circular coordinator delegation, duplicate paths, and vague names. Remaining SQL is deliberately at database-specific boundaries. The standard is whether a human can trace and change the behavior.

27. **Verifying another agent's audit against the code.** Muse reviewed the packages, and Codex was asked to check the findings against the code. Muse retracted the batch-marker failure claim after the transaction boundary was established. Proposed timestamp/truncation protections did not already exist, and a 45-day import window was unsafe with missing-row retirement. Other findings, including read-only GET screens, outage behavior, language handling, and readability, drove changes. An external AI review was another source to examine, not an authority to follow blindly.

28. **Keeping the send window consistent.** Muse caught one path using 9 AM while another used 10 AM after earlier reviews said the work was ready. The approved fix used one 10 AM–6 PM constant, a regression test for drift, named policy and lock constants, and clearer names. This correction matters because the AI's earlier confidence did not establish rule consistency.

29. **Stale and dead code surviving cleanup.** A dedicated audit identified leftovers for removal. Codex deleted an unused pending-change method, an unused event scope, and unused CSS, and reused the shared setup lock. A completed refactor must remove superseded code and stale instructions, not just add the new path.

30. **Separating controller responsibilities.** Reviewing the code in RubyMine exposed two problems: DeskController handled three workspaces, and a shared transaction helper obscured request flow. The resulting design gave each area a clear boundary. Codex split patient, leadership, workspace-selection, and demo actions into their own controllers, kept front-desk actions in DeskController, and centralized request transactions, CSRF protection, and error handling in ApplicationController. The review showed why passing tests and rubric scores alone could not settle whether the code was easy to follow.

31. **Making routes easier to find and review.** After the controller split, routes were still hard to find. Codex separated browser-page routes from API routes and grouped the API by workspace selection, front desk, patient inbox, leadership, and demo controls. The HTTP methods, paths, controller actions, and declaration order were checked against the previous file and preserved. The reusable rubric now checks whether an engineer can find entry points and see which controller owns them, without prescribing a fixed format or controller count.

32. **Moving database setup to a standard Rails workflow.** Reviewing installation and seeding exposed a maintenance risk: large SQL scripts handled schema setup, demo upgrades, and sample data without Rails migrations. Codex was directed to use versioned Rails migrations and Ruby seeds, retire the old upgrade paths, and regenerate disposable rows. The new setup preserves useful sample conversations and reporting examples, the supplied source table structure, and SELECT-only runtime access to the source database. This separated schema changes from demo data and addressed a gap earlier automated reviews had missed.

33. **Setting performance targets and leading the test audit.** The initial backend test phase took **13 minutes 44 seconds**. Josh set a one-minute target for the full command, including startup and database setup, and directed the audit to measure cumulative cost across the suite. The audit found that 52 test setups rebuilt the entire demo.

    - **Seeding and fixture setup.** Codex reduced seeding overhead and replaced repeated rebuilds with copies of a saved baseline. All 79 tests passed, but the full command still took **8 minutes 10 seconds**, well above the one-minute target.
    - **Test-by-test code review.** A test-by-test code review looked for avoidable work before timing results were available. It found repeated deletes and inserts across 16 tables, redundant cleanup, and seed tests that rebuilt the same data. Codex changed most tests to reuse one seeded state and roll back their changes, while keeping dedicated paths for real commits, concurrent workers, and full resets. All 82 tests passed in **1 minute 54 seconds** end to end.
    - **Test environment and startup.** The stretch goal was under 30 seconds. Codex disabled Rails code reloading during tests, reused identical responses, and simplified startup. The fastest complete run passed all 82 tests in **53.1 seconds**, an 89% reduction in elapsed time from the earlier **8 minutes 10 seconds**. A repeat of the standard command took **76.5 seconds**. Separate Ruby workers and a boot cache did not beat the best serial run and stayed out of the project. The best run met the one-minute target; the 30-second goal was not reached. The [performance audit](TEST_PERFORMANCE_AUDIT.md) records the timings and run conditions.

## Other issues found through review and checks

The later audit found that imported calendar changes could still be shown with an older visit's confirmation before reconciliation, that valid BIGINT clinic IDs could fail in a lock call, and that a later decline could remain in the Confirmed filter. Codex added regressions and corrected those paths. These defects surfaced after earlier passing checks.

Other checks caught stale success feedback after switching patients, a delayed reply response affecting the wrong selected conversation, malformed snapshot handling, backup-email timing, and a fresh-install test trying to reset a source database before it existed. The fixes kept display wording separate from reason codes and resolver attribution, preserved cached data after failed imports, and made the test setup handle a genuinely empty installation.

The new work-type/countdown browser test initially left an automatic refresh request in flight during teardown. Codex fixed the test cleanup and reran it. This was a test-lifecycle issue, not evidence that the patient inbox had stopped working.

## Research used during the discussions

AI assisted with research on reminder timing, vendor costs and agreements, and human code quality. The research informed questions and tradeoffs rather than supplying a universal dental cadence or an official hiring score. Provider eligibility and terms still need checking before production.

- [Reminder timing study](https://www.ajmc.com/view/optimizing-number-and-timing-of-appointment-reminders-a-randomized-trial)
- [HHS appointment-reminder guidance](https://www.hhs.gov/hipaa/for-professionals/faq/are-appointment-reminders-allowed-under-hipaa-without-authorization/index.html)
- [Twilio eligible services](https://www.twilio.com/content/dam/twilio-com/global/en/other/hipaa/pdf/HIPAA-Eligible-Services.pdf) and [account requirements](https://www.twilio.com/docs/iam/twilio-editions/hippa)
- [AWS eligible services](https://aws.amazon.com/compliance/hipaa-eligible-services-reference/)
- [SendGrid policy](https://www.twilio.com/docs/sendgrid/ui/account-and-settings/hipaa-compliant)

A human readability rubric informed by engineering guidance set the criteria for reviews and corrections. The [rubric](apex-human-code-quality-rubric-2026-11-06.md) is included with the submission. It evaluates reader effort, ownership of business rules, traceability, and ease of change.

## Final readability review and corrections

- AI consolidated the case and calendar reply presentation, replaced implicit staff-action hashes with explicit inputs, and made critical reply tests state their own contact and appointment relationships.
- AI made the importer own its transaction and added failure locations to runner logs without including exception messages that could contain patient text.
- The demo policy grants messaging permission until revoked. Imports now create missing grants in the app database without restoring revoked channels or clearing STOP records. Guardian authorization remains a separate check.
- The final verification required another adversarial review, executed checks, and a comparison of the extracted package with the verified files.

## What the checks establish

Verification covered backend tests, browser checks at both supported desktop sizes, scale measurements in disposable databases, and checks of extracted review packages. A passing checkout and a tested ZIP are different evidence; a code change after packaging requires a new package check.

Passing tests do not establish production readiness or a real reduction in no-shows. The benchmark uses fake delivery, source imports still read full tables, and reporting grows with retained history. Real provider delivery needs durable reconciliation because an external send cannot roll back with the application database.

## Closing

Josh wrote DECISIONS.md and is responsible for explaining, defending, and changing the implementation.
