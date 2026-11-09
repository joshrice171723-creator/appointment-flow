# Project motto

**Know at a glance, and understand in a click**

Use this principle when designing, building, and reviewing each view. Identify the first question its user needs answered. Make the answer visible on the main screen and put the reason, evidence, or next action one click away.

## Keep the system explainable

A small system with clear, well-reasoned decisions beats a large one reviewers cannot follow. Use the smallest complete fix for a demonstrated requirement or defect. Do not add features or layers just to raise a private audit score. Keep the two databases and the SELECT-only PMS boundary intentional and easy to trace. Write decisions in plain language so Joshua can review, challenge, and explain each choice.

## Supported display

Target standard desktop monitors. Mobile and tablet layouts are outside this take-home's scope; do not add dedicated small-screen styles or treat mobile testing as an unfinished requirement. Check the desktop layout at 1366×768 and 1920×1080. Preserve keyboard access, browser zoom, and reduced-motion support.

## Product copy

Use plain screen titles, labels, status messages, and instructions that help people use the app. For example, call the workspace chooser **Workspaces**.

Add promotional hero copy, taglines, slogans, product pitches, or decorative filler only when the user explicitly requests that kind of copy for that screen. Requests to design, redesign, or polish a screen call for functional copy by default.

Before handing off UI work, review every new or changed user-visible string. Keep it if it helps someone understand where they are, what happened, or what they can do next. Remove unsolicited promotional or decorative text and flag it in review.

## Examiner experience

This is a disposable assessment with synthetic data. Keep setup and the walkthrough direct. Do not add reviewer passwords, access tokens, typed confirmation phrases, or extra entry gates unless Joshua explicitly requests them or the brief requires them. Preserve source permissions and ordinary request protection without burdening the examiner.


## Human-readable code is a required outcome

- Do not describe code as clean or readable solely because tests pass, files shrink, SQL disappears, or models/services/serializers exist.
- Name the concrete comprehension problem before refactoring. Demonstrate the before/after path for an actual behavior; remove superseded code.
- Keep each business rule with an obvious owner. Response serializers format results; they must not hide recipient or permission decisions. Do not immediately flatten domain records into undocumented hashes for internal workflow use.
- Make inputs, units, outputs, and transaction ownership apparent. Prefer meaningful keyword arguments where positional meanings are unclear. Avoid passing an entire coordinator into a child service that delegates back to it.
- Extract only when it reduces the reader's working knowledge or change burden. Do not create forwarding classes or enforce arbitrary method/file-length limits.
- Treat readable tests and fixtures as part of maintainability. Report automated checks separately from human comprehension and Joshua's acceptance; never invent a human review result.
