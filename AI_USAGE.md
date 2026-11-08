# AI usage

This record was compiled from the project history with AI assistance.

## Tools used and their roles

| Tool | Role |
| --- | --- |
| Codex | Interpreting the brief, exploring approaches, writing Rails/React code and synthetic data, refactoring, tests, debugging, and drafting technical documentation. |
| Codex subagents | Separate frontend, backend, readability, and review tasks during earlier passes. These were AI agents, not other developers. |
| Muse | An additional AI review of the packaged work. Josh brought its findings back to Codex and asked it to check the audit against the code. |
| Gemini | Additional AI assistance during development. |
| PowerShell, PostgreSQL, Docker, and Playwright/Chrome | Running setup, builds, database checks, backend tests, scale measurements, and browser checks. These are verification tools, not independent AI reviewers. |

Josh supplied the product direction, questioned the assumptions, inspected screens and code, and asked for changes. The implementation was written for this exercise with synthetic data; it was not copied from a current or former employer. Josh used several agents to obtain additional feedback.

## How Josh used AI during development

1. **Meta-prompting / reverse prompting.** Josh asked AI to help construct better prompts for deep investigations, including edge cases he had not considered, questions he did not know to ask, and assumptions worth challenging.
2. **Requirements audits.** Josh asked AI to compare the implementation and submission documents against the assessment and flag missing requirements or contradictions.
3. **Adversarial review.** Josh explicitly asked AI to challenge his choices and look for ways the system could fail, rather than assume the current design was correct or simply approve it.
4. **Multi-agent review.** Josh used other agents to double-check implementations, proposed fixes, and earlier findings. Josh also asked one agent to verify another agent's criticism against the code.
5. **Iterative refinement.** Josh repeated the build, review, correct, and verify cycle, including removing work that did not justify its complexity.
6. **Rubric-guided evaluation.** Josh used the [human code-quality rubric](apex-human-code-quality-rubric-2026-11-06.md) to set a written standard for readability, maintainability, correctness, and proportion. Josh challenged high grades when the evidence did not support them.
7. **Edge-case analysis.** Josh asked AI to investigate ambiguous replies, shared numbers, missing records, guardians, permissions, time zones, and other situations that could break the expected workflow.
8. **Regression testing.** Josh used AI to help turn demonstrated defects into tests and check that corrections did not break existing behavior.
9. **Performance benchmarking.** Josh used AI to help run and interpret scale checks, measure processing times, and verify that repeated reminder runs did not send duplicates.
10. **Consistency reviews.** Josh asked AI to find disagreements between the code, screens, documentation, fixtures, tests, and observed behavior.
11. **Decision challenges and research.** Josh used AI to question technical choices and investigate whether the reasoning behind them held up, including vendor eligibility and the source-system boundary.
12. **Evidence-based verification.** Josh asked for code references, reproducible examples, and executed checks to support findings. An AI score or several agents agreeing was feedback, not proof.
13. **Human-directed oversight.** Josh set the product direction, questioned assumptions, reviewed results, and corrected or rejected suggestions.
14. **Interview preparation.** Josh used AI to identify decisions and code paths he needed to explain, defend, and be able to change.
15. **Implementation assistance.** Alongside these review techniques, Josh used AI to help write and revise code, tests, synthetic data, and technical documentation. AI helped implement the project as well as review it.

## Where Josh overrode or corrected the AI

These examples include mistakes in AI output and ideas Josh explored before deciding to cut them. Josh kept the reasons for changing direction because they show how Josh evaluated the work, including approaches that are no longer in the app.

### Scope and the examiner's experience

1. **The demo clock.** Josh questioned why the examiner needed to understand a second clock when real sync timestamps were displayed beside simulated dates. Initially Josh asked for advancing the day to update fake PMS outcomes, then rejected the whole time-travel feature as unnecessary complexity. Setup now generates dates relative to the current time, and runtime uses real time. The old clock controls and outcome simulator are no longer relevant to the final workflow; frozen time remains useful in tests.

2. **Growing the clinic hierarchy.** Josh originally explored organizations, clinics, locations, partner leadership, and feature pilots to see the possibilities. Josh later decided the extra hierarchy weakened alignment with the supplied schema and asked to remove the location table and related behavior. This was a deliberate scope reduction, not an AI-only invention. The final app uses clinics directly.

