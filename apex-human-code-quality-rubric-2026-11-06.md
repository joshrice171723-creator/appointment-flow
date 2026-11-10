# Human code quality rubric

Code-review criteria for human readability, maintainability, correctness, and proportion. An AI reviewer can assess and score these criteria using current source evidence and executed checks. Joshua does not need to read the code, participate in a review, or record review times to obtain a score. The standard is how clearly a human engineer could understand and change the code; an AI assessment does not claim a human review occurred.
Research-informed project rubric created November 6, 2026. The weights are project-specific, not a validated scientific scale or the employer's official grading criteria.

Revision 2 adds a focused review for individual changes and clarifies how reviewers assess rule ownership and failure behavior. Use the [Ruby and Rails coding guide](Ruby-and-Rails-Coding-Guide.md#start) while writing the change. Use this rubric to assess the resulting code and evidence.

## The standard

A Rails/React engineer should be able to explain a behavior, locate its rule owner, and make a small safe change using the code and ordinary documentation.

Passing tests, removing SQL, adding models/serializers, creating smaller files, and reducing line counts do not establish this standard. A functioning app can still fail a maintainability review.

## Focused review of a change

Use this unscored review for a patch or pull request. Use the formal scoring section for a whole-submission review or a requested score. Start with the requested behavior and its normal entry point. Read the diff with the connected callers and tests. For a substantial change, trace the code before relying on the author's explanation.

| Change | Review evidence |
| --- | --- |
| **Focused fix or feature** | Identify the changed result, the rule that produces it, and a nearby case the change preserves. Check whether the focused test would catch the specific regression. |
| **Refactor** | Trace the same case before and after. Identify a decision, dependency, or navigation burden the reader no longer has to reconstruct. Compare the real call sites and the results of the same behavior check. |
| **Permissions, writes, jobs, or external calls** | Trace the affected boundary. Verify the allowed and relevant denied, failed, or repeated case. For writes, identify what commits together, what persists on failure, and what can run twice. Use the [state-change card](Ruby-and-Rails-Coding-Guide.md#state-changes) to choose the relevant cases. |

Apply the relevant categories below. Use **Meets** when the evidence supports the criterion, **Revise** when a specific problem warrants a change, **Unverified** when applicable evidence is missing, and **Not applicable** when the criterion is outside the change. Report source observations and executed checks separately. A passing test supports the behavior it exercises. The source trace supports what a reader can follow.

For each finding, give the file and line, what the reader had to infer or what behavior fails, its consequence, and the smallest useful correction. Record critical failures and consequential verification gaps explicitly. Apply the [approval checks](#checks-that-a-total-cannot-replace) when they affect the change. A focused review has no numeric total or whole-submission verdict.

## Reuse on future projects

Joshua intends to reuse this rubric beyond Appointment Flow. The target remains code a human engineer can understand and safely change; AI can assess that target without requiring a human review session or review-time measurements.

Before reviewing a different project, record its language/framework, app areas, entry points, critical business rules, state-changing workflow, failure boundary, and explicit scope exclusions. Map the reminder, reply, guardian, and clinic examples below to equivalent behaviors in that project. Use a stack-appropriate engineer as the reader. Do not impose this take-home's healthcare schema, two-database design, desktop-only scope, or Rails controller layout on other projects. For a project without HTTP routes, inspect its equivalent entry points, such as commands, event handlers, or jobs.

Keep the eight categories, weights, rating anchors, and evidence/pass rules fixed during a review and any before/after comparison. Record the rubric revision and adapted exercises before scoring. A score applies to the examined revision and scope; prior projects' scores do not establish the new project's quality.

## Formal scoring

Rate each category 0–4. Points = weight × rating ÷ 4. Sum and round once to a whole number out of 100. The weights and bands below are project-specific review choices, not findings from the cited sources.

| Rating | Anchor |
| --- | --- |
| 0 | Demonstrated failure: the reviewer cannot establish the contract or safely reason about the behavior. |
| 1 | Understandable only after substantial reconstruction, repeated searches, or undocumented context. |
| 2 | Workable but uneven; important rules or dependencies still require detective work. |
| 3 | Clear on the examined paths, with small, recorded friction that does not hide important behavior. |
| 4 | Clear at the call site and across the workflow; the reviewer can accurately explain and change it using the code and ordinary docs. |
| U | Unexamined. No points invented and no overall score published while a category is U. |

Record the review method, revision, paths examined, and supporting file-level evidence. Distinguish source inspection from executed checks and change exercises. A source-only review can report provisional findings. Publish a total only after the mandatory exercises and all category evidence are complete.

**Mandatory evidence.** Exercises 1, 2, and 4 (see Review exercises) must be executed and recorded before any total is published. If any of them was not run, the categories it evidences (1–5 and 7, as applicable) are U and no total or pass/fail verdict is published. Exercise 1 is an AI source trace. Prior familiarity is allowed; support each rule-owner conclusion with current source evidence rather than memory. No elapsed review time or human review is required.

**Worst-path sampling.** In addition to the nominated paths, examine the largest non-generated implementation file in scope by line count and the implementation object with the most distinct callers. Record both source locations. Findings on these paths count toward categories 1–5 under the same criteria as findings on nominated paths.

Suggested interpretation: 95–100 unusually strong evidence; 85–94 solid but with specific remaining friction; 70–84 conditional — material rework required, not a pass; below 70 substantial comprehension or maintenance problems. These are descriptive project bands, not hiring predictions. A high total cannot override a critical correctness or safety defect. Keep the weights fixed throughout the review.

**Pass rule (non-compensatory).** A submission passes only when all of the following hold: (a) the weighted total is at least 85; (b) no category is rated below 3; (c) categories 1–3 are each rated at least 3; and (d) no category is U. A total of 70–84 is therefore never a pass, however it was reached. Strength in one category cannot buy back a 2 in another.

**Cap rule.** If the AI source trace cannot establish a critical rule's owner and side effects from current code and documentation, or if the bounded-change exercise (exercise 4) touches a layer unrelated to the rule it changes, the weighted total is capped at 84 regardless of category ratings. Record the triggering exercise, source locations, and unresolved ownership or unrelated-layer changes. Review speed is not a scoring criterion.

## The eight categories

The first five categories give 70 points to comprehension and maintainability. Tests and tooling cannot compensate for unreadable design.

| Category | Weight | Evidence to collect | What earns 4 / what holds it at 2 or below |
| --- | ---: | --- | --- |
| 1. Local readability | 20 | Read the reminder decision and one staff action using the code and ordinary documentation. Explain names, units, conditions, and return values. | **4:** intent and branch outcomes are apparent; keyword arguments clarify ambiguous inputs; formatting makes decisions visible. **≤2:** generic names such as `safe`, compressed assignments, positional boolean meanings, or long predicates require tracing producers. |
| 2. End-to-end traceability | 15 | Inspect route organization and follow one SMS reply from HTTP method and path through controller action, matching, changes, and staff-visible result. Distinguish browser pages from API endpoints. Mark every write and stop condition. | **4:** a coherent execution path; file changes correspond to meaningful boundaries. **≤2:** parent/child delegation loops, undocumented call order, or repeated navigation to understand one decision. Count navigation as a diagnostic, not an automatic penalty. |
| 3. Rule ownership and separation | 15 | Locate every condition selecting a minor's recipient and every condition closing a follow-up. Draw dependencies. Check that controller or handler responsibilities correspond to meaningful app areas and that shared request infrastructure does not obscure domain ownership. | **4:** each rule has an obvious owner; other layers use its result. **≤2:** authorization is split between a serializer and policy, or services require the whole coordinator and call back into it. A class name is not proof of separation. |
| 4. Data contracts and state | 10 | Identify input/output types, required values, optional values, and possible states at each boundary. Examine React state as well as Ruby objects. | **4:** records or small explicit values retain their meaning; malformed or absent inputs have deliberate handling; UI state has one owner. **≤2:** hidden string-key hash contracts, overloaded flags, blanket nil handling, or duplicated state make invalid combinations hard to see. Do not require a new class for every hash. |
| 5. Proportion and ease of change | 10 | Plan one cadence edit and one presentation edit. Explain why each affected file must change. Identify abstractions that could be removed. | **4:** changes stay with the rule they alter; dependencies and abstractions pay for themselves now. **≤2:** forwarding classes, speculative flexibility, broad mode switches, or one simple change touching unrelated layers. More files and less SQL earn no automatic credit. |
| 6. Correctness and operational clarity | 10 | Explain retries, duplicate protection, locks, transaction ownership, source/cache boundaries, stale reads, and time-zone meaning. Identify what persists if a write fails and which effects lie outside the transaction. Inspect report loading cost. | **4:** failure behavior and guarantees are visible at public entry points and supported by focused checks. **≤2:** correctness depends on an undocumented transaction requirement, or a retry can repeat an effect the code assumes is protected by rollback. Keep necessary safeguards even if removing them would shorten code. |
| 7. Tests as readable examples | 10 | Read one cadence test, one reply ambiguity test, and one failed-write test. Predict which failure each assertion catches. | **4:** named, bounded scenarios explain behavior and have a clear reason to fail. **≤2:** unexplained seed IDs, whole-demo resets for small rules, framework internals, or duplicated implementation dominate the scenario. Keep dedicated integration checks where the boundary really needs them. |
| 8. Conventions and explanation | 10 | Compare file/class names, associations, serializer fields, routes, docs, and the code actually executed. Check route grouping, mapping alignment, and concise labels where they improve scanning. Read setup and one architectural exception. | **4:** familiar Rails/React conventions, consistent style, explicit deviations, and concise reasons for non-obvious choices. **≤2:** custom plumbing without a demonstrated need, stale diagrams, misleading method names, or prose used to excuse code that could be clearer. |

## Checks that a total cannot replace

- Wrong-recipient/cross-clinic behavior, duplicate-send defects, lost history, source writes, or broken setup block approval until resolved. A suspected risk is recorded as unverified; it is not silently promoted to a proven bug.
- If the AI reviewer cannot establish a critical rule's owner or explain its side effects from current source evidence, readability is not accepted even if the tests pass.
- Input, state, side-effect, and transaction contracts must be visible in the code or ordinary documentation. Record missing contracts as code or documentation gaps.
- Do not deduct for excluded mobile layouts, production deployment, vendor accounts, or production sign-in. Preserve the supplied replica boundary and this project's existing desktop/examiner constraints.

### Calibrating 2 versus 3

Rating 3 means friction is *recorded but does not hide behavior*; rating 2 means the reader must *reconstruct* behavior. The following checks decide borderline cases:

- **Owner test (categories 2, 3, 5)** — Can a reviewer follow the call site to the authoritative decision and explain what each collaborator contributes? A clear call into another file is ordinary navigation. A workflow can combine distinct decisions when their owners and the final decision are visible. Example of 3: a scheduler calls a named cadence predicate and applies its result. Example of 2: a coordinator and policy each enforce part of the same cadence rule, and a fallback can override the policy without the call making that clear. Judge the reconstruction required and record where it happened.
- **Contract test (categories 1, 4):** can the reviewer state a boundary's inputs, outputs, and nil/absent behavior from the signature and immediate body alone? If they must search producers/consumers to learn which keys a hash carries or what `nil` means there, that is a 2. Example of 3: a small explicit value object or documented record at the boundary. Example of 2: a string-key hash whose keys and tri-state (`nil` vs `false`) meaning are only discoverable in the consumer.

- **Boundary test (categories 4, 6, 7)** — Can the reviewer predict the state after success, a relevant failure, and a repeat? Example of 3: the code shows which writes share a transaction and a test asserts what remains after failure. Example of 2: the caller has to infer which writes roll back, or the test checks a response while missing a partial write or duplicate effect. Apply the cases that matter to the operation.

- **Entry-point check (categories 2, 3, 8):** from the route file or equivalent entry-point listing, can the reviewer identify the app areas, distinguish page loads from API operations, and map a method/path to its responsible controller action and access boundary? A 3 has clear grouping and discoverable ownership, with recorded friction that does not hide behavior. A 2 requires reconstructing areas from an undifferentiated list or tracing unrelated responsibilities through a catch-all controller. A 4 makes this map clear in both source and the framework's generated listing (or equivalent authoritative entry-point inventory), with a demonstrated workflow trace. Prefer ordinary framework declarations, meaningful grouping, consistent formatting, and short useful labels. Do not award points just for comments, alignment, extra files, or more controllers; do not require this project's exact layout. A shared React shell is legitimate when its distinction from area-specific API handlers is explicit. Record the concrete navigation burden before recommending a split or formatting change.

When these checks disagree across sampled paths within a category, rate the worse result and record the examined paths.

## Review exercises

Exercises 1, 2, and 4 are mandatory (see Mandatory evidence above); exercises 3 and 5 are required only when their categories would otherwise be U. Use the same rubric revision and comparable exercises before and after a refactor. Record the expected behavior before tracing the implementation, then compare the prediction with the code and executed checks. Documentation and editor navigation are part of the review. For exercise 1, record the expected owner, actual owner, source locations, and any backtracking needed to establish ownership. Do not measure review time or require a human reviewer.

1. **Find the rules:** locate day-3 sending, child-to-guarantor routing, and the condition that closes an elapsed visit. Record the expected owner before the source trace, then note surprises. Prior familiarity does not invalidate the exercise; verify the conclusion against the current implementation.
2. **Trace a reply:** follow a standalone YES and a YES-with-a-request. Explain matching, stale-data behavior, writes, staff work, and the return result. Repeat with two visits sharing the SMS conversation. Start by mapping the app areas in the route file and generated route listing; identify one browser-page and API entry point per area where applicable, their controller actions, and where access is checked.
3. **Inspect the boundary:** show which database can be changed, who starts the transaction, and what remains if a batch fails after its marker is written.
4. **Make a bounded change in a disposable checkout:** change the day-3 rule to day 4, or change one display label. Before editing, predict the files and relevant tests. Compare that prediction with the actual diff. Do not alter the accepted cadence in the main app as part of grading.
5. **Explain a failure:** use a focused failing test to identify the broken rule without learning all fixture IDs. Record whether the test itself helped or obstructed diagnosis.

For each exercise, record the expected behavior, source locations, actual changes, and verification results. Meaningful navigation between routes, models, policies, and serializers is normal; repeated backtracking to reconstruct a rule indicates a comprehension problem.

## Principles to apply, with limits

These are project applications of the research below, not mandatory patterns prescribed by every source.

- **Readable intent:** use domain names and explicit units. Prefer a clear branch over a clever expression. Shorter is better only when it also reduces what the reader must infer.
- **Cohesion and low coupling:** keep a rule's related decisions together and give callers a narrow useful interface. Splitting a file while retaining broad back-and-forth dependencies does not accomplish that.
- **Information hiding:** callers should not reconstruct an internal field merge or remember a hidden precondition. A service receiving the entire application coordinator needs a strong justification.
- **Single responsibility:** separate presentation from recipient/permission decisions. This does not mean one method per class or a new service for every action.
- **DRY:** avoid duplicate business knowledge. Do not force two merely similar cases through a growing flag-driven abstraction. Modest duplication can be easier to maintain than the wrong common API.
- **YAGNI/KISS:** solve the required problem directly. Simplicity includes error handling and safe boundaries; deleting those is not simplification.
- **SOLID as questions:** can implementations be substituted without surprising the caller; is the interface larger than the consumer needs; is a change localized? Do not add interfaces, factories, inheritance, or dependency-injection containers just to tick an acronym.
- **Models and serializers:** use existing domain records for internal work when that is clearest. Serialize at a real response boundary. A plain Ruby value can be appropriate; an undocumented bag of keys is not made safe by naming its builder a serializer.
- **SQL versus Active Record:** prefer the clearest implementation that preserves correctness and measured loading behavior. Ordinary record queries should feel natural in Rails. A justified bulk SQL operation can be clearer than a Ruby loop; a SQL ban is not an engineering principle.
- **Testing and refactoring:** preserve the relevant behavior and replace confusing structure in small, reviewable steps. A green suite is a safety net, not proof of readability. Remove superseded implementation rather than retaining a second path.

## Research and what each source actually supports

These are practitioner guidance, official documentation, and one empirical study—not a unanimous definition of good code. Reviewed November 6, 2026. No source supplies the numerical weights or interpretation bands in this rubric.

| Primary source | Useful finding and limit |
| --- | --- |
| [Google: What to look for in code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html) | Review design, complexity, useful tests, names, and documentation. Treat developer comprehension as a real concern. Style disagreements alone should not masquerade as defects. |
| [Microsoft Research: Expectations, Outcomes, and Challenges of Modern Code Review](https://www.microsoft.com/en-us/research/publication/expectations-outcomes-and-challenges-of-modern-code-review/) | The 2013 study used observations, interviews, surveys, and review comments at Microsoft; understanding code/change was central. This supports comprehension exercises, not a universal cleanliness formula. |
| [John Ousterhout: The Nature of Complexity](https://web.stanford.edu/~ouster/cgi-bin/cs190-winter18/lecture.php?topic=complexity) | Look at reader effort, ripple effects of changes, and hidden knowledge—not size alone. This is design guidance rather than an empirical score calibration. |
| [Ousterhout: Software Design Book](https://web.stanford.edu/~ouster/cgi-bin/book.php) | He explicitly notes disagreement with Robert Martin about method length and comments. There is no basis here for calling a five-line method limit a universal best practice. |
| [Martin Fowler: Refactoring Boundary](https://martinfowler.com/bliki/RefactoringBoundary.html) | Improving understandability and changeability is the purpose of refactoring. Mechanical rearrangement needs to be judged against that purpose. |
| [Martin Fowler: YAGNI](https://martinfowler.com/bliki/Yagni.html) | Speculative functionality and abstraction carry cost. This does not excuse neglecting tests or making code difficult to change. |
| [Sandi Metz: The Wrong Abstraction](https://sandimetz.com/blog/2016/1/20/the-wrong-abstraction) | Reconsider a shared abstraction that accumulates modes and special cases. Eliminating every repeated expression can be the wrong tradeoff. |
| [Rails: Active Record Basics](https://guides.rubyonrails.org/active_record_basics.html) and [Query Interface](https://guides.rubyonrails.org/active_record_querying.html) | Use familiar relationships and query tools; examine loading, locks, and SQL behavior. The guides do not require a service/serializer layer for every operation. |
| [Ruby Style Guide: Boolean keyword arguments](https://rubystyle.guide/#boolean-keyword-arguments) | Named boolean arguments make call sites more legible. This community-maintained guide is a convention source, not a language law. |
| [React: Choosing the State Structure](https://react.dev/learn/choosing-the-state-structure) and [Thinking in React](https://react.dev/learn/thinking-in-react) | Organize responsibilities and ownership of state; avoid contradictory and redundant state. Component extraction depends on the actual complexity, not a fixed file length. |

## Reusable review instruction

For an individual change, use the focused review and give a finding only when it has a concrete consequence. For a formal assessment, review the exact supplied revision and begin with a source trace. Evaluate the explanation and evidence. For every deduction, provide a file and line, the inference or navigation burden, its maintenance consequence, and the smallest improvement. Separate facts, risks, preferences, and unchecked paths. Record category ratings and evidence. Mark missing evidence U. Preserve the weights and apply the pass and cap rules. Publish a total only after the mandatory exercises are complete and every category is rated. Include the largest file and the most-depended-upon object in the scope. Report the three changes most likely to reduce reader effort, with a before/after comprehension check for each.

## Score record template

- Revision / artifact and rubric revision:
- Project-specific scope and adapted exercises (when reused):
- AI reviewer and review method (human review is not required):
- Scope examined and explicit exclusions:
- Evidence: source inspection / executed checks / runtime / change exercises:
- Category 1–8 ratings and supporting file:line evidence:
- Worst paths examined (largest implementation file and implementation object with the most distinct callers):
- Mandatory exercises 1, 2, 4: expected vs actual owners and behavior, supporting source locations, predicted vs actual files, and executed check results:
- Weighted score (only if none are U):
- Pass rule check (at least 85, no category below 3, categories 1-3 at least 3, none U):
- Cap rule triggered? (exercise and ownership evidence or unrelated-layer changes):
- Verdict: pass / conditional (70-84) / fail:
- Critical failures / unresolved risks:
- Three prioritized improvements and how to reassess them:

This rubric supplements the assignment brief with human code-quality criteria that an AI reviewer can assess without requiring human participation. It does not turn a maintainability score into a production-readiness claim.
