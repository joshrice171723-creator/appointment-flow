# Writing Ruby and Rails for humans

A coding workflow and chapter-by-chapter reference for agents. The five books provide the design guidance. Read the code under change to discover existing behavior, callers, and constraints. Use the [rubric](apex-human-code-quality-rubric-2026-11-06.md) to review the result.

<a id="start"></a>
## Start here

1. **Trace one case.** Find the normal entry point, the rule owner, and the result a caller can observe. Identify what the task changes and one nearby behavior it must preserve.
2. **Read for the decision.** Open one primary entry in the [task index](#router). For a chapter, start with its **Agent check**. Follow optional reading when it addresses an unresolved question.
3. **Choose at the call site.** Use the simplest complete design. For structural work, compare what the caller must know before and after. Follow the accepted task, project constraints, and installed framework versions.
4. **Verify and stop.** Collect the evidence below for the work you did. Separate what source inspection established, what you ran, and any important behavior still unverified.

| Change | Before editing | Evidence to finish |
| --- | --- | --- |
| **Focused fix or feature** | Locate the rule and its caller. Identify the changed result and a nearby case that should keep working. | Inspect the diff and run a focused behavior check. Add coverage when existing checks would miss the regression. |
| **Refactor** | Name the comprehension problem. Trace one case and establish a focused behavior check. | Trace the same case afterward, rerun the check, and name the knowledge or navigation removed. Remove the path the change supersedes. |
| **Permissions, writes, jobs, or external calls** | Identify the relevant access or write boundary. For writes, determine what commits together and what can be repeated. | Check success and the relevant rejected, failed, or repeated case. State which records or effects remain. See [state changes](#state-changes). |

Use every row that applies. A small authorization fix still needs evidence at the authorization boundary.

## Table of contents

- [Start here](#start)
- [Find guidance by task](#router)
- [Decision cards](#decisions)
- [Resolve competing advice](#tradeoffs)
- [Read the chapter examples](#examples)
- [A short handoff](#handoff)
- [Eloquent Ruby, second edition · ER-01–ER-31](#er)
- [99 Bottles of OOP, second edition, Ruby · BO-01–BO-09](#bo)
- [Practical Object-Oriented Design, second edition · PO-01–PO-09](#po)
- [Design Patterns in Ruby, first edition · DP-01–DP-19](#dp)
- [Ruby on Rails Tutorial, eighth edition · RT-01–RT-14](#rt)

<a id="router"></a>
## Find guidance by task

| Decision | Start with | Read next if… |
| --- | --- | --- |
| Where a rule belongs | [Rule ownership](#rule-owner) | A caller knows too much about a collaborator. See [PO-03](#po-03). |
| Whether to extract a method or object | [Extraction](#extract-object) | Several methods share an input and responsibility. See [BO-05](#bo-05). |
| Whether to keep similar cases separate | [Duplication](#duplication) | You need a safe way to align the cases. See [BO-04](#bo-04). |
| What to test | [Behavior tests](#behavior-tests) | The promise depends on a Rails request and persistence. See [RT-07](#rt-07). |
| What happens on failure or retry | [State changes](#state-changes) | Work runs later or crosses a process. See [DP-08](#dp-08). |
| How to express a Ruby branch | [ER-02](#er-02) | The branch concerns collection membership, grouping, or transformation. See [ER-06](#er-06). |
| Whether to introduce interchangeable behavior | [DP-04](#dp-04) | You need to separate repeated selection from execution. See [BO-06](#bo-06). |
| Where to choose or construct an implementation | [BO-07](#bo-07) | Several objects must be assembled and validated together. See [DP-14](#dp-14). |
| How to handle an external interface | [DP-09](#dp-09) | The interface already fits and the wrapper adds behavior. See [DP-11](#dp-11). |
| Whether to generate methods or use a DSL | [ER-23](#er-23) | Stable, repeated declarations need a domain vocabulary. See [ER-27](#er-27). |
| How to place a Rails route or action | [RT-02](#rt-02) | You need to follow validation, persistence, and response. See [RT-07](#rt-07). |
| How to enforce record-level access | [RT-10](#rt-10) | The change also affects login or remembered credentials. See [RT-08](#rt-08) or [RT-09](#rt-09). |
| How to reason about shared state or concurrency | [ER-28](#er-28) | The question is the lifetime of a class setting or global collaborator. See [ER-15](#er-15) or [DP-12](#dp-12). |

<a id="decisions"></a>
## Decision cards

<a id="rule-owner"></a>
### Where should this rule live?

**Default.** Give the decision to the object or function that has the relevant facts and owns the outcome. Let callers request a meaningful answer. A request handler can verify access and delegate a domain decision. A presentation layer can format the result.

**Depart when.** A workflow can compose decisions with distinct owners. Availability and delivery policy may answer separate questions while checkout owns whether an order can proceed.

**Check.** Trace a caller to the authoritative decision. Identify any caller that repeats, overrides, or has to reconstruct it. Each jump should answer a distinct question. [PO-02](#po-02) · [PO-04](#po-04)

<a id="extract-object"></a>
### Should I extract a method or object?

**Default.** Keep the operation direct. Extract a method when its name captures a useful question or action. Extract an object when it can own a coherent rule, isolate a dependency, or support two real variations through the same contract.

**Depart when.** A boundary can deserve its own object even with one implementation. A volatile provider API can be translated once so its callers use application terms.

**Check.** Compare the actual calls before and after. Name the branch, construction detail, or policy that callers can forget. Reconsider the extraction if callers still assemble the same inputs, conditions, and call order. [ER-11](#er-11) · [BO-05](#bo-05) · [PO-03](#po-03)

<a id="duplication"></a>
### Should these cases share code?

**Default.** Keep similar cases explicit while they represent separate decisions. Put shared business knowledge in one place when a requirement change should affect every occurrence.

**Depart when.** Separate policies can share a stable operation, such as formatting an amount after independently deciding which amount applies.

**Check.** Name a plausible rule change. If it affects one case, the other should remain independent. If it affects both because they implement the same rule, a reader should find one decision owner. Watch for mode flags that recreate the original branches. [BO-01](#bo-01) · [BO-03](#bo-03)

<a id="behavior-tests"></a>
### What should I test?

**Default.** Check the public result or effect at the smallest boundary that can show it. Use focused tests for pure decisions and a request, job, or database test when the guarantee lives there.

**Depart when.** A test double can stand in for an external dependency. Assert the meaningful outgoing effect and verify the real boundary separately when compatibility or delivery is part of the claim.

**Check.** Name the regression each assertion catches. For a refactor, use the same behavior check before and after. A passing unit test can establish the decision while leaving persistence or delivery unverified. [BO-09](#bo-09) · [PO-09](#po-09) · [RT-07](#rt-07)

<a id="state-changes"></a>
### What commits, fails, or runs twice?

This card applies the books’ guidance on responsibilities, boundaries, and behavior tests to a state-changing workflow.

**Default.** Name the owner of the write and transaction. Identify which local changes must commit together and where any external effect occurs. State how a repeat is recognized and what it returns or changes.

**Depart when.** Use an existing delivery or retry mechanism where it supplies the required guarantee. Add persistence, locking, or a delivery record only for a demonstrated consistency requirement. A database rollback cannot reverse an external request.

**Check.** Follow success, a failure at the relevant boundary, and a repeat when one can occur. Identify what is durable at each point. Verify each claim at the boundary that owns it.

**Example.** A stock decrement and its reservation row may need to commit together. A failed reservation should leave neither write. If warehouse notification is required and can fail independently, the workflow needs a way to identify a pending delivery after commit. If the warehouse accepts the notification and the caller loses the response, resending safely depends on a stable request identity and deduplication where the effect occurs. Test local rollback and repeated reservation requests separately from the delivery guarantee. [ER-19](#er-19) · [DP-08](#dp-08) · [PO-09](#po-09)

<a id="tradeoffs"></a>
## Resolve competing advice

- **Direct cases and extensibility.** Start with direct code. Isolate variation when a real requirement or maintenance problem gives the design a reason to exist. [BO-01](#bo-01) · [DP-04](#dp-04)
- **Conventions and explicitness.** Use Rails conventions to help readers navigate. Make permissions, writes, and failure paths visible where a reader needs them. [RT-02](#rt-02) · [RT-10](#rt-10)
- **Flexible Ruby and discoverable APIs.** A shared message gives unrelated Ruby objects a lightweight interface. Dynamic method generation has a higher discovery cost. Check whether ordinary methods express the contract and what happens on an unsupported call. [ER-09](#er-09) · [ER-22](#er-22) · [ER-25](#er-25)

<a id="examples"></a>
## Read the chapter examples

- **Preferred** illustrates the advice for the stated case. Read the context before applying the pattern.
- **Contrast** shows a starting point with a specific cost. Read the paired sample and the reason for changing it.
- **Rails fragment** assumes framework configuration and surrounding application code. **Test fragment** assumes a test harness. **Rails test fragment** assumes both.

All samples are original, focused fragments. A sample may reuse an object or setup introduced earlier. The book headers identify the edition and source coverage. Notes use published excerpts, detailed chapter outlines, or companion material. Some synthesize chapter topics where the full text was unavailable. Use the application’s installed versions and real entry points to verify any adaptation.

<a id="handoff"></a>
## A short handoff

- **Behavior** — State the changed result and the important case you preserved.
- **Design** — Name the rule owner. For structural work, explain what a reader can now understand without reconstructing it.
- **Effects** — Describe relevant access checks, writes, failure behavior, and repeat handling.
- **Evidence** — Report focused checks and results. Separate source findings from executed checks and important gaps.

---

<a id="er"></a>
## Eloquent Ruby

Russ Olsen, second edition. Chapter ordering follows the publisher’s contents. Summaries draw on the public contents and selected published extracts, including the publisher’s pattern matching and operator samples. [Publisher and extracts](https://pragprog.com/titles/eruby2/eloquent-ruby-second-edition/) · [Numbered contents](https://media.pragprog.com/titles/eruby2/extract-TOC.pdf)

### Chapter index

- [ER-01 Ruby idiom and layout](#er-01)
- [ER-02 Choose control flow that reflects the decision](#er-02)
- [ER-03 Work with Ruby strings deliberately](#er-03)
- [ER-04 Use regular expressions for clear text shapes](#er-04)
- [ER-05 Symbols for fixed labels](#er-05)
- [ER-06 Collections express intent](#er-06)
- [ER-07 Pattern matching for known data shapes](#er-07)
- [ER-08 Ruby values are objects with behavior](#er-08)
- [ER-09 Dynamic typing and meaningful contracts](#er-09)
- [ER-10 Testing Ruby behavior](#er-10)
- [ER-11 Compose focused methods](#er-11)
- [ER-12 Operators should keep their ordinary meanings](#er-12)
- [ER-13 Equality and hash keys](#er-13)
- [ER-14 Class methods and per-object methods](#er-14)
- [ER-15 Class instance variables and shared state](#er-15)
- [ER-16 Modules as namespaces](#er-16)
- [ER-17 Modules as mixins](#er-17)
- [ER-18 Iteration with blocks and Enumerable](#er-18)
- [ER-19 Put resource handling around a block](#er-19)
- [ER-20 Store blocks for later execution](#er-20)
- [ER-21 Hooks and runtime observation](#er-21)
- [ER-22 Delegation with method_missing](#er-22)
- [ER-23 Dynamic APIs and discoverability](#er-23)
- [ER-24 Changing existing classes](#er-24)
- [ER-25 Classes that build their own methods](#er-25)
- [ER-26 Classes that configure their subclasses](#er-26)
- [ER-27 Internal domain-specific languages](#er-27)
- [ER-28 Concurrency and responsibility for results](#er-28)
- [ER-29 Packaging reusable Ruby code](#er-29)
- [ER-30 Ruby implementations and runtime assumptions](#er-30)
- [ER-31 Apply guidelines with judgment](#er-31)

<a id="er-01"></a>
### ER-01 · Ruby idiom and layout

**Core and chapter summary.** Formatting, naming, and block layout help a Ruby reader see the structure before reading the details. Use conventional class names, methods that read naturally, and indentation that exposes branches. Preserve explanatory comments for decisions the reader cannot infer from the code, such as an unusual ordering requirement.

**Agent check.** Read the method aloud. Does each line express a recognizable operation? Can a reader scan the boundaries of every block?

**Sample 1 [Preferred] — A predicate describes a business fact.**

```ruby
def overdue?(invoice, today:)
  invoice.unpaid? && invoice.due_on < today
end
```

**Sample 2 [Preferred] — A multi-line block makes filtering and projection visible.**

```ruby
rows = invoices.filter_map do |invoice|
  next if invoice.paid?

  [invoice.number, invoice.total_cents]
end
```

<a id="er-02"></a>
### ER-02 · Choose control flow that reflects the decision

**Core and chapter summary.** Ruby offers conditionals, modifiers, case expressions, and collection iteration. Match the form to the shape of the problem. A short guard makes an exceptional exit easy to see. A case makes alternatives easy to compare. If order changes the result, show that priority explicitly.

**Agent check.** Can a reader identify each outcome, including the default, without decoding nested negations or relying on a side effect inside the condition?

**Sample 1 [Preferred] — A guard handles the prerequisite once.**

```ruby
def publish(issue)
  return :already_published if issue.published?

  issue.publish!
  :published
end
```

**Sample 2 [Preferred] — A case makes unsupported values explicit.**

```ruby
def label_for(state)
  case state
  when :ready then "Ready"
  when :queued then "Queued"
  else raise ArgumentError, "Unknown state: #{state.inspect}"
  end
end
```

<a id="er-03"></a>
### ER-03 · Work with Ruby strings deliberately

**Core and chapter summary.** A string is a sequence that can be interpreted as bytes, characters, or lines. Use the operation that matches the contract. Normalization, splitting, and encoding deserve explicit decisions at a boundary. A copying operation is often easier to reason about when callers also use the original input.

**Agent check.** For external text, is the unit bytes, characters, or a display concern? Does the code preserve raw input when another consumer needs it?

**Sample 1 [Preferred] — Normalize a comparison value while keeping original text.**

```ruby
def normalized_reference(raw_reference)
  raw_reference.strip.downcase
end
```

**Sample 2 [Preferred] — A byte budget applies to encoded data.**

```ruby
def fits_header?(text, maximum_bytes:)
  text.encode(Encoding::UTF_8).bytesize <= maximum_bytes
end
```

<a id="er-04"></a>
### ER-04 · Use regular expressions for clear text shapes

**Core and chapter summary.** Regular expressions can describe text boundaries, alternatives, and captures compactly. A validator should specify whether it recognizes a substring or the whole input. Named captures help when the result carries domain meaning. Split a complicated parser into understandable steps when the expression would hide the grammar.

**Agent check.** What should match at the edges? Check an extra prefix, suffix, newline, malformed input, and the intended valid shape where relevant.

**Sample 1 [Preferred] — Anchor an identifier to the full string.**

```ruby
def parcel_id?(value)
  /\APCL-[0-9]{6}\z/.match?(value)
end
```

**Sample 2 [Preferred] — Capture meaningful fields before interpreting them.**

```ruby
match = /\A(?<aisle>[A-Z])-(?<shelf>[0-9]{2})\z/.match(location)
shelf_number = Integer(match[:shelf], 10) if match
```

<a id="er-05"></a>
### ER-05 · Symbols for fixed labels

**Core and chapter summary.** A symbol works well for a stable name in a program, such as a state or a key. A string works well for text that is manipulated, displayed, or supplied externally. A boundary can translate a documented external representation into a bounded internal vocabulary.

**Agent check.** Is the value an internal label, human text, or input from another system? Where does the application translate or reject unknown values?

**Sample 1 [Preferred] — Convert external tokens through an explicit vocabulary.**

```ruby
IMPORT_STATES = { "ready" => :ready, "blocked" => :blocked }.freeze
state = IMPORT_STATES.fetch(raw_state)
```

**Sample 2 [Preferred] — Keep a symbolic result separate from the displayed sentence.**

```ruby
messages = { ready: "Ready to ship", blocked: "Waiting for review" }
messages.fetch(state)
```

<a id="er-06"></a>
### ER-06 · Collections express intent

**Core and chapter summary.** Arrays and hashes provide useful operations for transforming, searching, grouping, and looking up data. Select the operation for the intended result. Understand mutation and defaults, especially when a collection is shared. Keep ordering explicit when order is part of the behavior.

**Agent check.** Are you looking for the first result, testing existence, grouping all results, or changing an object in place? Would the reader predict the same thing?

**Sample 1 [Preferred] — Group without mutating the input collection.**

```ruby
shipments_by_destination = shipments.group_by(&:destination)
```

**Sample 2 [Preferred] — Supply a new bucket for each key.**

```ruby
warnings_by_file = Hash.new { |buckets, file| buckets[file] = [] }
warnings_by_file[path] << warning
```

<a id="er-07"></a>
### ER-07 · Pattern matching for known data shapes

**Core and chapter summary.** Ruby's structural matching can reveal the shape a function expects and bind fields where they are used. Matching arrays and hashes is useful when several documented shapes drive different outcomes. Use a fallback intentionally. A pattern does structural work, and separate validation can still be needed for business meaning.

**Agent check.** Can the reader list accepted shapes and the response to an unknown shape? Does the installed Ruby support the syntax?

**Sample 1 [Preferred] — Describe alternative input shapes at one entry point.**

```ruby
def event_key(event)
  case event
  in { type: :delivery, parcel_id: String => id } then id
  in { type: :heartbeat } then nil
  else raise ArgumentError, "Unsupported event"
  end
end
```

**Sample 2 [Preferred] — Recognize an exact tuple before interpreting it.**

```ruby
def coordinate?(value)
  case value
  in [Integer, Integer] then true
  else false
  end
end
```

<a id="er-08"></a>
### ER-08 · Ruby values are objects with behavior

**Core and chapter summary.** Ruby exposes methods on values such as strings, integers, and nil. Think in terms of the messages a value answers and the state it represents. Domain objects can put meaningful behavior alongside relevant data. Preserve distinctions between absence, false, and an ordinary present value.

**Agent check.** Does a caller need to understand an object's internal fields to answer a common question? Have false and nil acquired separate meanings in this contract?

**Sample 1 [Preferred] — Keep a small calculation with the values that define it.**

```ruby
class Parcel
  def initialize(weight_grams:)
    @weight_grams = weight_grams
  end

  def overweight?(limit_grams:)
    @weight_grams > limit_grams
  end
end
```

**Sample 2 [Preferred] — A false preference stays meaningful.**

```ruby
def email_preference(configured, default:)
  configured.nil? ? default : configured
end
```

<a id="er-09"></a>
### ER-09 · Dynamic typing and meaningful contracts

**Core and chapter summary.** Ruby collaborators can work together through agreed messages even when their classes are unrelated. That reduces ceremony and allows lightweight substitutes. The contract still includes outputs and failure behavior. Tests and, where adopted, type declarations can make important expectations visible.

**Agent check.** What message does the caller require, what does it return, and can each real implementation and test substitute fulfill that contract?

**Sample 1 [Preferred] — A reader can supply any source with the agreed read operation.**

```ruby
def read_title(source)
  source.readline.chomp
end
```

**Sample 2 [Preferred] — The same call works against memory and a file.**

```ruby
require "stringio"

preview = StringIO.new("Dispatch notes\n")
title = read_title(preview)
File.open("notes.txt") { |file| read_title(file) }
```

<a id="er-10"></a>
### ER-10 · Testing Ruby behavior

**Core and chapter summary.** Minitest and RSpec provide different styles for stating expectations. Useful tests describe behavior with setup proportional to the scenario. Test doubles can isolate an infrastructure boundary. Prefer checks that remain valid when an implementation is rearranged behind the same public interface.

**Agent check.** Can the reader tell why the test fails and which requirement would be broken? Does setup make the scenario obvious?

**Sample 1 [Test fragment] — Check a boundary result in Minitest.**

```ruby
def test_exact_limit_is_allowed
  parcel = Parcel.new(weight_grams: 500)

  refute parcel.overweight?(limit_grams: 500)
end
```

**Sample 2 [Test fragment] — A lightweight substitute can make input deterministic.**

```ruby
require "stringio"

def test_title_excludes_line_break
  input = StringIO.new("Weekly dispatch\n")

  assert_equal "Weekly dispatch", read_title(input)
end
```

<a id="er-11"></a>
### ER-11 · Compose focused methods

**Core and chapter summary.** Methods are the units a reader uses to move through a class. A method name can summarize a meaningful decision while a public method presents the order of operations. Keep implementation helpers private when callers have no reason to use them. A useful extraction reduces what the caller has to understand.

**Agent check.** Read the public method from top to bottom. Do its helper names tell the workflow, and does each extracted method own a coherent piece?

**Sample 1 [Preferred] — Use a named decision that can be read independently.**

```ruby
def printable_total(invoice)
  return "Draft" unless invoice.finalized?

  format_cents(invoice.total_cents)
end
```

**Sample 2 [Preferred] — Keep an implementation detail private.**

```ruby
class ReceiptLabel
  def call(receipt)
    "Receipt #{printable_number(receipt.number)}"
  end

  private

  def printable_number(number)
    number.to_s.rjust(6, "0")
  end
end
```

<a id="er-12"></a>
### ER-12 · Operators should keep their ordinary meanings

**Core and chapter summary.** Ruby lets objects implement operators as methods. This is useful when a domain value has a clear algebra, ordering, or indexing behavior. A reader brings expectations about the result and compatible operands. Explicit methods help when the intended operation would surprise a reader of an operator.

**Agent check.** Does this operator act like the reader expects for both supported and unsupported operands? Does the return value preserve the relevant units?

**Sample 1 [Preferred] — Use addition for homogeneous distances.**

```ruby
Distance = Data.define(:meters) do
  def +(other)
    raise TypeError, "Expected a distance" unless other.is_a?(Distance)

    Distance.new(meters + other.meters)
  end
end
```

**Sample 2 [Preferred] — Use a named method for an action with a domain consequence.**

```ruby
def reserve_capacity(request, ledger:)
  ledger.reserve!(request.id, units: request.units)
end
```

<a id="er-13"></a>
### ER-13 · Equality and hash keys

**Core and chapter summary.** Different equality operations serve different callers. Value equality compares meaningful fields, identity distinguishes objects, and a hash key relies on equality and hash values agreeing. Ruby also uses case equality for matching. Define the forms a class needs with attention to symmetry and stable keys.

**Agent check.** If two values are equal as hash keys, do their hash values agree? Can a key's equality-relevant state change after insertion?

**Sample 1 [Preferred] — An immutable record supports value lookup.**

```ruby
Position = Data.define(:row, :column)
labels = { Position.new(2, 4) => "Inbound" }
labels.fetch(Position.new(2, 4))
```

**Sample 2 [Preferred] — Identity matters for distinct lifecycle objects.**

```ruby
first_connection = Object.new
second_connection = Object.new
first_connection.equal?(second_connection) # false
```

<a id="er-14"></a>
### ER-14 · Class methods and per-object methods

**Core and chapter summary.** A method can belong to a single object through its singleton class. A class method is a familiar instance of that mechanism because a class is itself an object. Use a class method for a natural type-level operation, such as constructing an instance from a known representation.

**Agent check.** Who can call the method and where will they find it? Could an ordinary instance method keep the behavior clearer?

**Sample 1 [Preferred] — Give a type a named construction operation.**

```ruby
Duration = Data.define(:seconds) do
  def self.from_minutes(minutes)
    new(minutes * 60)
  end
end
```

**Sample 2 [Preferred] — A one-off collaborator can expose a small role in a test.**

```ruby
clock = Object.new
def clock.now
  Time.utc(2025, 1, 1)
end
```

<a id="er-15"></a>
### ER-15 · Class instance variables and shared state

**Core and chapter summary.** A class object can keep its own instance variables. Each subclass has a separate class object, so inheritance of methods and inheritance of data are different concerns. Class variables and mutable constants can spread state further than a caller expects. Specify whether a setting is inherited, shared, or independent.

**Agent check.** What owns the state and who can change it? How do a subclass and another test or request observe the value?

**Sample 1 [Preferred] — Keep per-class settings explicit.**

```ruby
class Encoder
  class << self
    attr_accessor :content_type
  end
end

class CsvEncoder < Encoder
  self.content_type = "text/csv"
end
```

**Sample 2 [Preferred] — A fixed mapping can be explicit immutable configuration.**

```ruby
class StatusLabel
  LABELS = { queued: "Queued".freeze, sent: "Sent".freeze }.freeze
end
```

<a id="er-16"></a>
### ER-16 · Modules as namespaces

**Core and chapter summary.** Namespaces group related constants and operations. They give a reader a place to look and prevent unrelated short names from colliding. Module-level methods can house cohesive functions with a clear purpose. Structure the namespace around a domain or boundary that a reader can recognize.

**Agent check.** Would a developer guess the namespace from the operation? Does the namespace contain related work with a useful common vocabulary?

**Sample 1 [Preferred] — Qualify a small value type with its domain.**

```ruby
module Shipping
  Quote = Data.define(:carrier, :price_cents)
end
```

**Sample 2 [Preferred] — Group a narrow transformation behind a named module method.**

```ruby
module InvoiceReferences
  def self.normalize(text)
    text.strip.upcase
  end
end
```

<a id="er-17"></a>
### ER-17 · Modules as mixins

**Core and chapter summary.** A mixin shares behavior among objects that fulfill the same role. It may call methods supplied by the host. That host contract is a real dependency. Ruby's include, prepend, and extend affect where methods appear and how they are looked up. Prefer a small role with understandable expectations.

**Agent check.** Which methods must the host supply? Can inclusion change which existing method runs? Can the mixin be explained without listing unrelated host details?

**Sample 1 [Preferred] — Share an address role with an evident host method.**

```ruby
module Emailable
  def email_destination
    email_address.strip
  end
end

Subscriber = Data.define(:email_address) do
  include Emailable
end
```

**Sample 2 [Preferred] — Use a wrapper when the collaborator's interface is clearer.**

```ruby
class TrimmedDestination
  def initialize(contact)
    @contact = contact
  end

  def email_destination
    @contact.email_address.strip
  end
end
```

<a id="er-18"></a>
### ER-18 · Iteration with blocks and Enumerable

**Core and chapter summary.** A Ruby iterator yields values to a caller-supplied block. A collection that implements the expected each protocol can use Enumerable operations. An enumerator is useful when iteration needs to be returned, chained, or used later. Document what a block receives and when it runs.

**Agent check.** Does the method yield the expected values and return an enumerator when no block is given? Could a familiar collection method express it directly?

**Sample 1 [Preferred] — Build an Enumerable with a clear iteration protocol.**

```ruby
class Batches
  include Enumerable

  def initialize(items)
    @items = items
  end

  def each(&block)
    return enum_for(__method__) unless block

    @items.each_slice(25, &block)
  end
end
```

**Sample 2 [Preferred] — Process a bounded portion of a larger input.**

```ruby
next_parcels = parcels.lazy.select(&:ready?).take(10).force
```

<a id="er-19"></a>
### ER-19 · Put resource handling around a block

**Core and chapter summary.** A block can express the variable work while an outer method owns setup and cleanup. This fits file handling, locks, timing, and transactions. Think through result propagation, exceptions, and cleanup. An around method should describe the guarantee it provides.

**Agent check.** Does cleanup happen if the block raises, and can the caller see what the block returns? Who owns the resource's lifetime?

**Sample 1 [Preferred] — Let the file API own closing the file.**

```ruby
first_line = File.open(path, "r:UTF-8") do |input|
  input.gets
end
```

**Sample 2 [Preferred] — Keep lock acquisition and release together.**

```ruby
def read_snapshot(mutex, cache)
  mutex.synchronize { cache.snapshot }
end
```

<a id="er-20"></a>
### ER-20 · Store blocks for later execution

**Core and chapter summary.** A block normally runs during a method call. Capturing it as a callable lets another object invoke it later. Closures can keep local objects alive, and invocation time may change assumptions about state. Distinguish the argument and return behavior of the chosen callable form.

**Agent check.** When does it run, what values does it capture, and who handles errors? Is a named method easier to discover for this task?

**Sample 1 [Preferred] — Capture a small, stable value in a lambda.**

```ruby
def minimum_weight_filter(minimum_grams)
  ->(weight_grams) { weight_grams >= minimum_grams }
end
```

**Sample 2 [Preferred] — Make deferred invocation explicit at the use site.**

```ruby
class DelayedCheck
  def initialize(&check)
    @check = check
  end

  def run
    @check.call
  end
end
```


<a id="er-21"></a>
### ER-21 · Hooks and runtime observation

**Core and chapter summary.** Ruby can notify code when classes are subclassed, modules are included, or methods are defined. TracePoint can observe execution for diagnostics. These tools make framework behavior possible but introduce work at times a reader may overlook. Prefer explicit registration for small systems and keep diagnostic hooks narrowly scoped.

**Agent check.** When does the hook run, what state can it touch, and how will a reader find the effect? Does debugging leave the hook active?

**Sample 1 [Preferred] — Make registration visible at the composition point.**

```ruby
exporters = {
  csv: CsvExporter,
  json: JsonExporter
}.freeze
```

**Sample 2 [Preferred] — Observe a single method for a bounded diagnostic.**

```ruby
calls = []
trace = TracePoint.new(:call) do |event|
  calls << event.lineno if event.defined_class == Parser && event.method_id == :parse
end
trace.enable { parser.parse(source) }
```

<a id="er-22"></a>
### ER-22 · Delegation with method_missing

**Core and chapter summary.** Missing-method dispatch can route a family of calls to another object. It is appropriate when the delegated interface really varies or is too large to declare sensibly. Constrain the forwarded names, preserve unknown-method errors, and make reflection agree with what actually works.

**Agent check.** Does respond_to? agree with dispatch? Are keyword arguments and blocks preserved? What happens on an unapproved method?

**Sample 1 [Preferred] — A small fixed surface can delegate by name.**

```ruby
class ReadOnlyQueue
  def initialize(queue)
    @queue = queue
  end

  def empty?
    @queue.empty?
  end
end
```

**Sample 2 [Preferred] — When dispatch is dynamic, bound it and implement reflection.**

```ruby
class MetricView
  def initialize(metrics, names:)
    @metrics = metrics
    @names = names
  end

  def method_missing(name, ...)
    return super unless exposed?(name)

    @metrics.public_send(name, ...)
  end

  def respond_to_missing?(name, include_private = false)
    exposed?(name) || super
  end

  private

  def exposed?(name)
    @names.include?(name) && @metrics.respond_to?(name, false)
  end
end
```

<a id="er-23"></a>
### ER-23 · Dynamic APIs and discoverability

**Core and chapter summary.** A Ruby API can derive method names from a rule instead of declaring each method. This trades a smaller definition for a harder-to-find interface. A defined namespace, documented grammar, clear argument rules, and deliberate errors make the trade easier to manage. Compare with a single explicit query method first.

**Agent check.** Can a caller see all supported operations or derive them from a documented grammar? Will a typo fail promptly?

**Sample 1 [Preferred] — Expose the changing value as data.**

```ruby
def feature_enabled?(name)
  @enabled_features.include?(name)
end
```

**Sample 2 [Preferred] — Generate a bounded family once so ordinary reflection works.**

```ruby
class QueueCounts
  %i[waiting running].each do |state|
    define_method("#{state}_count") { @counts.fetch(state, 0) }
  end

  def initialize(counts)
    @counts = counts
  end
end
```

<a id="er-24"></a>
### ER-24 · Changing existing classes

**Core and chapter summary.** Ruby classes remain open, so code can change a method defined elsewhere. Global patches affect callers beyond the patch's immediate feature and may collide with upgrades. A wrapper or lexical refinement narrows exposure when it serves the same purpose. For a necessary compatibility patch, establish the affected version and behavior.

**Agent check.** Who can observe the change and when is it loaded? Can a wrapper, existing extension point, or scoped refinement solve the need?

**Sample 1 [Preferred] — An ordinary wrapper keeps normalization local.**

```ruby
def reference_text(value)
  value.to_s.strip.upcase
end
```

**Sample 2 [Preferred] — A refinement limits a helper to a lexical scope.**

```ruby
module ReferenceStrings
  refine String do
    def normalized_reference
      strip.upcase
    end
  end
end

module ImportReferences
  using ReferenceStrings

  def self.parse(text)
    text.normalized_reference
  end
end
```

<a id="er-25"></a>
### ER-25 · Classes that build their own methods

**Core and chapter summary.** Class-level code can install methods and conventions on the class it configures. This can eliminate a repeated definition when the pattern is stable. A declaration should be an inspectable input to code generation, and generated methods should behave like public methods a reader can test.

**Agent check.** Can you point to the declaration that creates the method? Is the repeated shape sufficiently uniform to justify the generated API?

**Sample 1 [Preferred] — Keep a lone method explicit.**

```ruby
def temperature_celsius
  @measurement.fetch(:temperature_celsius)
end
```

**Sample 2 [Preferred] — A narrowly named declaration can generate a repeated access pattern.**

```ruby
class Reading
  def self.measurement(name)
    define_method(name) { @measurements.fetch(name) }
  end

  measurement :temperature_celsius
  measurement :humidity_percent

  def initialize(measurements)
    @measurements = measurements
  end
end
```

<a id="er-26"></a>
### ER-26 · Classes that configure their subclasses

**Core and chapter summary.** A base class can expose a class method that installs behavior in each subclass. That can make a family of types concise when their variation is genuinely regular. Keep per-subclass settings distinct and make subclass declarations local. The reader should be able to predict the methods a subclass receives.

**Agent check.** Can the subclass advertise what it configures? Could a collaborator or one overriding method remove the implicit inheritance requirement?

**Sample 1 [Preferred] — Install a method only on the class that declares it.**

```ruby
class Export
  def self.media_type(type)
    define_method(:media_type) { type }
  end
end

class TextExport < Export
  media_type "text/plain"
end
```

**Sample 2 [Preferred] — An ordinary override makes a one-method variation visible.**

```ruby
class MarkdownExport < Export
  def media_type
    "text/markdown"
  end
end
```

<a id="er-27"></a>
### ER-27 · Internal domain-specific languages

**Core and chapter summary.** A small vocabulary embedded in Ruby can make repeated domain declarations easier to read. Its readability depends on stable concepts, clear scope, and good errors. A fluent call sequence or a builder that yields an explicit receiver can serve many uses without changing how Ruby names are resolved.

**Agent check.** Could an ordinary method or small data structure express the same rules? Can the reader find what each declaration does and where errors are raised?

**Sample 1 [Preferred] — Use ordinary Ruby data for a simple declaration.**

```ruby
columns = [
  { name: :reference, width: 16 },
  { name: :destination, width: 24 }
]
```

**Sample 2 [Preferred] — An explicit builder receiver makes the vocabulary discoverable.**

```ruby
layout = TableLayout.build do |table|
  table.column :reference, width: 16
  table.column :destination, width: 24
end
```

<a id="er-28"></a>
### ER-28 · Concurrency and responsibility for results

**Core and chapter summary.** Concurrency changes when work runs and how results and failures reach a caller. Processes isolate memory. Other Ruby execution models have different sharing and scheduling rules. Introduce concurrent work for a concrete requirement, with explicit limits, collection of outcomes, and a plan for failures. Benchmark the actual workload.

**Agent check.** What state is shared? How are child failures, completion, resource limits, and cancellation handled on the target platform?

**Sample 1 [Preferred] — Wait for a child process and check its status.**

```ruby
require "rbconfig"

pid = Process.spawn(RbConfig.ruby, "build_report.rb", report_id.to_s)
_, status = Process.wait2(pid)
raise "Report failed with status #{status.inspect}" unless status.success?
```

**Sample 2 [Preferred] — Collect an independent worker result and propagate failure.**

```ruby
worker = Thread.new { download_manifest(url) }
manifest = worker.value
```

<a id="er-29"></a>
### ER-29 · Packaging reusable Ruby code

**Core and chapter summary.** A gem provides a distribution and dependency boundary. It includes a version, a public require path, declared dependencies, and packaged files. Keep application-specific code local until independent use warrants the maintenance of a package. Verify the installed artifact from a clean environment.

**Agent check.** Which public files and APIs do consumers need? Do the declared version bounds and packaged files match the runtime you support?

**Sample 1 [Preferred] — Declare a deliberate package surface.**

```ruby
Gem::Specification.new do |spec|
  spec.name = "dispatch_labels"
  spec.version = "0.1.0"
  spec.summary = "Labels for dispatch records"
  spec.authors = ["Dispatch Labels maintainers"]
  spec.files = Dir["lib/**/*.rb"]
  spec.required_ruby_version = ">= 3.2"
end
```

**Sample 2 [Preferred] — A public require path should load the advertised API.**

```ruby
require "dispatch_labels"

DispatchLabels.status(:queued)
```

<a id="er-30"></a>
### ER-30 · Ruby implementations and runtime assumptions

**Core and chapter summary.** CRuby, JRuby, and other runtimes have different implementation details and platform tradeoffs. Behavior promised by the Ruby language is the best place to anchor ordinary code. Native extensions, process APIs, memory, and parallel execution warrant checks on the runtime actually deployed.

**Agent check.** Which supported runtimes and versions matter? Is the code relying on a language guarantee, an installed extension, or an implementation detail?

**Sample 1 [Preferred] — Record the runtime when reporting a benchmark.**

```ruby
puts "#{RUBY_ENGINE} #{RUBY_VERSION} on #{RUBY_PLATFORM}"
```

**Sample 2 [Preferred] — Guard an optional runtime capability at the boundary.**

```ruby
def compact_heap_if_supported
  GC.compact if GC.respond_to?(:compact)
end
```

<a id="er-31"></a>
### ER-31 · Apply guidelines with judgment

**Core and chapter summary.** A Ruby convention is a way to communicate with readers. The best choice still depends on intent, consequences, and the problem in front of the team. Use readability, measured behavior, and a realistic change to resolve tension between guidelines.

**Agent check.** What concrete evidence justifies departing from the familiar approach? Can a reader understand why from the code or a short nearby note?

**Sample 1 [Preferred] — Keep a short direct condition when the rule is obvious.**

```ruby
def release_due?(release, now:)
  release.scheduled_at <= now
end
```

**Sample 2 [Preferred] — Name a condition once it represents a real domain distinction.**

```ruby
def visible_in_catalog?(release, now:)
  release.published? && release.release_due?(now: now)
end
```


<a id="bo"></a>
## 99 Bottles of OOP

Sandi Metz, Katrina Owen, and TJ Stankus, second edition, Ruby. Chapters 1–2 draw on the authors’ public Ruby sample. Chapters 3–9 draw on the authors’ chapter descriptions and subsection outlines in that sample. [Ruby sample and contents](https://sandimetz.com/99bottles-sample-ruby) · [Edition information](https://sandimetz.com/99bottles)

### Chapter index

- [BO-01 Recognizing a good enough solution](#bo-01)
- [BO-02 Test-driving a direct working solution](#bo-02)
- [BO-03 Unearthing a concept from differences](#bo-03)
- [BO-04 Refactor across cases in small steps](#bo-04)
- [BO-05 Separate responsibilities that repeatedly move together](#bo-05)
- [BO-06 Open a design at a demonstrated variation point](#bo-06)
- [BO-07 Choose how to construct the right object](#bo-07)
- [BO-08 Build a programming aesthetic](#bo-08)
- [BO-09 Use better boundaries to write better tests](#bo-09)

<a id="bo-01"></a>
### BO-01 · Recognizing a good enough solution

**Core and chapter summary.** The authors compare several implementations of the same song and expose the costs of clever compression and speculative generality. Their direct working version accepts repetition because the cases can be read and checked quickly. The right stopping point depends on what is known and what actually needs to change.

**Agent check.** Can a reader point to the current cases and predict every result? What present requirement justifies any additional design?

**Sample 1 [Preferred] — Keep a tiny stable distinction visible.**

```ruby
def dispatch_label(parcel_count)
  case parcel_count
  when 0 then "Nothing to send"
  when 1 then "1 parcel ready"
  else "#{parcel_count} parcels ready"
  end
end
```

**Sample 2 [Preferred] — Centralize a known shared rule when it affects several outputs.**

```ruby
def dispatch_ready?(parcel_count)
  parcel_count.positive?
end

show_dispatch_button = dispatch_ready?(parcel_count)
enqueue_dispatch = dispatch_ready?(parcel_count) && auto_dispatch
```

<a id="bo-02"></a>
### BO-02 · Test-driving a direct working solution

**Core and chapter summary.** Build up behavior through small examples. Choose cases that expose a meaningful boundary or a new fact about the problem. Keep expected results grounded in the requirement so the tests can survive a design change. Refactor after a working case gives you a stable point to return to.

**Agent check.** Would the next test force useful behavior? Can it fail for the right reason even if the private implementation changes?

**Sample 1 [Test fragment] — Start with a boundary the caller can observe.**

```ruby
def test_no_parcels_gives_empty_dispatch_message
  assert_equal "Nothing to send", dispatch_label(0)
end
```

**Sample 2 [Test fragment] — Add an adjacent case with a distinct rule.**

```ruby
def test_one_parcel_uses_singular_label
  assert_equal "1 parcel ready", dispatch_label(1)
end
```

<a id="bo-03"></a>
### BO-03 · Unearthing a concept from differences

**Core and chapter summary.** An actual new requirement reveals where existing code is hard to extend. Compare the cases and find a difference that can be named. Change one small piece at a time until the cases share a structure. Evaluate the new name against the problem's language before making it part of the design.

**Agent check.** Which variation did the requirement expose? Can you show an intermediate behavior-preserving step and the test that protects it?

**Sample 1 [Preferred] — Extract a difference where readers can see its meaning.**

```ruby
def package_word(quantity)
  quantity == 1 ? "parcel" : "parcels"
end
```

**Sample 2 [Preferred] — Keep the sentence structure in the rendering operation.**

```ruby
def loading_label(quantity)
  "#{quantity} #{package_word(quantity)} to load"
end
```

<a id="bo-04"></a>
### BO-04 · Refactor across cases in small steps

**Core and chapter summary.** Horizontal refactoring follows a single difference through multiple cases before moving to the next one. That makes it possible to find stable names, common expressions, and consistent defaults. A common interface earns trust when each implementation satisfies the same caller expectations.

**Agent check.** Did the extraction expose a shared shape? Can the same caller handle every variation without a special case for one return type?

**Sample 1 [Preferred] — Normalize the display contract for empty and ordinary counts.**

```ruby
def count_text(quantity)
  quantity.zero? ? "No" : quantity.to_s
end

def loading_label(quantity)
  "#{count_text(quantity)} #{package_word(quantity)} to load"
end
```

**Sample 2 [Preferred] — Choose a default based on the ordinary case.**

```ruby
def container_word(quantity)
  return "pallet" if quantity == 1

  "pallets"
end
```

<a id="bo-05"></a>
### BO-05 · Separate responsibilities that repeatedly move together

**Core and chapter summary.** When a set of methods repeatedly needs the same value and answers related questions, that value may represent a domain object. Extract the concept and keep the new object easy to understand. Immutability can simplify reasoning about values, and performance or caching decisions need evidence from the workload.

**Agent check.** What coherent concept owns these methods? Does extraction remove repeated inputs or knowledge from a caller?

**Sample 1 [Preferred] — A quantity can answer related presentation questions.**

```ruby
ParcelQuantity = Data.define(:count) do
  def wording
    "#{count} #{count == 1 ? "parcel" : "parcels"}"
  end
end
```

**Sample 2 [Preferred] — A new value represents a change without mutating the old one.**

```ruby
remaining = ParcelQuantity.new(4)
after_loading = remaining.with(count: remaining.count - 1)
```

<a id="bo-06"></a>
### BO-06 · Open a design at a demonstrated variation point

**Core and chapter summary.** Repeated conditionals can mean several objects should answer the same message differently. Separate the choice of which object to use from the behavior it supplies. Keep unsupported values and transitions explicit. The design succeeds when a real new variant requires a small change at the intended boundary.

**Agent check.** Which branching would disappear from callers? Can a new variant honor the same contract without weakening validation?

**Sample 1 [Preferred] — Select a policy once, with an explicit unsupported case.**

```ruby
handlers = { pickup: PickupWindow.new, delivery: DeliveryWindow.new }
window = handlers.fetch(fulfillment_type)
```

**Sample 2 [Preferred] — Callers use the shared operation without knowing the variant.**

```ruby
def scheduled_time(order, window:)
  window.next_time(after: order.ready_at)
end
```

<a id="bo-07"></a>
### BO-07 · Choose how to construct the right object

**Core and chapter summary.** A factory concentrates object selection. The chapter explores a range from a straightforward conditional to candidates that register themselves and participate in selection. Each step trades centralized visibility for extensibility. The appropriate choice depends on how many parties add types and how conflicts are resolved.

**Agent check.** Can a reader find the selection rule, see which variants exist, and predict what happens when none or several match?

**Sample 1 [Preferred] — Use an explicit map for a small set of application-owned choices.**

```ruby
def encoder_for(format)
  { csv: CsvEncoder, json: JsonEncoder }.fetch(format).new
end
```

**Sample 2 [Preferred] — Require a unique match for supplied independent candidates.**

```ruby
def select_rule(rules, shipment)
  matches = rules.select { |rule| rule.applies_to?(shipment) }
  raise ArgumentError, "Expected exactly one shipment rule" unless matches.one?

  matches.first
end
```

<a id="bo-08"></a>
### BO-08 · Build a programming aesthetic

**Core and chapter summary.** A change in the song's wording exposes responsibilities hidden in the original design. Start by describing what the caller wishes it could ask for. Extract the relevant role and move construction toward the boundary that chooses concrete implementations. Use the resulting messages to judge whether another object still knows too much.

**Agent check.** Can the caller express the work it wants in one meaningful message? Does it know the selected object's internals or construction details?

**Sample 1 [Preferred] — A formatter owns a complete rendering decision.**

```ruby
def dispatch_page(batches, renderer:)
  batches.map { |batch| renderer.render(batch) }.join("\n")
end
```

**Sample 2 [Preferred] — The composition point chooses the variant.**

```ruby
renderer = CompactBatchRenderer.new
page = dispatch_page(batches, renderer: renderer)
```

<a id="bo-09"></a>
### BO-09 · Use better boundaries to write better tests

**Core and chapter summary.** Once the design has useful roles, test the behavior owned by each role with focused examples. Keep integration coverage for composition. Remove duplicate assertions that merely restate work proven elsewhere, and make substitutes answer the actual role contract. Test signals should show why one layer failed.

**Agent check.** Which test proves the unit's behavior? Which proves real collaborators fit together? Does a fake faithfully answer the public contract?

**Sample 1 [Test fragment] — A small fake isolates the caller's ordering responsibility.**

```ruby
renderer = Object.new
def renderer.render(batch)
  batch.to_s.upcase
end

assert_equal "FIRST\nSECOND", dispatch_page(%w[first second], renderer: renderer)
```

**Sample 2 [Test fragment] — Keep one check with the real collaborator.**

```ruby
assert_equal "Batch A: 2 parcels", CompactBatchRenderer.new.render(batch)
```


<a id="po"></a>
## Practical Object-Oriented Design: An Agile Primer Using Ruby

Sandi Metz, second edition. The publisher’s sample grounds the early design and dependency material. Chapter outlines ground the later notes on interfaces, roles, inheritance, composition, and testing. [Publisher sample](https://ptgmedia.pearsoncmg.com/images/9780134456478/samplepages/9780134456478_Sample.pdf) · [Second edition chapter outline](https://www.oreilly.com/library/view/practical-object-oriented-design/9780134445588/)

### Chapter index

- [PO-01 Object-oriented design as the cost of change](#po-01)
- [PO-02 Classes with a single responsibility](#po-02)
- [PO-03 Manage dependencies](#po-03)
- [PO-04 Public interfaces and message-centered design](#po-04)
- [PO-05 Duck types and shared roles](#po-05)
- [PO-06 Use inheritance for real specialization](#po-06)
- [PO-07 Share role behavior with modules](#po-07)
- [PO-08 Compose objects around their roles](#po-08)
- [PO-09 Design tests that pay for themselves](#po-09)

<a id="po-01"></a>
### PO-01 · Object-oriented design as the cost of change

**Core and chapter summary.** Design matters because decisions about responsibilities and dependencies determine what a future change will cost. The book introduces objects and messages as tools for managing change. Design principles and patterns help reason about tradeoffs. The useful measure is how well the structure supports a real change.

**Agent check.** Name one realistic change and predict which files, interfaces, and tests must move with it. Can a simpler design support that change?

**Sample 1 [Preferred] — Name a responsibility in terms the caller already uses.**

```ruby
def invoice_due_on(invoice, terms:)
  terms.due_date_from(invoice.issued_on)
end
```

**Sample 2 [Preferred] — A stable call survives a real change in terms.**

```ruby
standard = NetTerms.new(days: 30)
expedited = NetTerms.new(days: 7)

invoice_due_on(invoice, terms: standard)
invoice_due_on(invoice, terms: expedited)
```

<a id="po-02"></a>
### PO-02 · Classes with a single responsibility

**Core and chapter summary.** A class should hold behavior that belongs together and changes for a related reason. Ask whether its purpose can be described in one sentence. Put calculations or transformations near the data and behavior they depend on. Isolate an awkward responsibility early enough to understand it, and extract it when the boundary is clear.

**Agent check.** Would two different business changes affect this class for unrelated reasons? Does a caller have to combine internal fields to perform a calculation the object could own?

**Sample 1 [Preferred] — Keep the total calculation with the values it uses.**

```ruby
LineItem = Data.define(:quantity, :unit_price_cents) do
  def subtotal_cents
    quantity * unit_price_cents
  end
end
```

**Sample 2 [Preferred] — Presentation can use the public subtotal directly.**

```ruby
def line_item_label(item)
  format("$%.2f", item.subtotal_cents / 100.0)
end
```

<a id="po-03"></a>
### PO-03 · Manage dependencies

**Core and chapter summary.** Metz's Gear example exposes the cost of knowing another class's name, constructor details, and argument order. Supplying the needed collaborator makes the dependency explicit. Isolate volatile APIs and choose the direction of dependence so routine changes stay local. Named inputs remove dependence on positional order where it matters.

**Agent check.** What must the object know about its collaborator? Can it depend on a smaller, stable operation and leave construction to the caller?

**Sample 1 [Contrast] — Illustrative starting point with construction inside calculation.**

The calculation also knows how to construct a partner-specific calendar and which arguments it takes. The second sample puts that knowledge at the composition point.

```ruby
def delivery_due_on(issue_date, region)
  calendar = PartnerCalendar.new(region, "business_days")
  calendar.advance(issue_date, days: 2)
end
```

**Sample 2 [Preferred] — A caller can supply a calendar with the required behavior.**

```ruby
def delivery_due_on(issue_date, calendar:)
  calendar.advance(issue_date, days: 2)
end

delivery_due_on(issue_date, calendar: regional_calendar)
```

<a id="po-04"></a>
### PO-04 · Public interfaces and message-centered design

**Core and chapter summary.** An interface expresses what another object promises to do. A caller should send a request in the language of the problem and let the receiver choose its method. Tracing a sequence of messages exposes hidden prerequisites and excessive navigation through object internals. Keep private implementation details out of public workflows.

**Agent check.** Can the operation be requested directly? Could the callee change its implementation without editing the calling sequence?

**Sample 1 [Contrast] — Illustrative caller that knows the receiver's internals.**

The caller reconstructs the subtotal from line items. A change to subtotal rules can require finding and updating callers as well as the order.

```ruby
order.lines.map { |line| line.quantity * line.unit_price_cents }.sum
```

**Sample 2 [Preferred] — Ask the receiver for the meaningful answer.**

```ruby
order.subtotal_cents
```

<a id="po-05"></a>
### PO-05 · Duck types and shared roles

**Core and chapter summary.** Unrelated objects can play the same role when they satisfy the same messages. Naming the role helps a reader see the contract behind different implementations. Use a shared protocol when the caller truly wants one operation. Verify the same argument and result semantics for each participant.

**Agent check.** Can the caller use each participant without checking its class or repairing an incompatible return value?

**Sample 1 [Preferred] — Two unrelated objects can supply a reference.**

```ruby
DispatchNotice = Data.define(:reference)
WarehouseTicket = Data.define(:reference, :warehouse_code)
records = [DispatchNotice.new("D-19"), WarehouseTicket.new("W-4", "A")]
records.map(&:reference)
```

**Sample 2 [Test fragment] — Check the contract through the role across both participants.**

```ruby
records.each do |record|
  assert_kind_of String, record.reference
  refute_empty record.reference
end
```

<a id="po-06"></a>
### PO-06 · Use inheritance for real specialization

**Core and chapter summary.** Inheritance is useful when variants share an actual abstraction and differ at well-defined points. A superclass can own an invariant workflow and subclasses can implement the variation. A subclass that disables inherited behavior or changes the caller's contract is a sign to revisit the abstraction.

**Agent check.** Can a caller substitute each subclass and get the same kind of result and guarantees? Are subclass hooks and their responsibilities visible?

**Sample 1 [Preferred] — The parent owns a stable public sequence.**

```ruby
class Exporter
  def export(rows)
    encode(rows).encode(Encoding::UTF_8)
  end
end
```

**Sample 2 [Preferred] — The subclass implements the promised variation.**

```ruby
class JsonExporter < Exporter
  private

  def encode(rows)
    JSON.generate(rows)
  end
end
```

<a id="po-07"></a>
### PO-07 · Share role behavior with modules

**Core and chapter summary.** A role can cut across a class hierarchy. A module can supply shared implementation for objects that fulfill that role. The host's required messages, method lookup order, and any overridable hooks are part of the design. Establish the role from concrete cases before extracting the common behavior.

**Agent check.** Can you state the required host methods and test the shared behavior in every host? Does inclusion override a method in a surprising place?

**Sample 1 [Preferred] — A focused role depends on a single named message.**

```ruby
module PrintableReference
  def reference_label
    "[#{reference}]"
  end
end
```

**Sample 2 [Preferred] — A host advertises the required message through its data.**

```ruby
PurchaseOrder = Data.define(:reference, :supplier) do
  include PrintableReference
end

PurchaseOrder.new("PO-8", "North Depot").reference_label
```

<a id="po-08"></a>
### PO-08 · Compose objects around their roles

**Core and chapter summary.** Composition combines independently meaningful pieces through their public interfaces. The book uses a bicycle and its parts to show how varying parts can be assembled without proliferating subclasses. The composition point selects the parts. Each object can answer the questions it owns.

**Agent check.** Can you swap one part without changing its neighbors or teaching the coordinator its internals? Is assembly visible to the reader?

**Sample 1 [Preferred] — The collection of parts supplies a meaningful answer.**

```ruby
class Parts
  def initialize(items)
    @items = items
  end

  def spares
    @items.select(&:spare?)
  end
end
```

**Sample 2 [Preferred] — Compose at the boundary that knows the selected parts.**

```ruby
parts = Parts.new([chain, tire, saddle])
kit = RepairKit.new(parts: parts)
```

<a id="po-09"></a>
### PO-09 · Design tests that pay for themselves

**Core and chapter summary.** Test public incoming queries by their results and commands by meaningful effects. For outgoing messages, focus on required side effects. A collaborator's internal queries usually belong in its own tests. Use test doubles for stable roles and a contract or integration check to keep the substitute honest.

**Agent check.** What promise breaks if this test fails? Can implementation change without breaking a test of an unchanged promise?

**Sample 1 [Test fragment] — Assert the public result of a calculation.**

```ruby
item = LineItem.new(quantity: 3, unit_price_cents: 200)

assert_equal 600, item.subtotal_cents
```

**Sample 2 [Test fragment] — Verify an outgoing command by the effect at the boundary.**

```ruby
notifier = RecordingNotifier.new
dispatch(order, notifier: notifier)

assert_equal [order.reference], notifier.dispatched_references
```


<a id="dp"></a>
## Design Patterns in Ruby

Russ Olsen, first edition. Chapter topics and tradeoffs draw on the publisher’s detailed contents and the author’s companion material. The original samples below use modern Ruby where useful and apply the patterns to independent examples. [Publisher and chapter contents](https://www.informit.com/store/design-patterns-in-ruby-9780321490452) · [Author’s companion repository](https://github.com/russolsen/design_patterns_in_ruby_code)

### Chapter index

- [DP-01 Recognize when a pattern solves the problem](#dp-01)
- [DP-02 Ruby essentials for implementing patterns](#dp-02)
- [DP-03 Template Method](#dp-03)
- [DP-04 Strategy](#dp-04)
- [DP-05 Observer](#dp-05)
- [DP-06 Composite](#dp-06)
- [DP-07 Iterator](#dp-07)
- [DP-08 Command](#dp-08)
- [DP-09 Adapter](#dp-09)
- [DP-10 Proxy](#dp-10)
- [DP-11 Decorator](#dp-11)
- [DP-12 Singleton and its alternatives](#dp-12)
- [DP-13 Factory Method and families of objects](#dp-13)
- [DP-14 Builder](#dp-14)
- [DP-15 Interpreter](#dp-15)
- [DP-16 Domain-specific languages](#dp-16)
- [DP-17 Metaprogramming to customize objects](#dp-17)
- [DP-18 Convention over configuration](#dp-18)
- [DP-19 Use patterns as design vocabulary](#dp-19)

<a id="dp-01"></a>
### DP-01 · Recognize when a pattern solves the problem

**Core and chapter summary.** The opening chapter frames patterns as ways to separate what varies from what stays fixed and to let callers work through an interface. Composition and delegation often keep a particular variation local. The cost of indirection still matters. Solve the current problem and revisit structure when a real requirement makes the variation clear.

**Agent check.** What change would this pattern make easier today? What does it cost a reader to find the behavior?

**Sample 1 [Preferred] — A direct branch keeps two small formats visible.**

```ruby
def export_extension(format)
  case format
  when :csv then ".csv"
  when :json then ".json"
  else raise ArgumentError, "Unsupported export format"
  end
end
```

**Sample 2 [Preferred] — Delegate when the format owns more than the extension.**

```ruby
def export_file(report, encoder:)
  ["#{report.slug}#{encoder.extension}", encoder.encode(report.rows)]
end
```

<a id="dp-02"></a>
### DP-02 · Ruby essentials for implementing patterns

**Core and chapter summary.** Classes, modules, objects, method calls, conditionals, blocks, and basic collections supply the building blocks. Ruby can express lightweight collaborations directly through ordinary objects or callables. A pattern needs its contract and responsibilities to be clear even when the language makes its implementation small.

**Agent check.** Can a plain Ruby value, block, or object represent the role? Does the call make its arguments and effect easy to read?

**Sample 1 [Preferred] — Create a simple value with named inputs.**

```ruby
Quote = Data.define(:provider, :price_cents)
quote = Quote.new(provider: "Local", price_cents: 350)
```

**Sample 2 [Preferred] — A block expresses one transformation at the point of use.**

```ruby
references = quotes.map do |quote|
  "#{quote.provider}:#{quote.price_cents}"
end
```

<a id="dp-03"></a>
### DP-03 · Template Method

**Core and chapter summary.** A base class controls the steps of an algorithm, with subclasses supplying specific steps or hooks. This keeps shared ordering in one place. It also makes subclasses depend on that workflow. A good hook has a narrow purpose, predictable inputs, and a small number of required behaviors.

**Agent check.** Which steps are invariant and which can vary? Can a subclass violate a necessary step or silently change ordering?

**Sample 1 [Preferred] — The base class owns the sequence.**

```ruby
class Importer
  def import(source)
    rows = parse(source)
    validate(rows)
    persist(rows)
  end
end
```

**Sample 2 [Preferred] — The subclass supplies a single format-specific step.**

```ruby
class CsvImporter < Importer
  private

  def parse(source)
    CSV.parse(source, headers: true)
  end
end
```

<a id="dp-04"></a>
### DP-04 · Strategy

**Core and chapter summary.** Strategy delegates a chosen part of a workflow to an interchangeable object or callable. The stable workflow decides when to call it and can stay unaware of its internal algorithm. Choose how a strategy receives context. Passing only the inputs needed makes the call easier to test and understand.

**Agent check.** Can every strategy use the same argument and return contract? Who selects the strategy, and can the workflow call it without checking its class?

**Sample 1 [Preferred] — A callable represents a small pricing variation.**

```ruby
weight_price = ->(grams) { 250 + ((grams + 99) / 100) * 25 }
pickup_price = ->(_grams) { 0 }
```

**Sample 2 [Preferred] — The caller supplies the selected pricing strategy.**

```ruby
def quote(parcel, pricing:)
  Quote.new(provider: parcel.provider, price_cents: pricing.call(parcel.weight_grams))
end
```

<a id="dp-05"></a>
### DP-05 · Observer

**Core and chapter summary.** An observer subscribes to changes or events from another object. This can keep the publisher independent of consumers, including optional ones. Notification timing, order, subscription lifetime, and error behavior affect the observable result. Make important effects explicit when a workflow's correctness depends on them.

**Agent check.** When does publication happen, which subscribers can run, and what happens if one fails? Can a reader locate subscribers?

**Sample 1 [Preferred] — Subscribe at an explicit composition point.**

```ruby
dispatch_events.subscribe(:parcel_labeled) do |event|
  metrics.increment(:labels_printed, warehouse: event.warehouse)
end
```

**Sample 2 [Preferred] — Publish a fact after the relevant operation succeeds.**

```ruby
label = label_printer.print(parcel)
dispatch_events.publish(:parcel_labeled, parcel_id: parcel.id, warehouse: label.warehouse)
```

<a id="dp-06"></a>
### DP-06 · Composite

**Core and chapter summary.** Composite lets a single item and a collection of items answer a common question. This is useful for genuinely recursive structures such as a group of groups. Define what operations both leaves and groups support. Consider empty groups, order, traversal cost, and cycles.

**Agent check.** Does the common operation make sense for both a leaf and a group? Can callers treat them consistently without discovering type-specific exceptions?

**Sample 1 [Preferred] — A leaf can report its own weight.**

```ruby
ParcelLeaf = Data.define(:weight_grams)
```

**Sample 2 [Preferred] — A group can report the total through the same message.**

```ruby
ParcelGroup = Data.define(:children) do
  def weight_grams
    children.sum(&:weight_grams)
  end
end

ParcelGroup.new([ParcelLeaf.new(200), ParcelLeaf.new(500)]).weight_grams
```

<a id="dp-07"></a>
### DP-07 · Iterator

**Core and chapter summary.** An iterator lets readers traverse a collection without knowing its representation. Ruby supports an internal iterator that yields to a block and an external enumerator that a caller advances. Use the simpler form unless the caller needs to pause, resume, or coordinate traversal.

**Agent check.** What does each iteration yield? Does the caller need a block-driven pass or independent control over advancement?

**Sample 1 [Preferred] — Use the usual internal iterator for a complete pass.**

```ruby
parcels.each do |parcel|
  manifest.add(parcel.reference)
end
```

**Sample 2 [Preferred] — Use explicit advancement when consuming in pairs.**

```ruby
left = left_records.each
right = right_records.each
pair = [left.next, right.next]
compare_records(*pair)
```

<a id="dp-08"></a>
### DP-08 · Command

**Core and chapter summary.** A command represents an action as something that can be passed, recorded, or scheduled. The receiving workflow can own execution while the command owns the action's arguments and behavior. Delayed or retried commands need a stable payload, clear error behavior, and repeat-safe semantics where required.

**Agent check.** Does the action genuinely need to be passed or scheduled? If repeated or interrupted, what durable effects can it create?

**Sample 1 [Preferred] — A callable carries an in-process operation.**

```ruby
write_manifest = -> { cache.write(cache_key, encoded_manifest) }
write_manifest.call
```

**Sample 2 [Rails fragment] — Persist the stable input when the operation crosses a process.**

```ruby
class PrintLabelJob < ApplicationJob
  def perform(parcel_id)
    Parcel.find(parcel_id).print_label_once!
  end
end
```

<a id="dp-09"></a>
### DP-09 · Adapter

**Core and chapter summary.** An adapter presents the interface an application expects while translating to a collaborator with a different interface. The adapter can own conversions, response mapping, and error translation. The callers can stay in their own vocabulary. Use the boundary to isolate genuine incompatibility.

**Agent check.** What translation is owned here? Are units, results, and failures preserved or intentionally mapped?

**Sample 1 [Preferred] — Hide a partner's units behind the application contract.**

```ruby
class CarrierRates
  def initialize(client)
    @client = client
  end

  def quote_cents(weight_grams:)
    @client.price_for_kilograms(weight_grams / 1000.0).amount_cents
  end
end
```

**Sample 2 [Preferred] — Callers use the application vocabulary.**

```ruby
total_cents = carrier_rates.quote_cents(weight_grams: parcel.weight_grams)
```

<a id="dp-10"></a>
### DP-10 · Proxy

**Core and chapter summary.** A proxy stands in for another object to control access, defer expensive creation, or mediate communication. It generally preserves the visible contract while changing how access happens. Hidden network calls and authorization rules deserve special attention because a familiar method name can conceal new cost or effects.

**Agent check.** Can callers use the proxy through the expected interface? Which methods are mediated, and how are denied access and lazy failures surfaced?

**Sample 1 [Preferred] — Check access before delegating the read.**

```ruby
class ProtectedReport
  def initialize(report, access:)
    @report = report
    @access = access
  end

  def rows
    @access.require!(:read_report)
    @report.rows
  end
end
```

**Sample 2 [Preferred] — A lazy proxy keeps loading behind a small query surface.**

```ruby
class DeferredRows
  def initialize(&load_rows)
    @load_rows = load_rows
  end

  def rows
    @rows ||= @load_rows.call
  end
end
```


<a id="dp-11"></a>
### DP-11 · Decorator

**Core and chapter summary.** A decorator wraps an object to add behavior while preserving its useful interface. This permits combinations without a subclass for every combination. Wrapping order matters when several decorators change results or effects. A small explicit public interface keeps the chain easier to follow.

**Agent check.** Which behavior was added and which contract remains the same? Can callers see the order of wrappers when order matters?

**Sample 1 [Preferred] — Add timing to one operation with the same signature.**

```ruby
class TimedEncoder
  def initialize(encoder, metrics:)
    @encoder = encoder
    @metrics = metrics
  end

  def encode(rows)
    @metrics.time(:encode_report) { @encoder.encode(rows) }
  end
end
```

**Sample 2 [Preferred] — Assemble decorators at the point that chooses them.**

```ruby
encoder = TimedEncoder.new(CsvEncoder.new, metrics: metrics)
encoded = encoder.encode(rows)
```

<a id="dp-12"></a>
### DP-12 · Singleton and its alternatives

**Core and chapter summary.** Singleton supplies one instance with a shared access point. That can represent a true shared resource. It can also hide dependencies and couple tests, requests, and threads through global state. Scope a resource to the actual lifetime and pass it explicitly when callers benefit from seeing the dependency.

**Agent check.** Why must there be one instance, and is that one per process, request, or whole system? How will tests isolate it?

**Sample 1 [Preferred] — An explicit shared instance can be assembled once for this process.**

```ruby
rates = CarrierRates.new(partner_client)
quote_service = QuoteService.new(rates: rates)
renewal_service = RenewalService.new(rates: rates)
```

**Sample 2 [Preferred] — Ruby's singleton mechanism makes the lifetime process-local.**

```ruby
require "singleton"

class RuntimeStamp
  include Singleton

  attr_reader :started_at

  def initialize
    @started_at = Time.now.freeze
  end
end
```

<a id="dp-13"></a>
### DP-13 · Factory Method and families of objects

**Core and chapter summary.** Factories separate the decision about which objects to create from the code that uses them. A Factory Method can let a subtype provide a product. An object or mapping can select products without tying callers to a hierarchy. When several products must match, construct them together at the boundary that knows the family.

**Agent check.** Can a reader find the selection rule and see how related products stay compatible? Is the factory doing more than forwarding new?

**Sample 1 [Preferred] — Choose from an explicit set of supported constructors.**

```ruby
def build_encoder(format)
  { csv: CsvEncoder, json: JsonEncoder }.fetch(format).new
end
```

**Sample 2 [Preferred] — Provide a family together when the reader and writer must agree.**

```ruby
ReportFormat = Data.define(:reader, :writer)
csv_format = ReportFormat.new(CsvReportReader.new, CsvReportWriter.new)
```

<a id="dp-14"></a>
### DP-14 · Builder

**Core and chapter summary.** A builder separates assembly of a multi-part object from the completed result. It can express optional steps and validate the finished object before exposing it. For a simple fixed object, a constructor with named inputs is often easier. The builder should make required steps visible and prevent incomplete results.

**Agent check.** Which construction states can occur? When does validation run, and can anyone observe or use a half-built result?

**Sample 1 [Preferred] — A few required values fit a direct constructor.**

```ruby
manifest = Manifest.new(reference: reference, parcels: parcels)
```

**Sample 2 [Preferred] — Use an explicit builder for repeated construction choices.**

```ruby
manifest = ManifestBuilder.build(reference: reference) do |builder|
  parcels.each { |parcel| builder.add(parcel) }
  builder.insure_to(50_000) if insured
end
```

<a id="dp-15"></a>
### DP-15 · Interpreter

**Core and chapter summary.** An interpreter represents a small language and evaluates it. Expressions can be modeled as trees of objects with a common evaluation operation. This is useful for a real grammar with composed expressions. A small list of allowed filters may need only data and ordinary code. Separate parsing from evaluation at untrusted input boundaries.

**Agent check.** What is the grammar, how does unknown input fail, and can evaluation be limited to the allowed operations?

**Sample 1 [Preferred] — One expression owns one predicate.**

```ruby
MinimumWeight = Data.define(:grams) do
  def matches?(parcel)
    parcel.weight_grams >= grams
  end
end
```

**Sample 2 [Preferred] — A composite expression evaluates children through the shared contract.**

```ruby
AllFilters = Data.define(:filters) do
  def matches?(parcel)
    filters.all? { |filter| filter.matches?(parcel) }
  end
end
```

<a id="dp-16"></a>
### DP-16 · Domain-specific languages

**Core and chapter summary.** A DSL gives a recurring domain problem a concise vocabulary. Internal DSLs use Ruby's own syntax, blocks, and objects. Their main value is making declarations express a stable concept clearly. Keep error messages and the reader's path to implementation clear. Use a representation that fits who supplies the input.

**Agent check.** Is there enough repetition and stable vocabulary to justify the DSL? How are unknown declarations, scope, and errors handled?

**Sample 1 [Preferred] — Begin with explicit data when it describes the whole rule.**

```ruby
manifest_fields = {
  reference: { required: true },
  destination: { required: true }
}
```

**Sample 2 [Preferred] — A narrow internal DSL can keep repeated declarations readable.**

```ruby
ManifestSchema.define do |schema|
  schema.field :reference, required: true
  schema.field :destination, required: true
end
```

<a id="dp-17"></a>
### DP-17 · Metaprogramming to customize objects

**Core and chapter summary.** Ruby can add behavior to a single object, extend it with a module, or define methods dynamically. This can represent a genuine variation without many near-identical classes. It can also make behavior depend on construction or load order. Keep generation bounded and visible, and check whether a simple collaborator would be easier.

**Agent check.** Where is the behavior attached, who can observe it, and can introspection or a test reveal the public interface?

**Sample 1 [Preferred] — Extend one object when a role truly belongs only to that instance.**

```ruby
preview = ExportPreview.new
preview.extend(SampleWatermark)
```

**Sample 2 [Preferred] — An explicit policy is easy to locate and replace.**

```ruby
preview = ExportPreview.new(watermark: SampleWatermarkPolicy.new)
```

<a id="dp-18"></a>
### DP-18 · Convention over configuration

**Core and chapter summary.** A reliable default reduces repeated setup and helps readers predict where things live. Rails exemplifies predictable names and locations. A custom convention earns its place when users can discover the rule, see how to override it, and get a useful error when discovery fails.

**Agent check.** What default does a reader expect? Where can the reader see an exception and determine what the framework actually loads?

**Sample 1 [Rails fragment] — Use conventional Rails routing when the operation is a resource action.**

```ruby
Rails.application.routes.draw do
  resources :parcels, only: [:index, :show]
end
```

**Sample 2 [Rails fragment] — Use an explicit route for a meaningful exception.**

```ruby
Rails.application.routes.draw do
  post "parcels/:id/reprint_label", to: "parcel_labels#create", as: :parcel_label
end
```

<a id="dp-19"></a>
### DP-19 · Use patterns as design vocabulary

**Core and chapter summary.** The conclusion closes a catalog of tradeoffs. Treat the names as a way to discuss recurring design problems and the shape of a solution. Ruby often supplies a small expression of the pattern. Judge the final code through an actual caller and a real change rather than the presence of a named structure.

**Agent check.** Can you describe the problem and the benefit in domain terms? If the named pattern disappears, what concrete work becomes harder?

**Sample 1 [Preferred] — An ordinary constructor is enough when there is one known collaborator.**

```ruby
summary = DispatchSummary.new(parcels: parcels)
```

**Sample 2 [Preferred] — A real second renderer gives the variation a concrete purpose.**

```ruby
renderer = destination == :terminal ? PlainSummary.new : HtmlSummary.new
renderer.render(summary)
```


<a id="rt"></a>
## Ruby on Rails Tutorial

Michael Hartl, eighth edition for Rails 8. Chapter order and topic coverage follow the author’s eighth-edition contents and public material. The signup test discussion is also grounded in the publisher’s public seventh-edition chapter excerpt. The snippets apply the lessons to independent Rails examples. Authentication examples assume the appropriate framework configuration and are fragments of the larger flows. [Eighth edition contents](https://www.learnenough.com/ruby-on-rails-8th-edition-tutorial) · [Public signup chapter excerpt](https://ptgmedia.pearsoncmg.com/images/9780138049843/samplepages/9780138049843_Sample.pdf) · [Rails security guide](https://guides.rubyonrails.org/security.html) · [Rails secure password API](https://api.rubyonrails.org/classes/ActiveModel/SecurePassword/ClassMethods.html)

### Chapter index

- [RT-01 From a new Rails app to a verified deployment](#rt-01)
- [RT-02 The toy app and resource conventions](#rt-02)
- [RT-03 Pages and the first test cycle](#rt-03)
- [RT-04 Ruby idioms in Rails](#rt-04)
- [RT-05 Layouts, partials, and navigation](#rt-05)
- [RT-06 Modeling records and validating data](#rt-06)
- [RT-07 Sign-up as a complete workflow](#rt-07)
- [RT-08 Basic login, identity, and logout](#rt-08)
- [RT-09 Remembered login and revocation](#rt-09)
- [RT-10 Updating and deleting with authorization](#rt-10)
- [RT-11 Account activation](#rt-11)
- [RT-12 Password reset](#rt-12)
- [RT-13 User-owned posts, feeds, and attachments](#rt-13)
- [RT-14 Following and directional relationships](#rt-14)

<a id="rt-01"></a>
### RT-01 · From a new Rails app to a verified deployment

**Core and chapter summary.** The first chapter connects environment setup, Rails conventions, version control, and deployment through a tiny running application. A small vertical slice proves the app boots and the request reaches the expected response. Record runtime versions and use a repeatable smoke check so another developer can tell whether setup worked.

**Agent check.** Can a reader start the app with the declared runtime and verify one real request? Is local setup distinguished from a hosted deployment check?

**Sample 1 [Rails fragment] — A minimal route to a named controller action.**

```ruby
Rails.application.routes.draw do
  root "welcome#show"
end
```

**Sample 2 [Rails test fragment] — Verify the real route through Rails.**

```ruby
def test_welcome_page_is_reachable
  get root_path

  assert_response :success
  assert_select "h1", "Welcome"
end
```

<a id="rt-02"></a>
### RT-02 · The toy app and resource conventions

**Core and chapter summary.** Scaffolding demonstrates how a Rails resource connects routes, controllers, views, models, and persistence. Associations reveal relationships between records. The quick scaffold is a useful teaching tool. Actual application behavior still needs decisions about exposed actions, validation, access, and the meaning of relationships.

**Agent check.** Does the requested behavior fit a resource action? Which generated actions and associations actually belong in the application?

**Sample 1 [Rails fragment] — Declare the operations a caller can use.**

```ruby
Rails.application.routes.draw do
  resources :books, only: [:index, :show, :create]
end
```

**Sample 2 [Rails fragment] — Name a meaningful record relationship.**

```ruby
class Author < ApplicationRecord
  has_many :books, inverse_of: :author
end

class Book < ApplicationRecord
  belongs_to :author, inverse_of: :books
end
```

<a id="rt-03"></a>
### RT-03 · Pages and the first test cycle

**Core and chapter summary.** A small page introduces routes, controller actions, and views. Begin with a failing check for the page or its useful content, implement the minimum behavior, and then reorganize under that check. Common layout belongs in a shared place when pages genuinely share it.

**Agent check.** Can a reader see what the page should display and why the test would fail if the route or output were wrong?

**Sample 1 [Rails fragment] — Route a named page explicitly.**

```ruby
Rails.application.routes.draw do
  get "help", to: "pages#help", as: :help
end
```

**Sample 2 [Rails test fragment] — Verify the request and an identifying piece of output.**

```ruby
def test_help_has_a_clear_heading
  get help_path

  assert_response :success
  assert_select "h1", "Help"
end
```

<a id="rt-04"></a>
### RT-04 · Ruby idioms in Rails

**Core and chapter summary.** The tutorial connects Ruby methods, blocks, arrays, hashes, symbols, and inheritance to code encountered in Rails. A helper can make presentation logic easier to read. Its name and input contract should be clear outside the original template. Use helpers for formatting and rendering decisions.

**Agent check.** Can the helper be read independently? Does it need hidden controller state or knowledge of how the record was fetched?

**Sample 1 [Rails fragment] — Pass the presentation inputs explicitly.**

```ruby
module PageTitlesHelper
  def page_title(section)
    [section.presence, "Library"].compact.join(" · ")
  end
end
```

**Sample 2 [Rails fragment] — Call a helper with an obvious value in view context.**

```ruby
content_for(:title, page_title("Reading list"))
```

<a id="rt-05"></a>
### RT-05 · Layouts, partials, and navigation

**Core and chapter summary.** Shared layouts and partials make a common page structure maintainable. Named routes keep navigation coupled to Rails' route definitions. A view fragment is easier to understand when it receives the locals it uses. Verify important links or structure through a rendered page.

**Agent check.** What does the fragment require and where are those values passed? Will a route change force edits to hard-coded URLs?

**Sample 1 [Rails fragment] — Give a partial an explicit local.**

```ruby
render partial: "books/book", locals: { book: featured_book }
```

**Sample 2 [Rails test fragment] — Test that navigation points to the declared route.**

```ruby
get root_path
assert_select "a[href=?]", books_path, "Books"
```

<a id="rt-06"></a>
### RT-06 · Modeling records and validating data

**Core and chapter summary.** Migrations define durable structure and models express expected attributes and relationships. Rails validations provide feedback at the model boundary. Database constraints enforce invariants across writers and concurrent requests. Add credentials through the framework's established mechanisms when the app needs them.

**Agent check.** What belongs in validation, what must the database enforce, and what happens with concurrent or non-model writes?

**Sample 1 [Rails fragment] — A model reports a useful validation error.**

```ruby
class LibraryCard < ApplicationRecord
  validates :number, presence: true, uniqueness: true
end
```

**Sample 2 [Rails fragment] — A migration makes the invariant durable.**

```ruby
class RequireUniqueLibraryCardNumbers < ActiveRecord::Migration[8.0]
  def change
    change_column_null :library_cards, :number, false
    add_index :library_cards, :number, unique: true
  end
end
```

<a id="rt-07"></a>
### RT-07 · Sign-up as a complete workflow

**Core and chapter summary.** The sign-up chapter connects a resource route, form parameters, validation, record creation, and response. The same action must make sense for valid and invalid input. Strong parameters limit the attributes a caller can set. Integration tests can show whether a rejected submission wrote a record.

**Agent check.** Can you trace the allowed inputs, success response, validation failure, and persisted effect from the request? Do both outcomes have coverage?

**Sample 1 [Rails fragment] — Handle valid and invalid creation explicitly.**

```ruby
def create
  @member = Member.new(params.expect(member: [:name, :email, :password]))
  if @member.save
    redirect_to @member
  else
    render :new, status: :unprocessable_entity
  end
end
```

**Sample 2 [Rails test fragment] — Exercise invalid input through the public endpoint.**

```ruby
assert_no_difference "Member.count" do
  post members_path, params: { member: { name: "", email: "bad", password: "short" } }
end
assert_response :unprocessable_entity
```

<a id="rt-08"></a>
### RT-08 · Basic login, identity, and logout

**Core and chapter summary.** A session connects an authenticated identity to later requests. The login path verifies credentials, changes session state, and communicates success or failure. Logout clears the authenticated context. Session identity and authentication failure deserve explicit coverage. Follow the application's established session mechanism.

**Agent check.** Where is identity established and cleared? Does login renew the session and do invalid credentials leave the caller unauthenticated?

**Sample 1 [Rails fragment] — Establish identity after verification and rotate the session.**

```ruby
def create
  member = Member.authenticate_by(email: params[:email], password: params[:password])
  return render :new, status: :unprocessable_entity unless member

  reset_session
  session[:member_id] = member.id
  redirect_to member
end
```

**Sample 2 [Rails test fragment] — Check logout at a protected entry point.**

```ruby
delete session_path
get reading_list_path

assert_redirected_to new_session_path
```

<a id="rt-09"></a>
### RT-09 · Remembered login and revocation

**Core and chapter summary.** Persistent login extends identity beyond a browser session. The tutorial distinguishes the browser credential from the server-side verifier and exercises remembered behavior in tests. Persistence should be opt-in where the flow calls for it. Expiry, restoration, and revocation are part of the public behavior.

**Agent check.** Where does the credential live, how long is it valid, and what makes an old credential stop working? Is the credential kept out of logs?

**Sample 1 [Rails fragment] — Use a scoped expiring credential for an existing login record.**

```ruby
class Login < ApplicationRecord
  generates_token_for :remember, expires_in: 14.days
end

cookies.signed[:remember_login] = {
  value: login.generate_token_for(:remember),
  expires: 14.days.from_now, httponly: true, secure: true, same_site: :lax
}
```

**Sample 2 [Rails test fragment] — Verify that server-side revocation invalidates an old token.**

```ruby
token = login.generate_token_for(:remember)
login.destroy!

assert_nil Login.find_by_token_for(:remember, token)
```

<a id="rt-10"></a>
### RT-10 · Updating and deleting with authorization

**Core and chapter summary.** Update and delete operations bring authentication and record-level permission into the same request. Authentication identifies the caller. Authorization determines which record or action the caller can use. Scope ordinary writes to owned records and handle privileged paths explicitly. A rejected request should leave the target unchanged.

**Agent check.** Can a different signed-in user send the same request with another ID? Does the test check the stored result as well as the response?

**Sample 1 [Rails fragment] — Scope the mutation through the caller's allowed records.**

```ruby
def update
  @book = current_member.books.find(params[:id])
  if @book.update(params.expect(book: [:title]))
    redirect_to @book
  else
    render :edit, status: :unprocessable_entity
  end
end
```

**Sample 2 [Rails test fragment] — Test that another member cannot change the record.**

```ruby
original_title = other_members_book.title
patch book_path(other_members_book), params: { book: { title: "Changed" } }

assert_response :not_found
assert_equal original_title, other_members_book.reload.title
```

<a id="rt-11"></a>
### RT-11 · Account activation

**Core and chapter summary.** Activation proves control of a contact channel before an account can be used. The chapter links a purpose-specific token, email delivery, verification, and a durable state transition. Keep invalid and already-used outcomes deliberate, and keep token data out of logs. The activation rule should be visible at the point access is granted.

**Agent check.** What makes a token valid, when does it expire, and can it be reused after activation? Which access path checks activation?

**Sample 1 [Rails fragment] — Bind a purpose-specific token to activation state.**

```ruby
class Member < ApplicationRecord
  generates_token_for :activation, expires_in: 1.day do
    activated_at.present?
  end
end
```

**Sample 2 [Rails test fragment] — Prove that successful activation invalidates the old token.**

```ruby
token = member.generate_token_for(:activation)
member.update!(activated_at: Time.current)

assert_nil Member.find_by_token_for(:activation, token)
```

<a id="rt-12"></a>
### RT-12 · Password reset

**Core and chapter summary.** A reset flow requests help, sends a time-limited credential, verifies it, and changes the password. Keep the request response consistent across known and unknown addresses. Use an established password hashing and token API. Test expired and reused tokens and consider invalidation of other logged-in sessions.

**Agent check.** Does the public response expose whether an account exists? Are the token's purpose, lifetime, invalidation, and failure visible?

**Sample 1 [Rails fragment] — Use the Rails secure-password contract and its reset token in a mailer.**

```ruby
class Member < ApplicationRecord
  has_secure_password
end

token = member.password_reset_token
PasswordMailer.reset(member, token).deliver_later
```

**Sample 2 [Rails test fragment] — Changing the password invalidates the previous reset credential.**

```ruby
old_token = member.password_reset_token
member.update!(password: new_password, password_confirmation: new_password)

assert_nil Member.find_by_password_reset_token(old_token)
```

<a id="rt-13"></a>
### RT-13 · User-owned posts, feeds, and attachments

**Core and chapter summary.** The chapter uses user-owned posts to bring associations, queries, rendering, pagination, authorization, and attachments together. A controller should derive ownership from authenticated context. Feed queries need a deliberate order and loading plan. Attachments require type, size, and access decisions appropriate to the app.

**Agent check.** Who owns the new record? Is the feed bounded and ordered? How do attachment checks and access match the actual use?

**Sample 1 [Rails fragment] — Build a new note through its owner.**

```ruby
note = current_member.notes.build(params.expect(note: [:body]))
note.save!
```

**Sample 2 [Rails fragment] — Select a bounded page with deterministic ordering and eager loading.**

```ruby
notes = current_member.notes
  .includes(:member)
  .order(created_at: :desc, id: :desc)
  .limit(25)
```

<a id="rt-14"></a>
### RT-14 · Following and directional relationships

**Core and chapter summary.** A relationship record represents a directed connection between two records of the same type. Meaningful association names tell the reader which side of the relationship they are traversing. An explicit feed query can combine the reader's own posts with followed authors' posts. Check the direction, scoping, uniqueness, and removal behavior.

**Agent check.** Can a reader tell follower from followed at the call site? Do database constraints and tests protect duplicates and reverse-direction mistakes?

**Sample 1 [Rails fragment] — Name each side of the relationship with its role.**

```ruby
class Subscription < ApplicationRecord
  belongs_to :subscriber, class_name: "Member"
  belongs_to :publisher, class_name: "Member"
end
```

**Sample 2 [Rails fragment] — Combine two compatible relations for the feed.**

```ruby
followed_ids = Subscription.where(subscriber: current_member).select(:publisher_id)
mine = Note.where(member_id: current_member.id)
followed = Note.where(member_id: followed_ids)
feed = mine.or(followed).order(created_at: :desc, id: :desc).limit(25)
```
