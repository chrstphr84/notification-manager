# Specification: rule-engine

Status: **Approved by the owner on 2026-12-08, with newest-first relevance clarified.** Depends on `app-shell`, as recorded in the approved capability map. This document specifies the first preview-only slice; it does not authorize automatic actions or a live capture integration.

## Objective and scope

Let the owner understand which items retention rules would retain or mark as cleanup candidates, and why, before considering any action. Implement an original Swift 6 metadata evaluator and an in-memory playground using synthetic items only. Support keep-last-N, age limits, and explicitly configured source-specific supersession.

Success means reproducible, explained previews with conservative handling of missing metadata. A cleanup candidate is a removal-rule match, not proof that an item can safely be dismissed. Newer notifications are more relevant by default: retention keeps the newest items, age rules target older items, and supersession targets an older status only when a strictly newer configured successor exists. Newness alone never makes an item a cleanup candidate. Existing probe results are structural observations; 225 Accessibility elements are not 225 notifications. No adapter may turn those counts into captured items.

Implementation has begun under the approved plan; see tasks/rule-engine/todo.md for checkpoint evidence. Remaining shell/probe platform QA stays open; this document does not complete it. Existing tasks/plan.md and tasks/todo.md retain their current scope.

## User experience

Add a Rules tab to the existing main window and a corresponding menu command. Keep About separate. Clearly label the tab “Sample data — preview only.” Start empty. Provide explicit Load Sample Items, Preview, and Reset controls. Loading or editing does not evaluate automatically.

Offer a small rule editor: enabled toggle, exact source picker, rule type, and its bounded parameters. Default new rules to disabled. Keep-last-N defaults to 10; age defaults to 24 hours; supersession requires an explicit older-kind/newer-kind pair. No general expression language or text matching.

Show each sample item, its verdict, and the rule-specific reasons. Show “Cleanup candidates,” “Kept,” and “Insufficient metadata” totals. Never use “candidate” alone in user-facing text. Present sample items newest first within each source, with unknown or invalid timestamps last; explain that the newest N are retained by keep-last-N. Explain that keeping an item under one rule does not protect it from a different matching rule. Display invalid configuration as an error, with no current preview.

Edits, loading, or reset invalidate and clear previous results. Global pause blocks preview admission and discards an in-flight result. Resume never evaluates automatically. Closing the main window or leaving Rules cancels evaluation and clears its results; synthetic items and rule edits may remain in memory until Reset or app termination. Reset clears both. No persistence in this slice.

Use native controls, keyboard navigation, accessible labels and selectable explanations. Do not rely on color alone. There is no Apply button, automatic-action switch, permission prompt, or cleanup success message.

## Metadata boundary

Use immutable Sendable values. A request contains items, rules, an explicit reference instant, and a generation identifier used to reject stale results. The evaluator takes time as input; it never reads the clock internally.

Each item has an exact source ID, an item ID unique within that source, an optional confirmed absolute timestamp, an optional kind token, and an optional correlation key. Source plus item ID is the composite identity. The same item ID in another source is allowed; duplicate composite identities reject the entire request.

IDs and present kind/key tokens are nonempty opaque strings, at most 128 UTF-8 bytes, compared exactly without trimming, case folding, or localized comparison. Absent optional values are represented explicitly. Display labels belong to the synthetic fixture/UI layer and never affect matching. Do not retain notification bodies, URLs, AX references or external paths in the evaluator.

Future providers must establish trustworthy source/item identity and timestamp semantics before supplying items. The evaluator cannot prove metadata provenance. This slice supplies original synthetic fixtures only; it does not import JSON, probe exports, notifications or files.

Return typed validation errors or an immutable preview containing each item’s verdict and per-rule outcomes. Rule outcomes distinguish matching, not matching, not applicable and insufficient metadata. Reasons identify the rule, relevant cutoff/rank or successor identity, and missing fields. No executor, action callback or external mutation belongs in this interface.

## Rule semantics

All enabled rules evaluate the same original snapshot. No rule removes items before another rule runs. Rule IDs are unique and nonempty under the same token bounds. Return engine results sorted by source ID then item ID, and explanations by rule ID, using stable ordinal comparison. This canonical result order is distinct from the UI’s newest-first presentation. Input order must not change results.

### Keep-last-N

Scope each rule to exactly one source. N is an integer from 1 through 1,000; zero is invalid. Rank items with confirmed, finite timestamps no later than the reference instant by timestamp descending, then item ID ascending for equal times. Retain the first N newest items; mark only the remaining older items as cleanup candidates. Equal-time item-ID ordering provides reproducibility, not a claim of greater relevance. Missing, nonfinite or future timestamps are insufficient metadata and excluded from ranking. Items in other sources are not applicable.

### Age limit

Scope each rule to exactly one source. Duration is a finite number of seconds from 60 through 31,536,000 inclusive (365 fixed 24-hour days). Mark as a cleanup candidate only when timestamp is strictly earlier than reference instant minus duration. The exact boundary is kept. Missing, nonfinite or future timestamps are insufficient metadata. Use absolute elapsed time; do not parse localized relative notification text or infer calendar dates across daylight-saving changes.

### Source-specific supersession

Configure one source, an older kind, and a newer kind. An item of the older kind is a candidate only when a different item of the newer kind has the same nonempty correlation key and source, and a strictly later confirmed timestamp no later than the reference instant. Equal timestamps never supersede. If multiple successors qualify, explain the newest, with item ID ascending as tie-breaker.

Missing kind, correlation key or a valid timestamp on a potentially older item is insufficient metadata. A known different kind is not applicable. A valid older item without a qualifying successor does not match. Incomplete potential successors cannot establish a match. Never infer status order or correlation from display text. A successor remains evidence from the original snapshot even if another rule also nominates it. Explicitly configured equal older/newer kinds are allowed; strictly increasing timestamps still apply.

