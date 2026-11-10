# Writing Ruby and Rails for humans

Revised 2026-11-10 using the supplied editions. This guide uses the books for design and readability and the Rails 8.1 documentation for framework behavior. Each entry identifies its source and separates it from the project application. Examples are original.

<a id="start"></a>
## Start here

1. Pick a real entry point and a case the change must preserve. Trace the request or job to the rule owner, writes and visible result.
2. Find the decision in the [task index](#router). Read its cited passage when you need the author's rationale.
3. Compare the proposed call site with the original. Say what a reader no longer has to infer or look up. If the only gain is fewer lines, keep looking.
4. Verify the behavior at its boundary. Record source evidence and executed checks separately. Review using the [Ruby/Rails rubric](apex-human-code-quality-rubric-2026-11-06.md).

<a id="sources"></a>
## Books and reading coverage

This guide uses readable chapters and excerpts selected for their relevance to the way people understand and change Ruby code. Goodreads figures are indexed snapshots from the linked listings and can change. They help select books. The cited passages support the rules.

| Book | Reader ratings | Text used |
| --- | --- | --- |
| *99 Bottles of OOP*, second edition, Sandi Metz, Katrina Owen and TJ Stankus | [4.55/5 from 676 ratings on the second-edition listing](https://www.goodreads.com/book/show/54500642-99-bottles-of-oop). Goodreads aggregates this work across editions. | [Author's Ruby sample v2.2.0](https://sandimetz.com/99bottles-sample-ruby). Chapter 1 in full, §§2.1–2.3 and selected material from chapters 8 and 9. Supplied JavaScript v2.0.0 PDF (297 PDF pages, 2020), §§2.9–2.10, 3.6, 3.7.3, 4.4, 5.1.4, 6.2 and 6.6. |
| *Practical Object-Oriented Design*, Sandi Metz | [4.50/5 from 68 paperback ratings and 4.58/5 from 88 Kindle ratings for the second edition](https://www.goodreads.com/work/editions/19059453-practical-object-oriented-design-in-ruby). | [Second-edition publisher sample, chapter 3 in full](https://www.informit.com/content/images/9780134456478/samplepages/9780134456478_Sample.pdf#page=24), printed pp. 37–59. Supplied first edition, *Practical Object-Oriented Design in Ruby* (272 PDF pages, second printing, April 2013), selected passages from chapters 2, 4, 8 and 9. |
| *Eloquent Ruby*, first edition, Russ Olsen | [4.35/5 from 1,305 ratings on the first-edition listing](https://www.goodreads.com/en/book/show/9364729-eloquent-ruby). Goodreads aggregates the work across editions. | [Publisher sample, chapters 6 and 8 in full](https://www.informit.com/content/images/9780321584106/samplepages/0321584104.pdf), printed pp. 65–71 and 85–96. Supplied first edition (442 PDF pages, first printing, February 2011), selected passages from chapters 2, 3, 10 and 18. |

The supplied books predate this project's Rails 8.1 release. Their examples explain why a design choice helps a reader. Use current Ruby and Rails syntax for the implementation. When an example depends on request parameters, a database relation, a callback or a lock, check the corresponding Rails documentation and the version in `appointment_app/Gemfile.lock`. Treat the JavaScript edition of *99 Bottles* as a source for the design reasoning and use the Ruby sample or original Ruby examples for syntax.

**Reading labels.** *Book* paraphrases the cited passage. *Framework* describes documented Rails behavior. *Apply here* is the project interpretation. Code blocks are original examples, with Rails fragments identified where they assume app classes or fixtures. References to supplied PDFs identify both printed and viewer page numbers. The coverage table lists the portions consulted for the guide.

<a id="router"></a>
## Find guidance by task

| If the reader needs to… | Start here |
| --- | --- |
| Understand why a branch exists | [B1 Show the cases](#b1), [B2 Delay speculative abstraction](#b2) |
| Choose a name, input or value shape | [B6 Name the inputs](#b6), [B8 Distinguish labels and text](#b8), [B9 Name the shared concept](#b9) |
| Choose a guard, a default or a collection operation | [B13 Make conditions easy to scan](#b13), [B14 Use the operation that states the result](#b14), [B15 Give omitted arguments a meaning](#b15) |
| Decide where a collaborator or integration belongs | [B4 Make the dependency small](#b4), [B5 Isolate a changing interface](#b5), [B7 Depend on a useful behavior](#b7), [B12 Ask for the outcome](#b12) |
| Decide where a rule belongs or whether to add a class | [B16 Give domain facts an owner](#b16), [B17 Limit what a caller knows](#b17), [B18 Choose a relationship](#b18) |
| Read a Rails action from route to result | [R1 Keep the request legible](#r1), [R2 Validate request shape and record scope](#r2), [B10 Keep each method at one level](#b10) |
| Evaluate a block wrapper or around callback | [B11 Name the guarantee](#b11), [R3 Show what commits](#state-changes) |
| Tell what survives a failure, retry or competing write | [R3 Show what commits](#state-changes), [R4 Keep external effects separate](#r4), [R6 Recheck under the relevant lock](#r6) |
| Check a refactor or assess a test | [B3 Change structure under a check](#b3), [B19 Verify the role played by a test double](#b19), [R5 Test at the boundary](#behavior-tests) |
| Apply these ideas to an end-to-end change | [Worked review of a staff action](#worked-review) |
| Review the resulting change | [Ruby/Rails rubric](apex-human-code-quality-rubric-2026-11-06.md#focused-review) |

<a id="b1"></a>
## B1. Show the business cases

**Book.** In the compact verse example, a reader must reconstruct the domain by reading conditions embedded in strings. The straightforward implementation exposes the cases even though it repeats some text. [*99 Bottles of OOP*, §§1.1.1 and 1.1.4](https://sandimetz.com/99bottles-sample-ruby)

**Apply here.** A handler that can accept, reject or require review should make those outcomes apparent. A short expression that combines three business decisions with formatting asks the next reader to reverse engineer the rule.

Original Ruby example.

```ruby
def outcome_label(outcome)
  case outcome
  when :accepted then "Accepted"
  when :rejected then "Rejected"
  when :needs_review then "Needs review"
  else
    raise ArgumentError, "Unknown outcome: #{outcome.inspect}"
  end
end
```

**Check.** Name the valid cases from the code. For a real response, also trace the treatment of an unknown value. Preserve the existing contract before changing that branch.

<a id="b2"></a>
<a id="extract-object"></a>
## B2. Extract when the common rule is understood

**Book.** The alternative verse implementations show the cost of guessing at future variation and of factoring pieces at the wrong level. Shared code adds a jump. It pays for that jump when the change it centralizes is worth the reading cost. [*99 Bottles of OOP*, §§1.1.2–1.1.3 and 1.3](https://sandimetz.com/99bottles-sample-ruby)

**Apply here.** Similar staff and patient forms can require different permissions or failure handling. Ask which future edit should affect both. Share that rule if it already exists. A new dispatcher with two modes only helps if the two actions really share a contract.

**Check.** Compare one proposed use before and after. State what knowledge moved out of the caller and where it lives now. If a change to one action would still require inspecting both modes, keep the actions explicit.

<a id="b3"></a>
## B3. Use behavior to hold a refactor steady

**Book.** The sample builds behavior through a failing check, a passing implementation and a structural improvement. The chapter 9 opening adds that tests can tell future readers how the domain works. In §2.10, comparing the output of two cooperating methods can let the same defect pass on both sides of the assertion. Metz distinguishes internal queries from commands with effects another part of the application needs. [*99 Bottles of OOP*, §§2.1–2.2 and chapter 9 opening](https://sandimetz.com/99bottles-sample-ruby) · Supplied JavaScript v2.0.0, §§2.9–2.10, printed pp. 44–46 (PDF pp. 58–60) · *Practical Object-Oriented Design in Ruby*, first edition, chapter 9, “Testing Outgoing Messages,” printed pp. 215–216 (PDF pp. 240–241).

**Apply here.** When moving reminder eligibility, name a specific allowed and excluded appointment. Set the expected outcomes independently of the rule under test. A call count for an internal eligibility query usually says little about which appointments qualify. A recorded delivery, required job enqueue or absence of a duplicate can be a meaningful effect when it is part of the caller's contract.

**Check.** Identify what would make the check fail. Compare the same contract before and after a structural change. Follow the repository's test policy and record any check you could not run.

<a id="b4"></a>
<a id="rule-owner"></a>
## B4. Give the collaborator the job and only the knowledge it needs

**Book.** The gear example counts knowing another class, the message, its arguments and their order as separate dependencies. Supplying the collaborator lets the calculation depend on its needed behavior without knowing how the collaborator is assembled. [*Practical Object-Oriented Design*, §§3.1.1 and 3.2.1](https://www.informit.com/content/images/9780134456478/samplepages/9780134456478_Sample.pdf#page=26)

**Apply here.** If an operation needs a recipient and a clock, ask why it receives a coordinator, clinic, appointment and session. Give it the information necessary for its own rule. Put object construction where the concrete choice is understood. Direct calls to stable Rails models can stay direct.

Original Ruby fragment. The caller supplies the already selected recipient and configured delivery collaborator. The example only checks the deadline.

```ruby
def deliver_due_reminder(reminder:, recipient:, delivery:, now:)
  return :not_due if reminder.due_at > now

  delivery.deliver(recipient: recipient, message: reminder.message)
end
```

**Check.** Follow the real call. Could a reader identify the operation's necessary collaborators from its inputs? Does the recipient decision have one authoritative owner?

<a id="b5"></a>
## B5. Contain a changing external contract

**Book.** Metz shows how to isolate vulnerable external calls and how a wrapper can confine an interface whose argument order the application cannot control. She distinguishes such calls from simple external sends that are already easy to read. [*Practical Object-Oriented Design*, §3.2.2, vulnerable messages](https://www.informit.com/content/images/9780134456478/samplepages/9780134456478_Sample.pdf#page=33) · [§3.2.3, wrapping an external interface](https://www.informit.com/content/images/9780134456478/samplepages/9780134456478_Sample.pdf#page=39)

**Apply here.** Keep PMS field names, type conversion and read-only connection details at the actual PMS boundary. Preserve raw values where the assessment needs them. If a caller can use an Active Record association directly, a wrapper that only rebrands that association introduces another place to look.

**Check.** Imagine one concrete provider field or API change. Which code changes and why? A useful adapter keeps that change at the boundary and gives callers a clearer contract.

<a id="b6"></a>
## B6. Put intent and units in the inputs

**Book.** Metz shows how keyword arguments free callers from remembering positions. Olsen makes a parameter clearer by naming the unit it counts. [*Practical Object-Oriented Design*, §3.2.3](https://www.informit.com/content/images/9780134456478/samplepages/9780134456478_Sample.pdf#page=35), [*Eloquent Ruby*, chapter 8, “Required Ceremony Versus Programmer-Driven Clarity,” p. 92](https://www.informit.com/content/images/9780321584106/samplepages/0321584104.pdf#page=46)

**Apply here.** A pair of times or booleans invites swapped arguments. Use keywords when their roles are ambiguous. A single obvious argument can remain positional. If a value depends on timezone or unit, show that in the name or the value type.

Original Ruby example.

```ruby
def due_for_review?(due_at:, now:)
  due_at <= now
end
```

**Check.** Read the call without opening its definition. Can you tell which time is the deadline, which is the observation time and whether equality is due?

<a id="b7"></a>
## B7. Require the behavior the caller uses

**Book.** Olsen's file and string examples illustrate that objects with different implementations can serve a caller through the same useful method. Metz asks which end of a dependency is more likely to change. [*Eloquent Ruby*, chapter 8, “In the Wild,” pp. 94–96](https://www.informit.com/content/images/9780321584106/samplepages/0321584104.pdf), [*Practical Object-Oriented Design*, §3.3.2](https://www.informit.com/content/images/9780134456478/samplepages/9780134456478_Sample.pdf#page=42)

**Apply here.** For a genuine alternate source, define what a read returns and how it reports a failure. Leave interface selection at the place that knows which implementation to use. A nominal class check by itself doesn't validate a row, and an abstraction for a single stable collaborator may add work.

**Check.** Verify the same contract against a substitute and the relevant real adapter. Keep any stub result distinct from real integration evidence.

<a id="b8"></a>
## B8. Distinguish labels and text at boundaries

**Book.** Olsen separates symbols used as identifiers from strings used as text, and shows why a plain hash indexed with the wrong kind of key silently returns the wrong result. [*Eloquent Ruby*, chapter 6, “Staying Out of Trouble,” p. 70](https://www.informit.com/articles/article.aspx?p=1681756&seqNum=5)

**Apply here.** Define the key and value types at the JSON and PMS boundaries. Normalize only where the consumer has a reason to expect a different form. Keep a record as a record when callers need its behavior. Keep display text distinct from an internal outcome.

Original Ruby fragment for a response whose contract uses a string key.

```ruby
def notice_from_response(payload)
  payload.fetch("notice")
end
```

**Check.** Trace one valid value, one missing field and one blank value. Decide which can use a default and which signals an unexpected response.

<a id="b9"></a>
## B9. Find the shared concept in a concrete difference

**Book.** The authors compare nearby cases and work through their smallest differences. When a remaining difference reveals a useful idea, they name it in the vocabulary of the problem. *99 Bottles of OOP*, second edition, supplied JavaScript v2.0.0, §§3.6 and 3.7.3, printed pp. 59–60 and 64–65 (PDF pp. 73–74 and 78–79).

**Apply here.** Compare real reminder rules before creating a general policy. Initial and backup messages may share the requirement for a usable destination while having distinct due times. If a requirement changes which destinations qualify, give the shared decision a domain name. Keep independent schedule rules visible. Each structural step should preserve the affected behavior before you make a policy change.

**Check.** Show two concrete cases and the one difference the extraction resolves. Name a case that would expose a false equivalence, such as an eligible destination whose reminder is still too early.

<a id="b10"></a>
## B10. Keep each method at one level of explanation

**Book.** Olsen splits a working compression routine into methods with a single job, a consistent level of detail and names that explain their purpose. *Eloquent Ruby*, first edition, chapter 10, “Composing Methods for Humans,” printed pp. 121–122 (PDF pp. 149–150).

**Apply here.** A request action should let the reader follow request scope, the operation and the response without reconstructing the storage format for a cached appointment. Put storage details with the code that reads or writes that representation. Keep decisions about authorization and commit order discoverable at the boundary where they matter.

**Check.** Read the entry point without jumping into each method. You should be able to describe the order and what each step guarantees. If an extraction only renames a trivial call and gives the reader another file to visit, it has little value.

<a id="b11"></a>
## B11. Name the guarantee around a block

**Book.** Olsen shows how an around method can centralize preparation and cleanup, return the block's result and handle failure consistently. The name should explain the operation in the caller's terms. *Eloquent Ruby*, first edition, chapter 18, printed pp. 224, 226 and 228 (PDF pp. 252, 254 and 256).

**Apply here.** Keep a wrapper when it provides a genuine guarantee such as holding a lock through an operation. Read its name as a caller. A database helper that also decides whether to import source data or render a response makes those decisions harder to see. Where refresh and staff action have separate durability requirements, keep both boundaries apparent in the workflow. The book explains the block pattern. Rails and the assessment contract determine commit behavior.

Original Ruby fragment. `File.open` owns the file's lifetime. The caller describes the work and receives its result.

```ruby
bytes_written = File.open(report_path, "w") do |file|
  file.write(report_text)
end
```

The file closes if the block raises. For Appointment Flow's database locks, verify the relevant connection and transaction guarantees separately.

**Check.** Name the setup, result, cleanup and error behavior. Trace what commits separately from what the block returns.

<a id="b12"></a>
## B12. Ask the rule owner for the outcome

**Book.** Metz contrasts telling a collaborator each preparation step with asking it for the prepared result. The caller stops knowing which steps the collaborator uses and has fewer methods to depend on. *Practical Object-Oriented Design in Ruby*, first edition, chapter 4, “Asking for ‘What’ Instead of Telling ‘How’,” printed pp. 69–72 (PDF pp. 94–97).

**Apply here.** A reminder sender should be able to ask for the eligible recipient without knowing how contact preferences and guardian rules are checked. The recipient rule needs the facts it consumes. Passing a whole coordinator to the rule makes the reader trace a wider set of possible callbacks. Keep transaction and request ordering with the caller that genuinely owns them.

Original Ruby fragment. The selector owns the recipient decision, and the caller still handles the outcome.

```ruby
recipient = recipient_policy.eligible_recipient_for(appointment)
return :no_eligible_recipient unless recipient

delivery.deliver(recipient: recipient, message: message)
```

**Check.** Change a recipient rule in your head. Which code would need to change, and would a caller still understand why it receives no recipient?

<a id="b13"></a>
## B13. Make conditions easy to scan

**Book.** Olsen uses Ruby's modifier form for a single action under a simple condition. He also points out that zero is true in a Ruby condition. *Eloquent Ruby*, first edition, chapter 2, printed pp. 19–20 and 23 (PDF pp. 47–48 and 51).

**Apply here.** Use a short guard when a reader can understand the exit in one pass. Keep a block when a branch has several meaningful steps. Name a compound predicate only when its name explains a domain concept. Check a value with the operation that matches its meaning. An appointment count of zero is different from a missing value.

Original Ruby fragments for two independent cases.

```ruby
return :not_due if appointment.starts_at > reminder_cutoff
```

```ruby
if pending_count.zero?
  "No follow-ups due"
else
  "#{pending_count} follow-ups due"
end
```

**Check.** Read the normal path and each early exit. For a time condition, include the exact threshold in the check. For an input, account for missing values and valid zeroes separately.

<a id="b14"></a>
## B14. Use a collection operation that states the result

**Book.** Olsen replaces a manual search and index counter with `find_index` and uses `map` for a transformation. His sorting example distinguishes returning a new collection from changing a shared one. *Eloquent Ruby*, first edition, chapter 3, printed pp. 34–37 (PDF pp. 62–65).

**Apply here.** On a loaded Ruby collection, use the operation that tells the reader whether you search, transform, group or change it. On an Active Record relation, keep database filtering and ordering in the query when that expresses the same contract. Ruby enumeration may load rows the caller never needed. Use `each` when the purpose is performing work for every element. Check mutation and failure behavior against the actual method contract. A bang has different meanings on different APIs. [Rails 8.1 Query Interface, Filtering Records and Ordering Records](https://guides.rubyonrails.org/v8.1/active_record_querying.html#filtering-records)

Original fragments. The first operates on an already loaded array. The second expresses a database query on an illustrative association.

```ruby
ordered_appointments = appointments.sort_by(&:starts_at)
appointment_ids = ordered_appointments.map(&:id)
```

```ruby
scheduled_appointments = clinic.appointments.where(status: "scheduled").order(:starts_at)
```

**Check.** Explain where filtering and sorting run, which records are loaded, and whether callers rely on the original collection order. Preserve a required tie-breaker when changing a report's sort.

<a id="b15"></a>
## B15. Give an omitted argument a meaning

**Book.** The authors use an explicit default to keep an existing call working during a refactor. Once both callers pass the number, they remove that temporary default. *99 Bottles of OOP*, second edition, supplied JavaScript v2.0.0, §4.4, printed pp. 83–86 (PDF pp. 97–100).

**Apply here.** An optional argument should communicate a valid, stable choice. Require clinic scope for a scoped operation. Pass the observation time when the caller needs multiple decisions to share the same instant. Treat a default added during a migration as temporary when the final call sites can all supply the input.

Original Ruby fragments. The first requires scope. The second is an illustrative display preference with an intentional default.

```ruby
def scheduled_for(clinic:)
  clinic.appointments.where(status: "scheduled")
end
```

```ruby
def clinic_label(clinic, include_code: false)
  return clinic.name unless include_code

  "#{clinic.name} (#{clinic.code})"
end
```

**Check.** Compare omission, an explicit value and `nil` when it can reach the boundary. Ruby keyword defaults apply to omitted arguments. Inspect how the caller would read the choice after a migration.

<a id="b16"></a>
## B16. Give domain facts an owner before formatting them

**Book.** A string shortcut produces the expected display for a new case while leaving its underlying quantity and container behavior wrong. The authors implement those domain concepts directly so other callers receive correct answers. *99 Bottles of OOP*, second edition, supplied JavaScript v2.0.0, §6.6, printed pp. 175–176 (PDF pp. 189–190).

**Apply here.** An overdue follow-up label should describe an overdue decision already made by the rule owner. A serializer formats the decision for its audience. If a report and an action depend on the same fact, a change in its definition should have an identifiable place to go. Use an explicit domain name when the rule and a convenient formatted label differ.

Original Ruby fragments for a list of open follow-ups. The presentation step consumes an already evaluated fact.

```ruby
overdue = follow_up.overdue_at?(now)
```

```ruby
payload = { id: follow_up.id, overdue: overdue, label: overdue ? "Overdue" : "Open" }
```

**Check.** Locate the decision and its consumers. Verify a boundary case against the rule and verify that the response expresses the same outcome.

<a id="b17"></a>
## B17. Limit the representation a caller needs to know

**Book.** Metz shows how a method can give a changing value one place to be defined. She also warns that delegation can hide the visible chain of calls while leaving its coupling intact. *Practical Object-Oriented Design in Ruby*, first edition, chapter 2, printed pp. 24–25 (PDF pp. 49–50), and chapter 4, printed p. 82 (PDF p. 107). The *99 Bottles* authors show a related dependency when several callers interpret the same raw number. *99 Bottles of OOP*, second edition, supplied JavaScript v2.0.0, §5.1.4, printed p. 116 (PDF p. 130).

**Apply here.** A formatter can read an ordinary model attribute directly. A decision about whom to contact should consume a meaningful result from the rule owner. Look for callers that extract fields from several nested objects and independently rebuild the same rule. Move the decision when that removes knowledge from those callers. A new method that forwards a chain unchanged may only relocate the problem.

**Check.** Imagine changing how contact permission is stored. Identify which objects need to know the new shape and why. Follow dependencies rather than counting dots. A chain of query scopes can still be clear when each operation works on the same relation.

<a id="b18"></a>
## B18. Choose a relationship that fits the change

**Book.** Metz weighs specialization, shared roles and assembled parts against their different costs. Composition can make individual parts easy to change while making their combined behavior harder to follow. *Practical Object-Oriented Design in Ruby*, first edition, chapter 8, “Choosing Relationships,” printed pp. 188–190 (PDF pp. 213–215).

**Book.** The *99 Bottles* example removes temporary forwarding methods after the extracted object takes over. Repeated conditionals still exist at that point and are treated as a separate decision. *99 Bottles of OOP*, second edition, supplied JavaScript v2.0.0, §6.2, printed pp. 146–148 (PDF pp. 160–162).

**Apply here.** Keep a small branch with its rule when the cases are local and easy to explain. Consider a collaborator when an independently changing decision has a clear result. Consider a role when multiple implementations already need to satisfy the same contract. Keep construction where the reader can see which concrete collaborators run. A new outcome should require changes to the business cases it actually affects.

| What you see | What to compare at the call site |
| --- | --- |
| One clear branch with a few known outcomes | Keep the direct case unless the change reveals a repeated decision. |
| The same variant check repeated across several decisions | Compare a single selection point with keeping the decision explicit in each caller. Look for a contract all variants can honor. |
| A workflow made from independently changing parts | Name the result each collaborator supplies and keep their execution order visible. |
| A helper that forwards to the original coordinator | Trace the actual owner. If the helper adds no contract or behavior, remove the extra hop. |

**Check.** Trace one ordinary case and the variation that motivated the change. Name which calls disappear and where a developer would make the next similar change.

<a id="b19"></a>
## B19. Check that a test double plays the same role

**Book.** Metz shows a passing test whose double and caller still use a method the real collaborator has replaced. She applies a shared role check to the real object and the double. *Practical Object-Oriented Design in Ruby*, first edition, chapter 9, “Using Role Tests to Validate Doubles,” printed pp. 224–226 (PDF pp. 249–251).

**Apply here.** A fake PMS reader can prove how an importer responds to a supplied row. The actual reader determines key names, date and time representations and how a missing row is reported. When a refactor touches that boundary, exercise the relevant expectation against both. A method-name assertion alone is too weak when correctness depends on the returned shape or failure behavior.

**Check.** Pick a plausible contract change, such as a missing source record returning `nil` where a fake returns an empty hash. Identify the test that would catch the mismatch. Use the smallest check that establishes the claim, and label evidence from fake and real collaborators separately.

<a id="r1"></a>
## R1. Make the Rails entry point legible

**Framework.** Rails routes an incoming request to a controller action. The action processes the request and produces its response. Controller callbacks can run before, after or around an action. [Rails 8.1 Action Controller Overview, §§1–2 and 7](https://guides.rubyonrails.org/v8.1/action_controller_overview.html#introduction)

**Apply here.** Start at the route and action. Make it possible to see which clinic or record is selected, which rule decides the result and how that result reaches the caller. Name a shared callback for the exact check it performs. Keep an action readable through ordinary Rails operations where they express the same behavior.

**Check.** In an action using `Database.open`, identify what the wrapper actually does and which of its guarantees the path uses. Consider the existing Rails connection and transaction APIs. Remove the wrapper from that path only after verifying its database roles, transaction order and callers still behave correctly.

<a id="r2"></a>
## R2. Keep request shape and access separate

**Framework.** Strong parameters control which request fields may be used for mass assignment. They do not decide which records the requester is allowed to change. [Rails 8.1 Action Controller Overview, §4](https://guides.rubyonrails.org/v8.1/action_controller_overview.html#strong-parameters)

**Apply here.** Keep the permitted fields visible and scope the target record using the existing clinic or token rules. Do that before work that changes app state. Recheck mutable facts at the write boundary if they can change after lookup. Preserve the assessment's existing access design.

Original Rails fragment for an illustrative association and validated attribute.

```ruby
def update
  note = current_clinic.notes.find(params[:id])
  note.update!(params.expect(note: [:body]))
  render json: { id: note.id, body: note.body }
end
```

**Check.** Send a valid field to an out-of-scope record and verify that it remains unchanged. Also check what the caller sees on rejected input. The example assumes the application already handles relevant exceptions.

<a id="r3"></a>
<a id="state-changes"></a>
## R3. Show what commits together

**Framework.** An Active Record transaction applies to a database connection. An exception escaping the transaction block normally causes rollback and propagates. Rescuing it inside the block can allow a commit. `ActiveRecord::Rollback` is handled differently. Nested transactions normally join the parent, while a savepoint still depends on the outer transaction's commit. [Rails 8.1 Active Record Transactions, “Exception handling and rolling back” and “Nested transactions”](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Transactions/ClassMethods.html)

**Apply here.** Keep the transaction boundary visible where it owns the related writes. A rejected action returned as an ordinary result can allow prior writes in the block to commit. Replacing that return with an exception can change what persists. Preserve the deliberate difference in Appointment Flow between a source import that survives later rejection and work that must roll back together.

Original Rails fragment. Both writes use the application connection.

```ruby
ApplicationRecord.transaction do
  task.update!(completed_at: now)
  task.events.create!(kind: "completed", occurred_at: now)
end
```

**Check.** For each changed branch, predict stored records after success, normal rejection and an exception. Verify the app database state and the returned response. Preserve necessary locks and their order.

<a id="r4"></a>
## R4. Separate the commit from external effects

**Framework.** A transaction covers one database connection. Rails provides commit callbacks that run after the database commits. An outside effect performed from a commit callback cannot be rolled back by the already committed transaction. [Rails 8.1 Active Record Transactions, “Transactions are not distributed across database connections” and “Callbacks”](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Transactions/ClassMethods.html)

**Apply here.** The PMS reader uses SELECT. App writes stay on the app database. Trace outbound reminder work to its existing recorded state and repeat protection. If a job is re-run after an interrupted attempt, distinguish another attempt from another delivery. Do not infer a need for a new worker or storage layer until you can describe the missing guarantee.

**Check.** Write down what happens when the local write fails, when external work fails after commit and when the same work runs twice. Check only the cases the change touches. Use the runtime boundary for guarantees that depend on real persistence or delivery.

<a id="r5"></a>
<a id="behavior-tests"></a>
## R5. Test the boundary that owns the promise

**Framework.** Rails integration tests exercise interactions among app parts. System tests run through a browser and cost more to maintain. [Rails 8.1 Testing Guide, §§6 and 7.1](https://guides.rubyonrails.org/v8.1/testing.html#integration-testing)

**Apply here.** Use a focused rule check for a pure decision and a request or database check for authorization, persistence or rollback. A browser check is useful for a user-visible result. A fixture with a meaningful name helps the reader predict the outcome before reading the assertions.

**Check.** Match each claim to evidence. A request result can prove the response for that test. A state assertion can prove its corresponding writes. A visual walkthrough can prove what was observed in that run. A developer's ability to trace the code is a separate assessment.

<a id="r6"></a>
## R6. Recheck mutable facts under the relevant lock

**Framework.** Active Record's `with_lock` runs the block in a transaction and reloads the record under a row lock before yielding. The lock protects the rows it covers. The enclosing transaction still governs when the write commits. [Rails 8.1 Pessimistic Locking, `lock!` and `with_lock`](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Locking/Pessimistic.html)

**Apply here.** Check request scope before side effects. Recheck state that can change between that lookup and the write under the existing concurrency protocol. A row lock on a follow-up does not protect a separately scoped import, job, or delivery. Identify the operation that owns each lock and the order in which it acquires them. Keep source refresh outside the action transaction where the existing contract requires it to survive action failure.

Original Rails fragment for one record on the application connection. The illustrative event belongs to the same completion operation.

```ruby
task.with_lock do
  if task.completed_at
    :already_completed
  else
    task.update!(completed_at: now)
    task.events.create!(kind: "completed", occurred_at: now)
    :completed
  end
end
```

**Check.** Arrange two attempts against the same initially eligible record. Verify the second evaluates the updated state and that the operation records only the intended effect. Verify rollback of both writes if the event fails. For locks covering several records or processes, use a check that exercises that actual scope.

<a id="worked-review"></a>
## Worked review of a staff action

Use a staff action that requires current source data as the trace. The table describes the project contract to verify against the branch under review. It is an application of the guide, rather than a claim about the books or an implementation to copy.

| Step | What the reader should be able to explain | Where to look |
| --- | --- | --- |
| Scope | Which clinic and case can this request act on? What happens before an out-of-scope request exits? | [R2](#r2) |
| Refresh | Which action requires fresh source data? What is the response if the required refresh fails? | [B1](#b1), [B11](#b11) |
| Commit | Which successful refresh survives a later rejected action? Which action writes must succeed together? | [R3](#r3), [R6](#r6) |
| Decide | Which owner knows the rule for a stale or closed case? Can the caller request its decision without reconstructing it? | [B12](#b12), [B16](#b16) |
| Respond | Which result tells staff that the action succeeded or requires a fresh view? Does the response reflect the actual persisted state? | [B10](#b10), [R5](#r5) |

For an out-of-scope request, check that it produces no refresh or action writes. For a successful refresh followed by a rejected action, check that the refresh persists. Distinguish a conflict returned as a value, which may allow reconciliation to commit, from a failure raised out of the transaction. Verify the record states and the response together. If the UI is part of the change, check how it handles each outcome with the [frontend guide](Frontend-Coding-Guide.md#start).

Use the trace to decide whether an extraction helps. If an action currently sends a flag to a helper and the reader has to inspect that helper to learn when the refresh commits, expose the boundary in the workflow. If a block only acquires and releases a resource, name the resource guarantee and keep the block. Compare what the reader must know in each design and preserve the same observable behavior.

<a id="handoff"></a>
## Handoff

Give one before-and-after trace from the real entry point. Show the rule owner, the contract the caller relies on and the visible result. If writes matter, state what survives failure and retry. Record the checks run and what remains unverified. For a screen and API change, use the [frontend guide](Frontend-Coding-Guide.md#start) alongside this guide.
