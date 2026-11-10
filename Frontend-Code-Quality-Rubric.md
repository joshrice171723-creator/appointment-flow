# Frontend code quality rubric

Revision 1 · 2026-11-10. Companion to [Writing React frontends for humans](Frontend-Coding-Guide.md#start).

This assesses readable, correct, proportionate React/JavaScript/CSS code and observable interaction. Weights are project-specific judgments, not a validated scientific scale or an employer grading scheme. An AI may conduct the assessment; it must never claim Joshua or another human accepted the code without evidence.

## Standard

A React engineer should be able to follow a user action to its state owner, request boundary, server rule, and visible result. A user should be able to complete that action with clear feedback and keyboard access. Smaller files, more hooks, fewer lines, attractive screenshots, and passing tests do not independently establish this standard.

Use the guide while designing. Use this rubric to assess the result. Read current source and executed evidence, not previous agent scores. Preserve the accepted brief and desktop-only scope. Never change rubric weights or acceptance rules during an assessment to improve its outcome.

## Which review applies?

- **Focused change:** use the unscored review below and relevant categories. No overall application verdict.
- **Whole frontend or requested numerical score:** complete the formal exercises, sampling, category evidence, and gates before calculating a total.
- **Whole app:** also apply the [existing backend/application rubric](apex-human-code-quality-rubric-2026-11-06.md). Report separate results and shared boundary evidence. Do not combine scores into an average or infer that one side's passing tests establish the other's correctness.
- **Documentation-only task:** check content, links, scope, examples, and source attribution. Do not run an unrelated app suite or invent runtime results.

## Focused review

1. Record exact revision plus any dirty diff, intended behavior, and relevant guide topic IDs.
2. Trace one entry point through props/state, event, request, response, and visible result. Include the Rails endpoint when a contract is affected.
3. Name the original comprehension problem and how the change removes it. Inspect actual call sites.
4. Verify the affected success and relevant empty, invalid, failed, stale, repeated, or navigated-away case. Not every patch needs every case.
5. Inspect changed copy, keyboard behavior, and layout where applicable.
6. Record each criterion as Meets, Revise, Unverified, or Not applicable. Give file:line evidence, consequence, and smallest useful correction.

Distinguish defects, supported risks, preferences, and unchecked paths. Do not invent a defect because a different architecture is possible. Report separate evidence for source, syntax/build, tests with stubs, real API integration, browser interaction, assistive technology, and human acceptance.

## Formal rating anchors

| Rating | Meaning |
| --- | --- |
| 0 | Demonstrated serious failure or inability to establish the contract. |
| 1 | Behavior requires substantial reconstruction or fails significant scenarios. |
| 2 | Works in common cases but ownership, contracts, or interaction remain materially unclear or fragile. |
| 3 | Clear and supported on examined paths; remaining friction does not hide behavior. |
| 4 | Clear at call sites and across the workflow, with strong boundary evidence and proportionate implementation. |
| U | Required evidence missing. No points invented and no total published. |

Rate a category by its weakest consequential sampled path, not an average of polished and broken screens. Explain why a defect is consequential. A whole-frontend category is not Not applicable merely because it was skipped.

## Eight categories

| Category | Weight | Evidence and guide topics | What earns 4 / holds it at 2 or below |
| --- | ---: | --- | --- |
| 1. Local readability and contracts | 15 | Props, handlers, hooks, helpers; R02, R09, J01–J05 | **4:** names and inputs reveal meaning, units, missing values, and outputs. **≤2:** generic flags, opaque positional arguments, or undocumented shape changes require tracing producers. |
| 2. State ownership and transitions | 20 | Draft, selection, server records, initial load and refresh; R03–R08, P05, P07 | **4:** one obvious owner per state, derived values remain derived, invalid transitions are controlled. **≤2:** duplicate state, contradictory flags, stale resource display, or effects synchronize internal copies. |
| 3. End-to-end rule and API traceability | 15 | Route → action → transport → Rails → response; J06–J10, P02–P03 | **4:** server authority and client responsibilities are visible; permissions and totals have traceable origins. **≤2:** client guesses durable state, serializers hide permission decisions, or generic request helpers conceal navigation and policy. |
| 4. Failure, race, and mutation correctness | 15 | Delayed reads, rejection, uncertain save, retry, navigation; R07, P04–P06, P10 | **4:** stale results cannot replace current state; drafts and pending writes recover deliberately. **≤2:** lost-response retries duplicate writes, save failure clears drafts, polling suppresses valid save feedback, or UI claims unaccepted success. |
| 5. Accessible interaction and useful copy | 15 | Forms, keyboard, focus, semantics, feedback; A01–A10 | **4:** primary flows work with keyboard, labels and state are inspectable, copy matches outcomes. **≤2:** clickable non-controls, lost focus, inaccessible required actions, misleading errors, or essential state conveyed only by color. |
| 6. CSS and supported display behavior | 5 | Dense and failure states at both sizes, zoom, motion; L01–L10 | **4:** layouts remain usable with long content and zoom; spacing/overflow ownership is clear. **≤2:** brittle positioning, hidden controls, global overflow masking, or unverified supported-size behavior. |
| 7. Tests and evidence quality | 10 | Readable fixtures, failure assertions, real boundary checks; P09–P10, A10 | **4:** tests explain the regression, force races deterministically, and separate stubbed from real behavior. **≤2:** arbitrary sleeps, screenshots-only claims, implementation-coupled assertions, or no real mutation evidence. |
| 8. Proportion, conventions, and performance | 5 | Actual callers, dependencies, bundle/runtime comparison; R10, P01, P08 | **4:** abstractions remove knowledge, conventions are familiar, performance claims are measured. **≤2:** forwarding layers, speculative stores/dependencies, excessive memoization, or arbitrary size limits drive design. |

Weights sum to 100. Points = weight × rating ÷ 4; sum first and round once.

## Mandatory exercises before a total

**E1 — Source and ownership trace.** Before tracing, predict owners of draft state, API transport, case authorization, durable confirmation, and visible notice. Trace one staff action and one patient reply. Record expected/actual owners, source locations, all writes, and surprises. Include screen navigation, not only isolated functions. Prior familiarity is allowed; verify against current source.

**E2 — Request and state failures.** Execute normal load, empty result, rejected save, retained draft, and stale read after a resource change. Force response order; do not rely on sleep. Exercise save accepted then refresh failed. For uncertain mutation/retry claims, use a real backend integration test or existing verified boundary test. A stub demonstrates UI handling only. Record which records actually persist.

**E3 — Interaction and display.** Exercise the primary staff and patient paths using keyboard navigation, inspect names/labels and feedback, check focus after cancellation/success, inspect both desktop sizes, browser zoom at 200%, and reduced motion. Include long data and errors. Automated accessibility checks are useful if available but not required new dependencies. Report actual assistive-technology checks separately; a screen-reader pass is never inferred. Formal category 5 may be assessed on these specified checks with screen-reader limitations explicitly stated.

**E4 — Bounded change exercise.** Select one existing presentation-only change, such as renaming an outcome label, and one existing state-handling change, such as preserving a note after rejection. Predict necessary files first. In an authorized implementation use the actual diff and focused checks; in a read-only audit use an isolated disposable worktree or request execution authorization if needed. Do not edit the user's working app merely to obtain a score. Record actual vs predicted files and whether unrelated layers had to change. If the exercise cannot run, mark relevant categories U and publish findings without a total.

**E5 — Build and boundary verification.** Run the existing frontend build and relevant Playwright suite. Confirm direct routes, reload, and real API behavior for a successful staff action and patient reply. Run backend checks relevant to altered contracts and a full relevant suite for an application-wide refactor. Record command, exit status, revision, fixtures, stubs, and environment blockers. A packaged artifact is a separate evidence surface if one was requested.

All five exercises are required for a formal total. E4 is work evidence, not permission to expand scope. No numeric score is needed for ordinary work.

## Sampling and calibration

Include the largest non-generated frontend implementation file, the shared hook/helper with the most distinct callers, and the highest-consequence mutation flow. Size selects samples; it is not itself a defect. Inspect one loading-only/read-only path as well as mutations, and a dense table as well as a simple form. List the actual sample set before scoring.

**Owner test:** Can the reviewer name who changes a draft and who authorizes the server write? A direct jump to a meaningful collaborator is normal. Reconstructing hidden side effects across a shared hook and screen is material friction.

**Contract test:** Can the caller distinguish loading, empty, failure, stale data, and accepted mutation? Documented small response objects are legitimate. Do not demand a new class or TypeScript migration for every shape.

**Recovery test:** Can the reviewer predict what happens after navigation during a request or failure after commit? An error banner alone does not prove the correct draft or record remains.

**Extraction test:** Name the decision or dependency callers can now forget. More files and less JSX are not automatically improvements. Preserve independent policies even if two screens look similar.

**Evidence test:** Does the check establish the claim? A mocked 200 cannot establish server persistence. A source trace can establish ownership but not visual usability. A build establishes neither.

## Gates, pass rule, and cap

- Critical demonstrated failures block approval: wrong-record/cross-clinic display or write, duplicate consequential action, lost draft on ordinary rejection, false durable-success feedback, inaccessible primary action, broken direct navigation/setup, or exposure of data outside the accepted boundary. Suspected issues are Unverified until supported.
- No total while any category is U or mandatory exercise is missing. Do not replace missing evidence with estimated scores.
- Passing requires at least 85/100, every category at least 3, and no unresolved critical failure. Otherwise the result is **Needs revision**, not a conditional pass.
- If critical state/rule ownership cannot be established or E4 requires unrelated-layer edits, cap the total at 84 even if the weighted calculation is higher. Record the specific source evidence.
- A frontend pass cannot compensate for a backend failure. Report shared-contract failures on both sides as one shared defect, without inventing an aggregate score.
- No deductions for deliberately excluded mobile/tablet layouts, production sign-in, deployment, or vendor accounts. No new features or abstractions solely to increase a score.

## Review record

```text
Revision/artifact and dirty diff:
Rubric revision and mode (focused/formal):
Scope, exclusions, sampled paths:
Relevant guide topic IDs:
Expected vs actual state/rule owners:
Findings: file:line / evidence / consequence / smallest correction:
Evidence: source / build / stubbed tests / real API / browser / assistive technology:
E1–E5 results and blockers:
Category ratings with evidence (formal only):
Weighted total (only when eligible):
Critical gates and cap:
Verdict and limitations:
Three useful improvements, or fewer if fewer are warranted:
Human acceptance: observed or not requested/not observed:
```

## Cross-stack use

Use [the combined prompt](Full-App-Refactor-Prompt.md) for a coordinated refactor. The Ruby guide governs Ruby/Rails idioms; this guide governs React/JavaScript/CSS/interaction. Shared readability principles apply across both. For a disagreement, prefer accepted behavior, current installed framework semantics, explicit boundaries, and the smallest complete design. Explain a real tradeoff instead of mechanically applying a book pattern.