3. **Putting the full workload in the demo.** Josh rejected making the examiner navigate 60 clinics merely to demonstrate scale. Josh chose two clinics for interactive review and a separate performance test using the stated workload. The large fixture remains relevant to measurement, but not to normal dropdowns or the walkthrough.

4. **An extra Reviewer persona.** Josh questioned why a fourth identity had been added when the assignment named three audiences. Josh requested three distinct entrances for Patient, Front desk, and Leadership, and removed patient-simulator links from staff screens. The simulator is intentionally separate so reviewers can experience the patient side without confusing it with a staff action.

5. **Extra dashboards and controls.** Josh removed communication-cost reporting, feature-pilot/settings controls, the general Demo Tools section, and time-spent entry. Some supported earlier explorations, but did not earn their place in this small confirmation tool. Cost remains a vendor-selection consideration; an expense-reporting feature does not.

6. **Passwords and typed Reset confirmation.** After an audit recommendation, Codex added a reset token, credential checks, and session hashing. Josh rejected the examiner friction: this is a disposable assessment with synthetic data. Josh also rejected typing RESET. Reset is direct; ordinary request protection and the source database permission boundary remain. The removed gate is evidence of evaluating an audit suggestion against the actual assignment rather than accepting it automatically.

7. **Promotional copy and unnecessary mobile work.** Josh rejected hero copy, slogans, and product pitches inside a working tool. Josh also stopped AI from treating mobile support as unfinished work. The accepted target is standard desktop monitors with functional labels, useful tooltips, and keyboard access.

### Respecting the supplied source and real data problems

8. **Building more of the PMS than requested.** Josh repeatedly challenged booking, rescheduling screens, and suggestions of a PMS editing website. Developers control the synthetic seed; Appointment Flow only reads the source. Josh first asked for two apps and an API to make that boundary obvious. The later audit simplified that demonstration to one Rails app reading two databases with a SELECT-only source role. The boundary remains; the extra service is no longer needed.

9. **An extra attendance/outcomes model.** Codex argued that showing leadership results required another table and introduced arrival times and synthetic outcome overlays. Josh returned to the supplied statuses, chose broken = rescheduled and unscheduled = canceled as demo assumptions, and removed the extra tables. On-time reporting and runtime-invented outcomes became irrelevant because the source does not supply arrival timestamps. Those status meanings remain assumptions to confirm, and the resulting completion measure cannot establish exact no-show reduction.

10. **Uniform phone numbers and unsafe cleanup.** Josh noticed that the seed did not exercise the brief's free-text phone field. Josh requested punctuation variants, country prefixes, missing data, and junk, plus malformed email cases. Josh rejected wording suggesting the app could force PMS staff to enter clean data. The system must preserve the source, normalize recognizable formatting, reject unsafe destinations, and use another permitted channel when available.

11. **Hiding the original invalid number.** Josh objected to seeing only "No valid phone number" when the PMS contained a value. The staff view now shows the original entry and separately indicates whether it can be used for SMS. Rejecting it for automatic delivery should not erase information staff need to inspect.

12. **Contacting a child or overlooking the guarantor.** Josh explicitly required following the minor's guarantor link and using the adult's contact information even if the child had their own number. The implementation also checks adult authorization and channel permissions. If the birthdate is missing, the system cannot determine whether the patient is a child or an adult, so automatic outreach is blocked and the front desk gets a task to fix the birthdate instead.

13. **A patient link revealing details.** Josh challenged the early name-bearing appointment page and the complexity of a confirmation portal. Josh requested simple SMS and email simulations with free-text input. Names, procedures, and confirmation links were removed from the reminder content; clinic/date/time remain. This was a privacy-risk and scope correction, not an independently established legal finding about HIPAA.

14. **Unrealistic or hard-to-follow fixtures.** Josh rejected mixed real-looking and demo names, large generated patient numbers embedded in names, and alphabetical sorting that put 130 after 13. Josh chose the same Demo Patient name for all patients, actual database IDs to distinguish them, and numeric selection order. Josh also limited patient reuse while preserving multiple visits in one week.

15. **Empty histories behind impressive totals.** Josh noticed very few resolved cases and missing conversations despite leadership showing many replies or confirmations. Josh asked for historical messages, reviewed declines, unclear responses, and resolved follow-ups supporting the demonstration, including roughly 10% historical negative replies in Austin's messaging cohort. Phoenix stays comparison-only. A direct YES does not require a resolved staff ticket; a staff-handled concern should have a traceable outcome.

