# Ruby and Rails code quality rubric

Rebuilt 2026-11-10 as a source-linked review checklist. The earlier numerical weights, pass threshold, cap, and mandatory scoring exercises are retired. This operational checklist is an editorial translation of the cited guidance, not a grading system supplied by the books.

Use this source-linked review checklist to assess whether a developer can understand and safely change the code. The criteria below turn named passages from the [Ruby/Rails guide](Ruby-and-Rails-Coding-Guide.md#start) and documented Rails behavior into review questions. The evidence workflow and Appointment Flow constraints are project choices. Record findings without a numerical score.

<a id="focused-review"></a>
## Focused review of a change

1. Name the entry point, behavior and constraint under review. Start with a real case and inspect its callers and tests.
2. Use the applicable rows below. For a refactor, trace the same case before and after. Explain which fact is easier to find or which dependency is easier to understand.
3. Record **Meets**, **Revise**, **Unverified** or **Outside scope** for each applicable area. Use a file and line, an observed consequence and a concrete correction for each finding. Distinguish a demonstrated defect, an unresolved risk and a preference.
4. Report evidence separately. Source review establishes what the code says. An executed check establishes behavior in the checked environment. A human's acceptance requires a human's review.

| Criterion | What a reviewer should be able to show | Basis |
| --- | --- | --- |
| Business cases | Describe normal, rejected and special outcomes from the action and its rule. Point to the place each outcome is decided. | [B1](Ruby-and-Rails-Coding-Guide.md#b1) |
| Proportion | Describe the burden removed by an extraction. Show the concrete cases it unifies and the requirement that makes them change together. Confirm the replaced path is gone. | [B2](Ruby-and-Rails-Coding-Guide.md#b2), [B9](Ruby-and-Rails-Coding-Guide.md#b9) |
| Dependencies | List the information a rule consumes. Identify the decision owner and the result callers request. Locate any changing external interface. | [B4–B5](Ruby-and-Rails-Coding-Guide.md#b4), [B7](Ruby-and-Rails-Coding-Guide.md#b7), [B12](Ruby-and-Rails-Coding-Guide.md#b12) |
| Call-site contract | Explain ambiguous arguments, units, returned values and missing data by inspecting the call and its definition. | [B6](Ruby-and-Rails-Coding-Guide.md#b6), [B8](Ruby-and-Rails-Coding-Guide.md#b8) |
| Request flow | Follow the route to the action, allowed input and scoped lookup, then to the response. Identify each step at the request level and any guarantee provided by a callback or block wrapper. | [B10–B11](Ruby-and-Rails-Coding-Guide.md#b10), [R1–R2](Ruby-and-Rails-Coding-Guide.md#r1) |
| Persistence and side effects | Predict state after success, failure and relevant retry. Show transaction and connection ownership. Check writes against the read-only PMS boundary. | [R3–R4](Ruby-and-Rails-Coding-Guide.md#state-changes) |
| Behavioral evidence | Identify the exact regression a check catches. Pick a check at the rule, request, database or runtime boundary appropriate to the claim. | [B3](Ruby-and-Rails-Coding-Guide.md#b3), [R5](Ruby-and-Rails-Coding-Guide.md#behavior-tests) |

## Scope and evidence

For a patch, review affected callers and consequential behavior. For an application-wide change, sample each changed workflow and all affected write, permission and retry boundaries. Trace the React side using the [frontend rubric](Frontend-Code-Quality-Rubric.md) when the API or a visible workflow changes.

A demonstrated wrong recipient, cross-clinic access, duplicate delivery, lost history, PMS write or broken supported setup requires correction. Preserve the accepted assessment scope, including the disposable synthetic experience and SELECT-only PMS boundary. Deliberate exclusions stay outside the review.

Keep observed facts and evidence gaps visible. A successful suite alone cannot tell you whether the next developer will find the business rule. Count files, lines or jumps only when that helps locate a concrete burden. The review ends with supported findings and the remaining verification gaps.

## Example finding

An illustrative controller passes `refresh: true` into a shared transaction helper. The call site does not show whether a completed refresh survives a rejected action. Trace both paths and cite the transaction boundary before recommending a change. If the two operations have separate commit requirements, make their order visible while preserving how each path persists. [R3](Ruby-and-Rails-Coding-Guide.md#state-changes)

## Handoff

Record the revision and paths reviewed, a before-and-after trace where relevant, findings by consequence, and the checks run at each boundary. Mark any untested behavior as such. Review results apply to the examined paths and revision.
