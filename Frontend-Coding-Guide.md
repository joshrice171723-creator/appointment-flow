# Writing React frontends for humans

Revision 1 · 2026-11-10. An original project guide for agents and human reviewers.

<a id="start"></a>
## Start here

1. Trace a user action from route and screen through state owner, request, Rails rule owner, response, and visible result.
2. Use the task router. Read the relevant topics before choosing a design.
3. Name the comprehension problem and establish the behavior to preserve.
4. Make the smallest complete change, migrate callers, and remove superseded paths.
5. Apply the [frontend rubric](Frontend-Code-Quality-Rubric.md). Report source, tests, browser behavior, and missing evidence separately.

For a whole-app refactor, read this guide and the [backend guide](Ruby-and-Rails-Coding-Guide.md) completely. Narrow tasks need this front matter and applicable topics. Patterns do not authorize new features, dependencies, or framework migrations.

## Scope and source honesty

Observed stack: React/React DOM 19.1.1, JavaScript/JSX, esbuild 0.25.9, plain CSS, Rails JSON endpoints, Playwright. Verify installed versions before implementation. Live React documentation may describe newer releases; no newer-only API is required here.

This is an original **50-topic guide with 100 original examples**, organized around five books. These are our topic numbers, **not the books' chapter numbers**. It is not an exhaustive chapter digest or substitute for the books. Public contents, author material, selected public chapters, and official documentation informed the selection. Paid full texts were not available. Do not claim full-book reading or exact chapter summaries.

Book connections are thematic. Detailed defaults, project examples, verification prompts, and exceptions are our engineering recommendations, not quotations attributed to the authors. Existing code establishes behavior and constraints; it is not the design exemplar. Ruby design principles can transfer, but Ruby class patterns do not dictate React structure.

<a id="books"></a>
## Selected books

These are established specialist references selected for fit, not a claimed sales ranking.