### Combining rules and invalid input

An item is a **cleanup candidate** if any enabled rule matches; include every matching rule and expose other rule outcomes. Otherwise it is **ineligible** if any applicable rule has insufficient metadata, or **kept** if all applicable rules are evaluable and do not match. No enabled/applicable rules means kept, with an explicit explanation. Disabled rules have no effect. Insufficient metadata in one rule cannot manufacture a match or erase a match independently established by another rule.

Reject the entire request for invalid configuration, duplicate identities, invalid required tokens, an invalid reference instant, or exceeded input bounds. Do not silently clamp, truncate, normalize or return a partial candidate list. Optional invalid timestamps produce insufficient metadata, not an invented date.

## Bounds, concurrency and privacy

Accept at most 1,000 items and 20 rules, including disabled rules. Refuse larger requests. Validate finite numeric inputs and computed cutoffs. Keep derived output bounded by items times rules. Use sorted/indexed source and correlation groups rather than comparing every pair of items for supersession. No polling or performance guarantee before measurement.

Evaluate outside the main actor using value snapshots and cooperative cancellation between bounded stages. Main-actor UI state owns the generation and accepts only the current result. Do not share probe-specific cancellation types: the rule engine must not depend on notification-access. Cancellation and pause must not be presented as a completed preview.

No disk writes, network, telemetry, notification delivery, background schedule, permission changes, AX calls, private databases, input synthesis, dismissal or file routing. Do not log item metadata. Keep private QA material in ignored local-only/.

## Technology, structure and style

Use Swift 6 strict concurrency, Foundation for absolute time, and existing SwiftUI/AppKit shell boundaries. Add no dependencies. Proposed locations are NotificationManager/Rules/ for models, evaluator, controller, synthetic fixtures and view, with focused tests in NotificationManagerTests/. Reuse the current main-window routing; do not create another independent window system or generic rules framework.

Prefer small value types, explicit errors, exhaustive switches and descriptive names. No force casts, force unwraps or unchecked Sendable. Illustrative original contract style (not implementation):

```swift
enum RuleVerdict: Sendable {
    case kept
    case candidate
    case ineligible
}
```

Verify API behavior against official Swift and Apple documentation before implementation, particularly Date arithmetic, task cancellation and actor isolation. Documentation informs contracts; do not copy or adapt online/project code. Reference starting points: [Swift concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/), [Swift data-race safety](https://www.swift.org/documentation/concurrency/), and [Foundation Date](https://developer.apple.com/documentation/foundation/date).

## Commands

From the repository root, with owner-local signing configuration:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build -xcconfig local-only/Signing.xcconfig build
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build -xcconfig local-only/Signing.xcconfig test
open build/Build/Products/Debug/NotificationManager.app
git diff --check
```

There is no additional linter dependency. Compiler diagnostics, tests and clean-code review are required. These commands describe later implementation verification; no new runtime result is claimed by this draft.

## Testing and acceptance

Use existing Swift Testing and deterministic synthetic fixtures, with no live notifications or real registration changes. Preserve the existing 48-test baseline. Add tests that first demonstrate each new behavior before implementation.

- Keep-last-2 on four timestamped items in one source retains exactly the newest two and marks exactly the oldest two as cleanup candidates. The UI presents the newest items first and labels both outcomes explicitly. Another source, unknown/future times and equal-time tie breaking behave as specified.
- Age tests cover before, exactly at and after cutoff, fixed elapsed duration, invalid duration and unknown/future timestamps.
- Supersession tests cover a synthetic started/completed pair with one key, unequal keys/sources, missing fields, equal times, multiple successors and successor nomination by another rule.
- Combining rules uses union semantics; disabled rules and no rules have explicit outcomes. Reordered inputs/rules and repeated requests produce the same result without mutating the snapshot.
- Invalid tokens, duplicate composite IDs, nonfinite numeric values and bound violations yield typed errors and no preview. Test maximum supported input and cancellation without timing-based sleeps.
- Controller tests cover pause, stale generations, edits invalidating results, reset, leaving the tab, closing the window and explicit-only evaluation.
- Runtime checks demonstrate menu/tab presentation, sample loading, parameter editing, readable explanations, keyboard navigation and paused behavior. Record actual observations separately from tests; mark VoiceOver and any unperformed platform checks unverified.
- Review for unnecessary abstractions, duplicate state, unbounded work and retained data. Include a CHANGELOG.md entry, increment the app build at the implementation milestone, and use a small reviewed commit plus annotated version tag. Verify staged privacy and remote destination before publishing.

## Boundaries and review decisions

**Always:** validate complete requests, explain every candidate, preserve existing read-only guarantees, retain open shell/probe QA, and distinguish sample previews from runtime action feasibility.

**Ask first:** adding persistence or live providers, changing these rule semantics, adding dependencies, or broadening the approved capability scope. Each later implementation phase follows the project’s approval gates.

**Never:** perform native notification actions, automatically evaluate on resume/startup, infer identity from probe counts, publish private fixtures/reports, or claim a candidate has been cleaned up.

The owner approved the sample-only first slice, union semantics, exact per-source scope, conservative metadata treatment and input bounds on 2026-12-08, with newest-first relevance clarified throughout. Keep-last-N is retention, not a selector for deleting the newest N. An explicit age or supersession rule can still nominate an item retained by keep-last-N; the preview must explain that independent match. Implementation planning remains subject to approval. Pinning, digests, rule persistence, import/export, real captured-item adapters, automatic actions and AirDrop routing are deferred. They require separately reviewed scope and evidence.