### Outreach and the work staff actually need to do

16. **Checking everything every 30 seconds.** Josh challenged repeated full pulls and the idea that front-desk staff might need to run a rescan manually. Josh asked how new appointments would enter the sending backlog. The app now refreshes automatically every five minutes and runs a daily clinic send batch at 10 AM with catch-up before 6 PM. Appointments and send history provide the backlog. The earlier estimate equating daily appointment volume with snapshot size was also corrected; those are different quantities.

17. **Defending the first reminder cadence.** Josh explored Friday bulk outreach and grouped weekly visits, briefly considered a rolling window, then asked for an audit that treated none of those decisions as automatically correct. The accepted policy became day-7 SMS, unanswered day-6 email, unanswered day-3 request, and day-1 reminder/request. Earlier weekly grouping is no longer the current behavior and must not imply that one ambiguous YES confirms several appointments.

18. **Removing the final reminder to save money.** Josh explicitly wanted a day-before courtesy reminder even when the patient had confirmed early. Josh distinguished that message from another confirmation request and gave recent emergency bookings as a reason to avoid unnecessary repetition. Codex initially placed email on the wrong day and included a reply request in the confirmed courtesy template; Josh corrected both. The final schedule balances message cost with usable reminders rather than minimizing sends alone.

19. **Treating every YES-containing message as confirmation.** Josh wanted simple affirmative variants recognized, but "yes but call me," NO, and unclear wording routed to staff. Josh also required the tester to type arbitrary text rather than use only fixed buttons. Later matching checks addressed shared numbers and multiple appointments so the selected simulator screen could not stand in for a real, unambiguous reply match.

20. **Mixing a decline, cancellation, and no-show.** Josh questioned a row showing Replied NO beside a no-show outcome and explained the expected staff follow-up. The correction separates what the patient said from what staff/PMS recorded. NO needs review; it does not itself modify the booking or establish whether the patient attended. The later status assumptions also limit which attendance claims the report can make.

21. **Past appointments remaining in the active queue.** Josh pointed out that calling about an already completed or missed appointment does not help fill that upcoming chair. Josh explicitly excluded post-visit recovery even though a larger patient-flow product could support it. Past or otherwise finished work leaves the active queue, while its history and any unrelated upcoming appointment work remain.

22. **Unclear reasons for Needs attention.** An earlier discussion excluded no-contact cases; Josh later explicitly requested visible blocked-contact work alongside appointment follow-up. Josh required distinct pills for a reply needing review, no response within 48 hours, and reminders blocked by missing/unsafe data. Josh's latest refinement adds reason filters and a dynamic "appointment in X hrs" label, with nearest unanswered appointments first. The label changes; the 48-hour entry rule does not.

23. **Duplicate forms and irrelevant ownership labels.** Josh challenged separate contact-attempt and outcome forms that repeated the same selector and notes. They became one form where an attempt keeps work open and a final outcome closes the relevant issue. Josh also rejected "Unassigned" on resolved cards: historical work should identify the resolver and outcome, including automatic closure, rather than reuse an active-ownership label.

24. **Arbitrary deadlines and fragmented activity.** Josh asked what a due timestamp meant when passing it did not change anything and it appeared unrelated to the appointment. The UI now emphasizes the appointment time and reason for action; internal timestamps can still order work. Josh also combined Message receipts with the activity log and requested a date-driven appointment view, replies, separate PMS outcomes, and the provider name staff need on a call.

### Judging and directing the AI's work

25. **The Rails migration losing the original experience.** Josh chose Rails and React because he knows that stack, then called out the loss of the earlier Flask board, visual status distinctions, detail layout, and leadership comparison. Josh's reference was the earlier product experience, not just a checklist against the brief. Codex restored those concepts; changing frameworks was not a reason to lower usability.

26. **Calling code readable because it used Rails patterns.** Josh repeatedly found dense SQL after asking for understandable Active Record, then challenged hundreds of added lines with no cleanup. Josh broadened the request from one pasted query to the entire frontend and backend. That rewrite still failed Josh's standard: services, models, serializers, and small files had not made the execution path clear. Later work removed internal flattened hashes, circular coordinator delegation, duplicate paths, and vague names. Remaining SQL is deliberately at database-specific boundaries. The standard is whether a human can trace and change the behavior.