| Book | Core theme and use | Source coverage |
| --- | --- | --- |
| [Learning React, 2nd edition](https://www.oreilly.com/library/view/learning-react-2nd/9781492051718/), Alex Banks and Eve Porcello | Components, functional programming, state, hooks, and data-driven interfaces provide a React foundation. Connects to R01–R10. | Publisher contents inspected, not the paid full text. Predates React 19; current official docs decide API compatibility. |
| [Eloquent JavaScript, 4th edition](https://eloquentjavascript.net/), Marijn Haverbeke | Language fundamentals, modules, errors, browser programming, and asynchronous operations explain the code underneath React. Connects to J01–J10. | Author's open book index and [async chapter](https://eloquentjavascript.net/11_async.html) consulted. Its project architectures are not requirements here. |
| [Learning Patterns](https://www.patterns.dev/book/), Addy Osmani and Lydia Hallie | A vocabulary for JavaScript, React, rendering, and performance tradeoffs. Patterns must solve present problems. Connects to P01–P10. | Author-hosted ebook listing and [online catalog](https://www.patterns.dev/react/) consulted. The evolving site is not asserted to match a frozen edition page for page. |
| [Every Layout, 3rd edition](https://every-layout.dev/), Heydon Pickering and Andy Bell | Browser layout algorithms and composable spatial relationships help replace brittle positioning. Connects to L01–L10. | Public introduction, layout index, and [box-model material](https://every-layout.dev/rudiments/boxes/) consulted; paid chapters not read in full. |
| [Inclusive Components](https://book.inclusive-components.design/), Heydon Pickering | Interaction design includes semantics, keyboard behavior, focus, and different ways of perceiving content. Connects to A01–A10. | [Public companion](https://inclusive-components.design/) and [table article](https://inclusive-components.design/data-tables/) consulted. Paid updates and modal chapter not represented as fully reviewed. |

## Current primary references

- [React state structure](https://react.dev/learn/choosing-the-state-structure): avoid contradictory and redundant state.
- [React effects](https://react.dev/learn/you-might-not-need-an-effect): derive display values during rendering; handle user actions in events.
- [React synchronization](https://react.dev/learn/synchronizing-with-effects): dependencies and cleanup describe external resource lifetimes.
- [Playwright practices](https://playwright.dev/docs/best-practices): user-facing locators and isolated observable scenarios.
- [WAI forms](https://www.w3.org/WAI/tutorials/forms/): labeling, instructions, validation, and notification.

These references support those concepts. They do not establish that our examples passed runtime or accessibility checks.

<a id="router"></a>
## Find guidance by task

| Task | Start here | Related boundary |
| --- | --- | --- |
| Hard-to-follow component | [R02](#r02), [P01](#p01) | Props and extraction cost |
| Duplicate state | [R03](#r03), [R04](#r04), [R05](#r05) | [P07](#p07) shared state |
| Effects and stale screens | [R06](#r06), [R07](#r07) | [P05](#p05) resource identity |
| Saving and conflict | [J06](#j06), [P03](#p03), [P04](#p04) | Backend state-changes card |
| URL or time bugs | [J08](#j08), [J09](#j09) | API contract |
| CSS overflow | [L01](#l01), [L05](#l05), [L07](#l07) | [L10](#l10) supported displays |
| Forms and keyboard | [A01](#a01), [A02](#a02), [A03](#a03) | [A07](#a07) focus |
| Tables and feedback | [A04](#a04), [A05](#a05), [A09](#a09) | Record-backed values |
| Performance | [R10](#r10), [P08](#p08) | Measured runtime and build cost |
| Verification | [P09](#p09), [P10](#p10), [A10](#a10) | Frontend rubric |

<a id="decisions"></a>
## Decision cards

**Rule ownership.** Rails owns permissions, recipients, cadence, durable status, version checks, and transaction outcomes. React owns selection, draft input, disclosure state, and presentation. Expose enough server facts to explain the screen without copying server policy. Review both sides when changing a boundary.

**Extraction.** Name what the caller no longer needs to know. Components own coherent rendering or interaction; hooks own coherent reactive lifecycles. Keep direct code if extraction merely forwards props or hides call order. Shared appearance alone does not establish shared policy. There are no mandatory file counts or method-length limits.

**Failure.** Distinguish rejection, accepted write followed by refresh failure, and unknown outcome after a lost response. Preserve drafts appropriately. Do not announce durable success before acceptance. Read cancellation does not undo server work. Idempotency and transaction evidence remain necessary even with a disabled submit button.

**Shared infrastructure.** Share stable transport mechanics; keep screen-specific navigation and recovery visible at the screen. Prefer explicit props until shared ownership justifies context. Patient replies and staff actions may have different policies. Do not introduce a workflow engine or global store merely to make callers uniform.

**Proportion.** Dedicated mobile/tablet layouts, production login gates, vendor integrations, unrequested features, and decorative marketing copy remain outside scope. Preserve desktop 1366×768 and 1920×1080, browser zoom, keyboard access, and reduced motion. Refactoring does not authorize business-rule changes.

<a id="examples"></a>
## How to read examples

Every code block is an original teaching fragment, not a complete drop-in file. Paired samples show two applications, not necessarily bad/good versions. JSX assumes React imports and named props/state/collaborators in scope; pairs sometimes share names. Helpers such as postJson are illustrative contracts, not installed APIs. Browser-test fragments assume Playwright page/expect, fixtures, and routes registered before navigation. CSS targets illustrative selectors. Do not create unnecessary production abstractions just to copy an example.

Verification prompts are future implementation checks. Syntax checks do not prove behavior, race safety, contrast, or screen-reader acceptance. Documentation-only edits need content validation, not the app suite.

## Table of contents

- [React](#react): [R01](#r01) rendering · [R02](#r02) components · [R03](#r03) drafts · [R04](#r04) derivation · [R05](#r05) phases · [R06](#r06) effects · [R07](#r07) races · [R08](#r08) keys · [R09](#r09) hooks · [R10](#r10) memoization
- [JavaScript](#javascript): [J01](#j01) values · [J02](#j02) inputs · [J03](#j03) transformations · [J04](#j04) absence · [J05](#j05) modules · [J06](#j06) HTTP · [J07](#j07) async order · [J08](#j08) URLs · [J09](#j09) time · [J10](#j10) formatting
- [Architecture](#patterns): [P01](#p01) sharing · [P02](#p02) transport · [P03](#p03) validation · [P04](#p04) uncertain writes · [P05](#p05) identity · [P06](#p06) optimism · [P07](#p07) context · [P08](#p08) dependencies · [P09](#p09) tests · [P10](#p10) races in tests
- [Layout](#layout): [L01](#l01) boxes · [L02](#l02) spacing · [L03](#l03) wrapping · [L04](#l04) width · [L05](#l05) grid minima · [L06](#l06) repeated summaries · [L07](#l07) overflow · [L08](#l08) tokens · [L09](#l09) motion · [L10](#l10) desktop evidence
- [Inclusive interaction](#inclusive): [A01](#a01) native controls · [A02](#a02) labels · [A03](#a03) errors · [A04](#a04) announcements · [A05](#a05) tables · [A06](#a06) disclosure · [A07](#a07) focus · [A08](#a08) toggles · [A09](#a09) copy · [A10](#a10) evidence
- [Joint handoff](#handoff)

<a id="react"></a>
## React: components, state, and effects

Reading connection: Learning React and official React documentation. Detailed rules below are original project applications.

<a id="r01"></a>
### R01 · Keep rendering a description

**Meaning.** Rendering describes the screen from inputs. Saving during render makes a harmless rerender capable of changing records. Put writes in the event that requests them. This is an ownership rule, not a reason to replace every component.

**Agent check.** Can a second render send a request or alter an external object?

**Example 1.**
```jsx
function SaveButton({ onSave }) {
  return <button type="button" onClick={onSave}>Save</button>;
}
```
**Example 2.**
```jsx
function Count({ cases }) {
  return <p>{cases.length} cases</p>;
}
```
**Verify.** Render twice and confirm no mutation request occurs.

<a id="r02"></a>
### R02 · Name components by responsibility

**Meaning.** A boundary should let readers forget a coherent detail. A follow-up summary can own a display contract. A universal panel with unrelated mode flags makes callers reconstruct behavior. Extract for ownership or meaningful repetition, not a line limit.

**Agent check.** Can callers predict output from the name and props?

**Example 1.**
```jsx
function FollowUpSummary({ name, reason }) {
  return <section><h2>{name}</h2><p>{reason}</p></section>;
}
```
**Example 2.**
```jsx
<FollowUpSummary name={patient.name} reason={followUp.reason} />;
```
**Verify.** Change summary wording and identify the necessary files.

<a id="r03"></a>
### R03 · Give drafts one owner

**Meaning.** A form draft belongs to the component coordinating submission and cancellation. Children receive a value and change callback. Avoid synchronized copies in screen, form, and input. A draft separate from the last saved record is legitimate when the distinction is intentional.

**Agent check.** Which component can reset or submit the whole draft?

**Example 1.**
```jsx
function NoteInput({ value, onChange }) {
  return <textarea aria-label="Contact note" value={value}
    onChange={event => onChange(event.target.value)} />;
}
```
**Example 2.**
```jsx
const [note, setNote] = useState("");
<NoteInput value={note} onChange={setNote} />;
```
**Verify.** Type, fail a save, retry, and confirm the draft survives rejection.

<a id="r04"></a>
### R04 · Derive display values

**Meaning.** Filtered rows and local counts follow from records and filters. Storing them separately adds synchronization obligations. Start with direct calculation; measure before caching. A server total across pages cannot be inferred from the visible page alone.

**Agent check.** Is this independent state or a calculation?

**Example 1.**
```js
const visibleCases = cases.filter(item => item.state === selectedState);
```
**Example 2.**
```js
const visibleCount = visibleCases.length;
const totalCount = response.total_count;
```
**Verify.** Change filter and records independently; check visible and server totals.

<a id="r05"></a>
### R05 · Represent request phases deliberately

**Meaning.** Unrelated booleans can describe impossible combinations of initial loading, error, and success. A phase makes transitions inspectable. Refreshing existing data and submitting a draft may genuinely be independent; do not force them into one global busy flag.

**Agent check.** Can every represented combination occur?

**Example 1.**
```js
const initialPage = { phase: "loading", data: null, error: null };
```
**Example 2.**
```js
function failedPage(message) {
  return { phase: "error", data: null, error: message };
}
```
**Verify.** Exercise initial failure separately from failure while old data is displayed.

<a id="r06"></a>
### R06 · Use effects for external synchronization

**Meaning.** Name the external resource an effect synchronizes. Filtering and labels are rendering calculations. A timer has a lifetime and cleanup. User-requested mutations belong in handlers. Dependencies describe reactive inputs, not a way to suppress inconvenient updates.

**Agent check.** What resource exists because this effect runs?

**Example 1.**
```jsx
useEffect(() => {
  const timer = setInterval(refresh, intervalMs);
  return () => clearInterval(timer);
}, [refresh, intervalMs]);
```
**Example 2.**
```js
const title = `${clinic.name}: appointments`;
```
**Verify.** Unmount and remount; confirm timers do not accumulate.

<a id="r07"></a>
### R07 · Reject obsolete read responses

**Meaning.** An old clinic response must not replace the current clinic. Cancellation reduces work; active flags or request identity protect visible results. Also key displayed data by resource identity so old records cannot appear under a new label. Aborting reads is not a server-write rollback protocol.

**Agent check.** Can an older response overwrite a newer selection?

**Example 1.**
```jsx
useEffect(() => {
  let active = true;
  const controller = new AbortController();
  loadClinic(clinicId, controller.signal).then(
    data => { if (active) setPage({ clinicId, data }); },
    error => { if (active) setError(error.message); }
  );
  return () => { active = false; controller.abort(); };
}, [clinicId]);
```
**Example 2.**
```js
const currentData = page?.clinicId === clinicId ? page.data : null;
```
**Verify.** Delay A, load B, release A. B must remain visible. Apply identity checks to errors too.

<a id="r08"></a>
### R08 · Preserve identity with stable keys

**Meaning.** Keys connect rows to their component state. Array position is not a stable identity when rows reorder. Use record IDs. Deliberately changing an editor key can reset a draft, but decide whether losing that draft is acceptable first.

**Agent check.** Does row state follow the same record after sorting?

**Example 1.**
```jsx
cases.map(item => <CaseRow key={item.id} followUp={item} />);
```
**Example 2.**
```jsx
<CaseEditor key={followUp.id} followUp={followUp} />;
```
**Verify.** Edit a row and reorder; confirm draft identity. Check intentional record changes separately.

<a id="r09"></a>
### R09 · Give hooks a useful contract

**Meaning.** A hook earns its place by owning a coherent reactive lifecycle. Expose what loads and what action callers can request. A hook routing every screen's writes, navigation, and draft resets hides different policies. Leave those decisions with the screen unless genuinely shared.

**Agent check.** Can a caller explain the hook without opening it?

**Example 1.**
```jsx
const { appointments, loading, error, reload } = useAppointments(clinicId);
```
**Example 2.**
```jsx
async function handleSaved() {
  setNote("");
  await reload();
}
```
**Verify.** Trace load and save separately; name the owners of navigation and reset.

<a id="r10"></a>
### R10 · Measure before memoizing

**Meaning.** Memoization adds identity and dependency reasoning. Use it for measured expensive calculation or child rendering, not every callback. Compare the same workload and include network/setup cost. A shorter source file or faster-looking expression is not evidence.

**Agent check.** Which measurement justifies this cache?

**Example 1.**
```js
const sortedCases = [...cases].sort(compareCases);
```
**Example 2.**
```jsx
const sortedCases = useMemo(
  () => [...cases].sort(compareCases), [cases, compareCases]
);
```
**Verify.** Compare representative timings; retain the simpler version when equivalent.

<a id="javascript"></a>
## JavaScript: contracts and asynchronous boundaries

Reading connection: Eloquent JavaScript. These topics are original applications to the project.

<a id="j01"></a>
### J01 · Keep identities and quantities distinct

**Meaning.** A patient ID is not an amount. Normalize according to the API contract instead of converting every string to a number. Failed conversion can produce zero or NaN and select the wrong record. Put ambiguous units in names.

**Agent check.** Where is the boundary type established?

**Example 1.**
```js
const refreshIntervalMs = 5 * 60 * 1000;
```
**Example 2.**
```js
const selectedId = searchParams.get("patient");
const selected = patients.find(item => String(item.id) === selectedId);
```
**Verify.** Check missing, malformed, and valid selections without silently choosing the first record.

<a id="j02"></a>
### J02 · Make inputs readable

**Meaning.** Use an options object when positional arguments hide meaning. Simple predicates do not need ceremonial wrappers. Keep output shapes consistent at module boundaries. Avoid arbitrary options bags that leave every caller responsible for interpreting combinations.

**Agent check.** Can the call be understood without its declaration?

**Example 1.**
```js
function casePath({ caseId }) {
  return `/work/${encodeURIComponent(caseId)}`;
}
```
**Example 2.**
```js
const href = casePath({ caseId: followUp.id });
```
**Verify.** Inspect a call site for unexplained units and flags.

<a id="j03"></a>
### J03 · Preserve records during transformation

**Meaning.** Presentation calculations should not mutate input records or shared arrays. An in-place sort can reorder another consumer unexpectedly. Create a new collection for sorting and selection. Do not deep-clone every API response when a shallow transformation is sufficient.

**Agent check.** Does this calculation change another owner's data?

**Example 1.**
```js
const ordered = [...cases].sort((a, b) => a.name.localeCompare(b.name));
```
**Example 2.**
```js
const updated = cases.map(item => item.id === changed.id ? changed : item);
```
**Verify.** Freeze a fixture during a focused transformation check.

<a id="j04"></a>
### J04 · Distinguish absence from zero

**Meaning.** Zero records, missing data, an empty draft, and denied access have different meanings. Nullish defaults preserve valid zero and false. Required boundary data should be validated rather than turned into an empty successful screen. Do not let defensive fallback code conceal a contract violation.

**Agent check.** Does the fallback hide malformed data?

**Example 1.**
```js
const displayedCount = response.count ?? "Unavailable";
```
**Example 2.**
```js
function requireCases(payload) {
  if (!Array.isArray(payload.cases)) throw new Error("Invalid cases response");
  return payload.cases;
}
```
**Verify.** Check zero, null, absent properties, and malformed collections.

<a id="j05"></a>
### J05 · Keep modules traceable

**Meaning.** A module should expose names describing one coherent job. Catch-all utility files collect unrelated decisions. Direct imports should lead to implementations without a chain of re-export files. Extract shared knowledge, not every short expression.

**Agent check.** Which requirement would change this module?

**Example 1.**
```js
export function isResolved(followUp) {
  return followUp.state === "resolved";
}
```
**Example 2.**
```js
import { isResolved } from "./followUpStatus.js";
```
**Verify.** Trace a displayed label to its owner without an index-file maze.

<a id="j06"></a>
### J06 · Handle HTTP status and shape

**Meaning.** A completed fetch is not necessarily business success. Distinguish transport rejection, HTTP failure, invalid JSON, and wrong expected shape. Retain status or codes when screens need different recovery. An error message alone cannot reliably distinguish stale edits from a lost connection.

**Agent check.** Can the caller distinguish conflict from offline failure?

**Example 1.**
```js
if (!response.ok) {
  const error = new Error(payload?.error || "Request failed");
  error.status = response.status;
  throw error;
}
```
**Example 2.**
```js
if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
  throw new Error("Invalid response");
}
```
**Verify.** Check 409 JSON, 500 HTML, empty body, and network failure. Decode errors belong to this boundary too.

<a id="j07"></a>
### J07 · Make asynchronous order explicit

**Meaning.** Await a result needed by the next operation. Independent reads may run together; ordered writes should not be parallelized casually. Avoid asynchronous forEach when completion matters. An accepted save followed by a failed reload must not be reported as a rolled-back save.

**Agent check.** What must finish before success is announced?

**Example 1.**
```js
const saved = await saveNote(fields);
const latest = await loadCase(caseId);
```
**Example 2.**
```js
const [clinics, staff] = await Promise.all([loadClinics(), loadStaff()]);
```
**Verify.** Fail the second operation after successful save and inspect the feedback.

<a id="j08"></a>
### J08 · Use URL APIs for query state

**Meaning.** URLSearchParams handles escaping and optional values. Reloadable filters can belong in URLs; unsaved drafts should not. Interpret routes deliberately rather than accepting unrelated strings with a broad prefix. Preserve direct navigation and browser history contracts.

**Agent check.** Does reload restore the intended view?

**Example 1.**
```js
const query = new URLSearchParams({ clinic: String(clinicId), date });
const url = `/appointments?${query}`;
```
**Example 2.**
```js
const query = new URLSearchParams(location.search);
const date = query.get("date") ?? "today";
```
**Verify.** Try back/forward, direct URLs, and values requiring escaping.

<a id="j09"></a>
### J09 · Preserve time meanings

**Meaning.** An offset timestamp identifies an instant; date-only and clinic wall-clock values have different contracts. Do not parse all of them through Date and rely on the browser zone. Format instants in the intended zone and preserve inspectable raw source values where needed.

**Agent check.** Which timezone owns this value?

**Example 1.**
```js
const formatter = new Intl.DateTimeFormat("en-US", {
  timeZone: clinic.timezone, dateStyle: "medium", timeStyle: "short"
});
const label = formatter.format(new Date(event.created_at));
```
**Example 2.**
```js
const appointmentDate = "2026-11-10";
const [year, month, day] = appointmentDate.split("-");
```
**Verify.** Use a different browser zone and daylight-saving boundaries.

<a id="j10"></a>
### J10 · Separate formatting from decisions

**Meaning.** A formatter can label a status; it should not decide whether staff may confirm a visit. Unknown statuses should remain unknown rather than becoming success. Server rules stay authoritative even when the client provides helpful availability hints.

**Agent check.** Does presentation decide access or mutate records?

**Example 1.**
```js
const labels = { attention: "Needs attention", resolved: "Resolved" };
const label = labels[followUp.state] ?? "Unknown status";
```
**Example 2.**
```jsx
<p><strong>Status:</strong> {label}</p>;
```
**Verify.** Supply an unknown status in a boundary fixture and inspect the screen.

<a id="patterns"></a>
## Architecture: boundaries, mutations, and verification

Reading connection: Learning Patterns. Workflow and testing rules here are original project guidance, supplemented by Playwright documentation.

<a id="p01"></a>
### P01 · Share knowledge, not visual coincidence

**Meaning.** Similar forms can represent different decisions. Share stable input behavior or transport while preserving distinct save policies. A universal component with many modes can increase change burden. Compare actual call sites before accepting an extraction.

**Agent check.** Would a plausible requirement change affect both callers?

**Example 1.**
```jsx
<NoteInput value={note} onChange={setNote} />;
```
**Example 2.**
```jsx
<button type="submit">Record contact attempt</button>;
```
**Verify.** Change one workflow without requiring unrelated form edits.

<a id="p02"></a>
### P02 · Separate transport from screen policy

**Meaning.** Transport owns headers, serialization, and decoding. Screens own draft reset and navigation after acceptance. A transport helper should not silently close arbitrary editors or navigate because a response happens to contain a field. Keep those decisions visible at the caller.

**Agent check.** Can this request be reused without navigation?

**Example 1.**
```js
const result = await postJson(`/api/work/${caseId}`, fields);
```
**Example 2.**
```js
setNotice(result.message);
setNote("");
await reload();
```
**Verify.** Distinguish failed save from successful save followed by failed reload.

<a id="p03"></a>
### P03 · Keep client validation advisory

**Meaning.** Field feedback prevents wasted effort. The server must still enforce ownership, version, permissions, and business rules. Disabled buttons do not authorize requests. Client availability can reflect server facts without duplicating the entire backend policy.

**Agent check.** What happens when a client bypasses this control?

**Example 1.**
```jsx
<button type="submit" disabled={saving || note.trim().length < 3}>
  Record attempt
</button>;
```
**Example 2.**
```js
if (error.status === 409) {
  setError("This case changed. Refresh before trying again.");
}
```
**Verify.** Exercise both direct API rejection and browser recovery. Distinguish specific 409 reasons if the API exposes them.

<a id="p04"></a>
### P04 · Treat uncertain writes honestly

**Meaning.** A lost response does not tell us whether a write committed. Avoid automatic retries of non-idempotent mutations and false assurances that nothing saved. Retain the draft and reconcile current server state. Generate and reuse request keys only according to that endpoint's contract.

**Agent check.** Could retry record the action twice?

**Example 1.**
```js
const requestKey = crypto.randomUUID();
const fields = { body: reply, key: requestKey };
```
**Example 2.**
```jsx
<p role="alert">Could not confirm whether the reply was saved.
  Refresh the conversation before retrying.</p>;
```
**Verify.** Simulate commit then lost response and check duplicate handling with the backend. Do not create a new key for a retry of the same operation.

<a id="p05"></a>
### P05 · Attach resource identity to results

**Meaning.** Navigation can happen during a save. A result for case A must not clear case B's draft. Reads and mutations may need distinct identities so background polling does not suppress a valid save result. Current resource references must be maintained deliberately by the screen.

**Agent check.** Can an old action change the current resource's UI?

**Example 1.**
```js
const submittedCaseId = caseId;
const result = await saveCase(submittedCaseId, fields);
```
**Example 2.**
```js
if (currentCaseId.current === submittedCaseId) {
  setNotice(result.message);
}
```
**Verify.** Navigate during delayed save and polling; inspect records and visible state.

<a id="p06"></a>
### P06 · Prefer accepted outcomes for consequential actions

**Meaning.** Show confirmations and closures as final after server acceptance. Optimistic mutations need rollback and conflict contracts. Local expansion or selection can change immediately because it makes no durable business claim. Do not introduce optimistic behavior just to make a refactor feel faster.

**Agent check.** Is the screen asserting a fact the server has not accepted?

**Example 1.**
```js
const result = await recordOutcome(fields);
setNotice(result.message);
await reload();
```
**Example 2.**
```jsx
<button type="button" onClick={() => setExpanded(value => !value)}>
  Show details
</button>;
```
**Verify.** Reject the write and confirm no false resolved state remains.

<a id="p07"></a>
### P07 · Share state only when ownership requires it

**Meaning.** A few explicit props can be easier to trace than a global store. Context can carry a shared workspace but should not collect every form input. Provider scope and rerenders add costs. Identify all consumers and writers before moving state upward.

**Agent check.** Who needs this state and who may change it?

**Example 1.**
```jsx
<CaseList cases={cases} selectedId={selectedId} onSelect={setSelectedId} />;
```
**Example 2.**
```jsx
<WorkspaceContext.Provider value={workspace}>
  <Desk />
</WorkspaceContext.Provider>;
```
**Verify.** A draft edit must not alter the global workspace.

<a id="p08"></a>
### P08 · Keep dependencies proportionate

**Meaning.** This project uses React with esbuild and a Rails shell. Refactoring does not authorize Next.js, server components, a new router, or a state library. A dependency must remove a present burden and include setup/testing cost. Dynamic imports require compatible bundler output; do not prescribe them mechanically.

**Agent check.** What cannot be solved simply with installed tools?

**Example 1.**
```js
import Board from "./screens/Board";
```
**Example 2.**
```js
const screens = new Map([
  ["/front-desk", Board], ["/operations", Operations]
]);
```
**Verify.** Check direct URLs and production assets after routing/bundling changes.

<a id="p09"></a>
### P09 · Test the user contract

**Meaning.** Assert names, feedback, navigation, and persistence instead of wrapper divs and internal state. Stubbed browser tests demonstrate client handling of supplied data. Real integration proves the server supplies and accepts it. Keep these claims separate and retain important integration coverage.

**Agent check.** Which visible regression makes the assertion fail?

**Example 1.**
```js
await page.getByRole("textbox", { name: "Contact note" }).fill("Called; no answer.");
await page.getByRole("button", { name: "Record attempt" }).click();
```
**Example 2.**
```js
await expect(page.getByRole("status")).toContainText("Contact attempt recorded");
```
**Verify.** Run a stubbed failure check and a real save/reload check; label the evidence.

<a id="p10"></a>
### P10 · Force races deterministically

**Meaning.** Control response ordering rather than sleeping. Make old reads finish last and inspect recovery after failure. Check both draft retention and resource identity. UI stubs cannot establish mutation persistence; retain backend evidence for those claims.

**Agent check.** Can the test reliably force the failure order?

**Example 1.**
```js
let release;
const gate = new Promise(resolve => { release = resolve; });
```
**Example 2.**
```js
await page.route("**/api/board?clinic=1", async route => {
  await gate;
  await route.fulfill({ json: clinicOneFixture });
});
```
**Verify.** Register route, navigate A then B, release A, and assert B remains visible. Release gates in test cleanup too.

<a id="layout"></a>
## CSS: resilient desktop layout

Reading connection: Every Layout. These are original project applications, not reproductions of paid layout chapters.

<a id="l01"></a>
### L01 · Make box sizing predictable

**Meaning.** Padding and borders affect width. A consistent baseline makes controls and panels easier to size. Inspect intrinsic content sizes before adding compensating subtractions. Long content should reveal the layout constraint rather than trigger another arbitrary fixed width.

**Agent check.** Does padding unexpectedly widen this component?

**Example 1.**
```css
*, *::before, *::after { box-sizing: border-box; }
```
**Example 2.**
```css
.note-input { inline-size: 100%; padding: 0.75rem; }
```
**Verify.** Check long content and zoom at both supported desktop sizes.

<a id="l02"></a>
### L02 · Let parents own spacing

**Meaning.** Containers usually define space between children. Arbitrary child margins create last-child exceptions and awkward reuse. A layout class is useful for a recurring spatial relationship, but does not justify a new utility framework. Internal field spacing and external form spacing are distinct responsibilities.

**Agent check.** Can the component move without unwanted external margins?

**Example 1.**
```css
.form-fields { display: grid; gap: 1rem; }
```
**Example 2.**
```css
.field { display: grid; gap: 0.375rem; }
```
**Verify.** Reorder fields and check spacing remains coherent.

<a id="l03"></a>
### L03 · Allow action groups to wrap

**Meaning.** Controls must survive longer labels and text zoom. Flex wrapping expresses the relationship without guessing every label width. Keep primary/secondary meanings and DOM order clear. Desktop scope does not justify clipped buttons when a user increases text size.

**Agent check.** Are all actions reachable when labels expand?

**Example 1.**
```css
.actions { display: flex; flex-wrap: wrap; gap: 0.5rem; }
```
**Example 2.**
```css
.actions > button { max-inline-size: 100%; white-space: normal; }
```
**Verify.** Check at 200% browser zoom and with long-label fixtures.

<a id="l04"></a>
### L04 · Give prose a reading width

**Meaning.** Wide monitors do not require full-width paragraphs. Constrain explanatory text while letting operational tables use available space. Width choices should express the content's purpose. A universal narrow container can make a dense table much harder to use.

**Agent check.** Which content benefits from limited line length?

**Example 1.**
```css
.explanation { max-inline-size: 65ch; }
```
**Example 2.**
```css
.workspace { inline-size: 100%; padding: 1.25rem; }
```
**Verify.** Compare prose and table usability at 1366×768 and 1920×1080.

<a id="l05"></a>
### L05 · Inspect grid minimum sizes

**Meaning.** Intrinsic minimum sizes can force grid overflow. Give flexible tracks a zero minimum where appropriate and wrap long strings. Globally hiding overflow can conceal controls and focus outlines. Fix the child causing the constraint instead of repeatedly shrinking unrelated siblings.

**Agent check.** Which child establishes the unexpected minimum width?

**Example 1.**
```css
.desk-layout {
  display: grid;
  grid-template-columns: 16rem minmax(0, 1fr);
  gap: 1rem;
}
```
**Example 2.**
```css
.case-detail { min-inline-size: 0; overflow-wrap: anywhere; }
```
**Verify.** Supply an unbroken token and inspect the actual overflow region.

<a id="l06"></a>
### L06 · Use grids for repeated summaries

**Meaning.** Express the relationship between available width and useful card width. Fixed pixel columns can fail under zoom. Preserve reading order instead of reordering visually. Every summary must answer a useful question with server-backed data; a convenient grid is not a reason to add metrics.

**Agent check.** Does the densest supported arrangement still explain the data?

**Example 1.**
```css
.summaries {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 14rem), 1fr));
  gap: 1rem;
}
```
**Example 2.**
```jsx
<section className="summaries" aria-label="Appointment totals">
  {summaries.map(item => <Summary key={item.id} {...item} />)}
</section>;
```
**Verify.** Trace totals to records and check reading/tab order.

<a id="l07"></a>
### L07 · Keep overflow local and discoverable

**Meaning.** A wide table can have its own scroll region. Keep labels and controls understandable and make that region keyboard reachable where needed. Nested scrolling must not trap users or hide additional columns. Do not use overflow hidden merely to fix a screenshot.

**Agent check.** Can keyboard users inspect the last column?

**Example 1.**
```css
.table-region { overflow-x: auto; max-inline-size: 100%; }
```
**Example 2.**
```jsx
<div className="table-region" role="region" aria-label="Appointment table" tabIndex={0}>
  <AppointmentTable appointments={appointments} />
</div>;
```
**Verify.** Tab into the region, scroll, and inspect focus visibility.

<a id="l08"></a>
### L08 · Use meaningful shared style values

**Meaning.** Shared spacing and colors help related screens remain consistent. Tokens should describe recurring roles, not every conceivable future variation. Avoid hundreds of speculative variables. Contrast must be checked on actual foreground/background combinations, regardless of a color token's name.

**Agent check.** Is the value reused for the same visual purpose?

**Example 1.**
```css
:root { --space-field: 1rem; --color-error: #9b1c1c; }
```
**Example 2.**
```css
.field-error { color: var(--color-error); margin-block-start: 0.375rem; }
```
**Verify.** Inspect actual contrast, hover, disabled, and focus combinations.

<a id="l09"></a>
### L09 · Respect motion preferences

**Meaning.** Motion must not be necessary to understand success. Provide textual feedback and reduced-motion handling for introduced transitions. A blanket animation reset may break unrelated behavior; target real effects. Do not add decorative movement during a readability refactor.

**Agent check.** Is the meaning available without the transition?

**Example 1.**
```css
.notice { transition: background-color 150ms ease; }
```
**Example 2.**
```css
@media (prefers-reduced-motion: reduce) {
  .notice { transition: none; }
}
```
**Verify.** Emulate reduced motion and check the same outcome remains apparent.

<a id="l10"></a>
### L10 · Treat display checks as evidence

**Meaning.** Inspect 1366×768 and 1920×1080 with dense, empty, loading, error, and long-content states. A pleasant default screenshot is insufficient. Zoom and keyboard access remain required even with desktop-only scope. Do not grade missing mobile layouts as a defect.

**Agent check.** Which state could conceal the next action?

**Example 1.**
```js
await page.setViewportSize({ width: 1366, height: 768 });
await expect(page.getByRole("button", { name: "Record attempt" })).toBeVisible();
```
**Example 2.**
```js
await page.setViewportSize({ width: 1920, height: 1080 });
await page.screenshot({ path: "desk-wide.png", fullPage: true });
```
**Verify.** Review interactions as well as images; screenshots do not establish accessibility.

<a id="inclusive"></a>
## Inclusive interaction and functional copy

Reading connection: Inclusive Components and WAI. These are original applications, with browser checks required before claiming acceptance.

<a id="a01"></a>
### A01 · Start with native controls

**Meaning.** Buttons act; links navigate. Clickable divs require rebuilding semantics, focus, and keyboard activation. Native elements are a reliable starting point, not automatic proof of accessibility. Supply useful names and visible focus, and never nest interactive controls inside one another.

**Agent check.** Can this control be used without a pointer?

**Example 1.**
```jsx
<button type="button" onClick={refresh}>Refresh</button>;
```
**Example 2.**
```jsx
<a href={`/work/${followUp.id}`}>Open follow-up</a>;
```
**Verify.** Use Tab, Enter, and Space where appropriate; confirm one action occurs.

<a id="a02"></a>
### A02 · Associate labels and instructions

**Meaning.** Placeholders disappear and do not provide durable labels. Give each field a name and connect its instructions/errors. Reusable components need unique IDs across instances. Browser and server validation should give compatible guidance rather than competing messages.

**Agent check.** Can the name and description be found without visual proximity?

**Example 1.**
```jsx
const noteId = useId();
<label htmlFor={noteId}>Contact note</label>;
```
**Example 2.**
```jsx
<>
  <textarea id={noteId} aria-describedby={`${noteId}-hint`} />
  <p id={`${noteId}-hint`}>Describe the contact attempt.</p>
</>;
```
**Verify.** Inspect accessible name and description; submit invalid input with the keyboard.

<a id="a03"></a>
### A03 · Connect errors to recovery

**Meaning.** Errors should explain what to correct while preserving work. Mark fields invalid when actually invalid, not simply untouched. Move focus deliberately after failed submission when needed to find the problem. Do not replace a server conflict with a misleading local validation error.

**Agent check.** Can the user recover without retyping the draft?

**Example 1.**
```jsx
<textarea aria-label="Contact note" aria-invalid={Boolean(noteError)}
  aria-describedby={noteError ? "note-error" : undefined} value={note}
  onChange={event => setNote(event.target.value)} />;
```
**Example 2.**
```jsx
noteError && <p id="note-error">{noteError}</p>;
```
**Verify.** Reject, preserve, correct, and resubmit the same draft. Use unique IDs if rendering multiple forms.

<a id="a04"></a>
### A04 · Announce feedback without stealing focus

**Meaning.** Routine success should be discoverable without moving focus away from the task. A stable status region can announce updates. Urgent errors deserve distinct treatment; every polling tick should not be an alert. Avoid removing feedback before users have time to read it.

**Agent check.** Which updates need an announcement?

**Example 1.**
```jsx
<p role="status" aria-live="polite">{notice}</p>;
```
**Example 2.**
```jsx
error && <p role="alert">{error}</p>;
```
**Verify.** Save with keyboard focus in the form; inspect announcements and retained focus.

<a id="a05"></a>
### A05 · Preserve table relationships

**Meaning.** Operational records often warrant a real table with caption and headers. Visually aligned divs can lose row/column relationships. Expose active sort state and avoid making every cell a tab stop. A table is for relational data, not general page positioning.

**Agent check.** Can users determine which header describes a value?

**Example 1.**
```jsx
<table><caption>Appointments</caption><thead><tr>
  <th scope="col">Patient</th><th scope="col">Status</th>
</tr></thead><tbody>{rows}</tbody></table>;
```
**Example 2.**
```jsx
<th scope="col" aria-sort="ascending">
  <button type="button" onClick={toggleSort}>Patient</button>
</th>;
```
**Verify.** Inspect the accessibility tree and, when available, screen-reader table navigation.

<a id="a06"></a>
### A06 · Prefer simple disclosure when sufficient

**Meaning.** A short explanation may only need native details/summary. Tabs and menus add keyboard and focus contracts. Choose them for the interaction, not visual sophistication. Ordinary route links should not receive tab roles unless the complete tab interaction is actually implemented.

**Agent check.** What interaction does the user need?

**Example 1.**
```jsx
<details><summary>Why does this need follow-up?</summary>
  <p>{reason}</p>
</details>;
```
**Example 2.**
```jsx
<nav aria-label="Workspace">
  <a href="/appointments">Appointments</a>
  <a href="/front-desk">Follow-up</a>
</nav>;
```
**Verify.** Expand by keyboard and verify hidden content is not unexpectedly focusable.

<a id="a07"></a>
### A07 · Make focus part of the workflow

**Meaning.** If an action removes its trigger, provide a meaningful next focus destination. Dialogs require initial focus, exit behavior, and return focus. These examples only illustrate return-focus ownership, not a complete modal. Use an inline editor when a modal adds no useful decision boundary.

**Agent check.** Where does focus go after save or cancellation?

**Example 1.**
```jsx
const triggerRef = useRef(null);
<button ref={triggerRef} type="button" onClick={openEditor}>Edit note</button>;
```
**Example 2.**
```js
function finishClosingEditor() {
  setOpen(false);
  triggerRef.current?.focus();
}
```
**Verify.** Test cancellation, Escape, save, and trigger removal; handle missing triggers with a deliberate fallback.

<a id="a08"></a>
### A08 · Expose toggle state

**Meaning.** Toggle state must be available beyond color. Native checkboxes or aria-pressed buttons can express the contract. Keep an aria-pressed button's label stable so its state communicates the change. A filter is local presentation state, not a persisted case update.

**Agent check.** Can on/off be distinguished without color?

**Example 1.**
```jsx
<button type="button" aria-pressed={onlyMine}
  onClick={() => setOnlyMine(value => !value)}>Only my cases</button>;
```
**Example 2.**
```jsx
<label><input type="checkbox" checked={onlyMine}
  onChange={event => setOnlyMine(event.target.checked)} />Only my cases</label>;
```
**Verify.** Use the keyboard and inspect announced state before and after activation.

<a id="a09"></a>
### A09 · Write copy for the next action

**Meaning.** Titles and messages should help people work. Distinguish empty success from failed loading and accepted saves from failed refreshes. Avoid promotional text, generic celebration, and raw internal exceptions. Every claim must match the actual branch and server outcome.

**Agent check.** What can the user do after reading this?

**Example 1.**
```jsx
<p>No follow-up cases match these filters.</p>;
```
**Example 2.**
```jsx
<p role="alert">The note was saved, but the case could not be refreshed.
  Reload to see its current state.</p>;
```
**Verify.** Review every new string against the real success/failure path.

<a id="a10"></a>
### A10 · Separate accessibility evidence

**Meaning.** Automated checks, keyboard use, zoom, and assistive technology establish different things. Passing a DOM assertion is not screen-reader acceptance. Record browsers and interactions actually exercised. Missing evidence is a reported gap, not an invented pass or a reason to ignore a known defect.

**Agent check.** What claim does this check establish?

**Example 1.**
```js
await page.getByRole("button", { name: "Refresh" }).focus();
await expect(page.getByRole("button", { name: "Refresh" })).toBeFocused();
```
**Example 2.**
```css
:focus-visible { outline: 3px solid #174ea6; outline-offset: 3px; }
```
**Verify.** Check focus visibility, keyboard flow, zoom, and reduced motion. Label unperformed assistive-technology checks.

<a id="handoff"></a>
## Joint handoff

Report changed behavior, topic IDs, former comprehension burden, new state/rule owners, actual checks, and evidence gaps. For cross-boundary work include the Rails endpoint, permission owner, durable writes, response contract, and client recovery. Use the [frontend rubric](Frontend-Code-Quality-Rubric.md) for client quality and the [existing rubric](apex-human-code-quality-rubric-2026-11-06.md) for backend/application review. Never average away a failed boundary. Start a coordinated effort with the [combined refactor prompt](Full-App-Refactor-Prompt.md).

## Documentation validation record

On 2026-11-10, all 50 topic anchors and 100 example blocks were counted, local document/anchor links were checked, and every JavaScript, JSX, and CSS example was parsed with the project's installed esbuild. This establishes syntax only. Fragments were not executed as complete components or browser tests. No application behavior, assistive-technology acceptance, or future agent compliance is claimed by this document check.
