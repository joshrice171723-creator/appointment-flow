# Frontend code quality rubric

Rebuilt 2026-11-10 as a source-linked review checklist. The earlier numerical weights, pass threshold, cap, and mandatory scoring exercises are retired. Review questions are editorial applications of the cited sources, not a grading system supplied by their authors.

## Focused review of a change

Use the applicable rows to review one workflow at a time. Begin at the entry point and follow the inputs, state owner, event, request, server result, and visible result. If this is a refactor, trace that path before and after and describe what became easier to understand. Read the relevant source passage in the [frontend guide](Frontend-Coding-Guide.md#start) when a finding depends on its guidance.

Mark each applicable row **Supported**, **Needs revision**, or **Unchecked**. Use **Not applicable** when a row genuinely falls outside the changed path. Write the evidence and consequence of each finding. A score would mix separate questions, such as whether the code explains the workflow and whether the browser exercise actually passed.

| Check | What a reviewer should be able to establish | Evidence to look for |
| --- | --- | --- |
| Names, dependencies, and boundaries | The call site names the operation and makes its inputs visible. A module or hook groups one responsibility and exposes only what callers need. | Trace the call and imports. Explain which details stay local after extraction. [F01](Frontend-Coding-Guide.md#f01) · [F02](Frontend-Coding-Guide.md#f02) · [F03](Frontend-Coding-Guide.md#f03) |
| State and rendering | Each editable value has an owner. Derived values follow their inputs. Loading, empty, and failed states have distinct meanings. | Point to draft ownership, persisted values, and relevant transitions. Demonstrate the states the change affects. [F04](Frontend-Coding-Guide.md#f04) · [F05](Frontend-Coding-Guide.md#f05) · [F06](Frontend-Coding-Guide.md#f06) |
| User action and request identity | A write starts from its actual interaction. The selected record and the record that started a pending request stay distinguishable. | Trace the submit handler, then force response reordering if this path can race. Verify current rows, feedback, and draft. [F07](Frontend-Coding-Guide.md#f07) · [F08](Frontend-Coding-Guide.md#f08) |
| API result and recovery | Transport failure, rejected action, ambiguous outcome, and accepted write followed by failed refresh lead to appropriate feedback. Repeating a consequential action follows its server contract. | Compare client handling with the Rails action and write boundary. Check rejected drafts and persisted records when applicable. [F09](Frontend-Coding-Guide.md#f09) · [F10](Frontend-Coding-Guide.md#f10) · [F11](Frontend-Coding-Guide.md#f11) |
| Accessible interaction and plain language | Users can identify the control, complete the action by keyboard, find the feedback, and tell what to do next. Data tables retain header relationships. | Check affected actions, labels, focus, feedback, and changed strings. Record which browser and assistive technology checks actually ran. [F12](Frontend-Coding-Guide.md#f12) · [F13](Frontend-Coding-Guide.md#f13) |
| Desktop layout | The affected view stays usable at the supported desktop sizes and preserves zoom and reduced-motion behavior. | Check 1366×768 and 1920×1080 for view changes. Exercise long values, zoom, keyboard, and motion where relevant. [F14](Frontend-Coding-Guide.md#f14) |
| Regression evidence | The check would fail for a specific user-visible or persistence regression. The evidence matches the claim. | Name the scenario and report the observed result. Distinguish source review, tests with stubbed responses, and real browser plus API evidence. [F15](Frontend-Coding-Guide.md#f15) |
| Performance changes | A concrete delay warrants the change, and the comparison measures the user task under the same conditions. | Record before and after timing and the component of the delay that changed. [F16](Frontend-Coding-Guide.md#f16) |

## Recording findings

For each problem, provide a file and line, what the reader or user experiences, the consequence, and a correction that fits the path. For example, a source trace may show that an older load updates the current list. A controlled browser exercise can establish that switching clinics actually displays the wrong rows. Mark the second claim **Unchecked** until the exercise runs.

Prioritize broken actions, incorrect data, wrong-record effects, unrecoverable drafts, inaccessible controls, and other consequential findings according to the changed scope. Record material unverified paths. For whole-app work, review the Rails contract with the [backend rubric](apex-human-code-quality-rubric-2026-11-06.md) and trace any shared finding through both sides once. Record actual human review separately if it takes place.
