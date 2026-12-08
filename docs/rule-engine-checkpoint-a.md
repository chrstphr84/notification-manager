# Rule-engine checkpoint A — 2026-12-08

Tasks 1–2 implemented; owner review pending before Tasks 3–4. Development build 8, source checkpoint v0.1.0-rules.1. This is an evaluator milestone, not a release of notification cleanup or the sample playground.

## Delivered behavior

- Keep-last-N retains the newest valid timestamped items separately per exact source. Older excess items are cleanup candidates. This project-specific relevance rule is not a global user preference.
- Age uses strict absolute cutoffs. Unknown, future and nonfinite timestamps do not become age/rank matches.
- Explicit older/newer kinds supersede only with a strictly newer confirmed successor in the same source and correlation key. Successor ties use exact item ID order.
- Rules evaluate the original snapshot, combining matches by union with every per-rule explanation. A keep-last-N outcome does not suppress an independent age match. Missing metadata is represented separately.
- Full validation rejects malformed configurations, duplicate identities, excessive inputs and invalid required tokens. New rules default disabled. UTF-8 byte equality preserves distinct opaque IDs.
- Explicit caller time, immutable Sendable snapshots and cooperative Task cancellation. No controller, adapter or automatic caller is wired into the shell yet.

## Verification evidence

The full Swift Testing run reports **64 tests in 13 suites passed**, retaining all 48 existing tests and adding 16 rule-engine tests. Xcode builds the signed app/test host with Swift 6 strict concurrency. Signature verification succeeds and bundled CHANGELOG.md matches the root bytes. Detailed logs stay in ignored local-only/.

Red/green evidence: initial retention/age assertions failed against an empty evaluator; validation assertions failed before validation was implemented. Supersession tests then failed against retention-only behavior, including successor identity, equal-kind supersession and known-unrelated-kind handling. Those tests pass after implementation. Maximum input exercises 1,000 items and 20 rules; it is not a performance guarantee. Cancellation tests use an already-cancelled task without sleeps. Mid-evaluation cancellation is checked between stages/items, not a hard latency guarantee.

The first sandboxed Xcode attempt could not run compiler macro plugins; the authorized local runner succeeded outside that restriction. No Swift compiler warnings were observed. Existing CoreUI bundle lookup and negative-view-geometry diagnostics occurred in hosted shell tests; these are recorded rather than characterized as a clean runtime. No native notification inspection or permission/login changes were performed.

## Clean-code review

Reviewed correctness, readability, module boundaries, privacy and bounds. Rules imports Foundation only, with no AX, networking, storage, logging or action executor. Original models/evaluator code, no dependencies or external code copied. Sorting/indexed successors avoid pairwise scans; bounded output is at most 20,000 item-rule outcomes. Validation precedes identity dictionaries; no forced casts, force unwraps or unchecked Sendable. A dated-item value replaces fallback dates in ranking. No speculative rule framework, persistence or capture layer.

Public API contracts were checked against official documentation: [Swift string canonical equivalence and UTF-8 views](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/stringsandcharacters/), [Date.timeIntervalSince1970](https://developer.apple.com/documentation/foundation/date/timeintervalsince1970), and [Task.checkCancellation](https://developer.apple.com/documentation/swift/task/checkcancellation()). UTF-8 comparison is deliberate because normal String equality uses canonical equivalence; cancellation throws CancellationError and remains cooperative. Documentation was used to establish contracts, not as implementation code.

## Limits and next gate

No Rules tab or live notification adapter is available yet. UI/controller pause integration, stale-result rejection, newest-first presentation, keyboard/VoiceOver and sample-playground runtime checks belong to later tasks. Existing shell/probe permission/login/grouping/accessibility QA remains open and unchanged in its plan and feasibility matrix. No dismissal, persistence, telemetry or automatic evaluation is connected. Owner review of this checkpoint is required by the approved plan before Tasks 3–4.