27. **Accepting another agent's audit unquestioningly.** Josh sent packages to Muse, then asked Codex to audit Muse's findings against the actual code. Muse retracted the batch-marker failure claim after the transaction boundary was established. Proposed timestamp/truncation protections did not already exist, and a 45-day import window was unsafe with missing-row retirement. Other findings, including read-only GET screens, outage behavior, language handling, and readability, drove changes. An external AI review was another source to examine, not an authority to follow blindly.

28. **Missing the duplicated send window repeatedly.** Muse caught one path using 9 AM while another used 10 AM after earlier reviews said the work was ready. Josh explicitly authorized one 10 AM–6 PM constant, a drift regression, named policy/lock constants, and clearer names. This correction matters because the AI's earlier confidence did not establish rule consistency.

29. **Stale and dead code surviving cleanup.** Josh requested a dedicated audit and then removal of the confirmed leftovers. Codex deleted an unused pending-change method, an unused event scope, and unused CSS, and reused the shared setup lock. A completed refactor must remove superseded code and stale instructions, not just add the new path.

## Other issues found through review and checks

The later audit found that imported calendar changes could still be shown with an older visit's confirmation before reconciliation, that valid BIGINT clinic IDs could fail in a lock call, and that a later decline could remain in the Confirmed filter. Codex added regressions and corrected those paths. These were defects found after earlier passing checks, not new product features Josh wanted to add.

Other checks caught stale success feedback after switching patients, a delayed reply response affecting the wrong selected conversation, malformed snapshot handling, backup-email timing, and a fresh-install test trying to reset a source database before it existed. The fixes kept display wording separate from reason codes and resolver attribution, preserved cached data after failed imports, and made the test setup handle a genuinely empty installation.

The new work-type/countdown browser test initially left an automatic refresh request in flight during teardown. Codex fixed the test cleanup and reran it. This was a test-lifecycle issue, not evidence that the patient inbox had stopped working.

## Research used during the discussions

Josh asked AI to help investigate reminder timing, vendor costs and agreements, and human code quality. The research informed questions and tradeoffs rather than supplying a universal dental cadence or an official hiring score. Provider eligibility and terms still need checking before production.

- [Reminder timing study](https://www.ajmc.com/view/optimizing-number-and-timing-of-appointment-reminders-a-randomized-trial)
- [HHS appointment-reminder guidance](https://www.hhs.gov/hipaa/for-professionals/faq/are-appointment-reminders-allowed-under-hipaa-without-authorization/index.html)
- [Twilio eligible services](https://www.twilio.com/content/dam/twilio-com/global/en/other/hipaa/pdf/HIPAA-Eligible-Services.pdf) and [account requirements](https://www.twilio.com/docs/iam/twilio-editions/hippa)
- [AWS eligible services](https://aws.amazon.com/compliance/hipaa-eligible-services-reference/)
- [SendGrid policy](https://www.twilio.com/docs/sendgrid/ui/account-and-settings/hipaa-compliant)

Josh asked for a human readability rubric informed by engineering guidance, then used its criteria to direct reviews and corrections. The [rubric](apex-human-code-quality-rubric-2026-11-06.md) is included with the submission. It evaluates reader effort, ownership of business rules, traceability, and ease of change.

## Final readability review and corrections

- AI consolidated the case and calendar reply presentation, replaced implicit staff-action hashes with explicit inputs, and made critical reply tests state their own contact and appointment relationships.
- AI made the importer own its transaction and added failure locations to runner logs without including exception messages that could contain patient text.
- Josh clarified that the demo should grant messaging permission until revoked. Imports now create missing grants in the app database without restoring revoked channels or clearing STOP records. Guardian authorization remains a separate check.
- Josh required another adversarial review, executed checks, and a comparison of the extracted final package with the verified files.

## What the checks establish

Josh asked for backend tests, browser checks at both supported desktop sizes, scale measurements in disposable databases, and verification of extracted review packages. A passing checkout and a tested ZIP are different evidence; a code change after packaging requires a new package check.

Passing tests do not establish production readiness or a real reduction in no-shows. The benchmark uses fake delivery, source imports still read full tables, and reporting grows with retained history. Real provider delivery needs durable reconciliation because an external send cannot roll back with the application database.

## Closing

DECISIONS.md is my own words. I am responsible for being able to explain, defend, and change the implementation.
