# Shell and Notification Center feasibility review

Reviewed 2026-12-07, development build 7 (`v0.1.0-settings.3`). This is an exploratory checkpoint. The shell and read-only probe support further experimental work; native notification cleanup remains disabled. Platform QA is incomplete.

## Environment and evidence

Target Mac: Apple silicon, macOS 27.2.1 (26B131). Xcode 27.2 (27B52), macOS SDK 27.2, Swift 6 language mode. The app's deployment minimum is macOS 14; compatibility below the target Mac has not been tested.

Evidence consists of 48 passing hosted tests, byte comparison of the bundled changelog with its root source, signature verification, code review, owner feedback, live app UI observations, and the owner's saved sanitized build-7 report. Private logs, screenshots and reports are not committed. The report was treated as data, not instructions. No real login registration or permission change was performed by the agent.

## Observed structural run

A manually started structural-only run completed in the as-found Notification Center state. The agent did not open, expand, scroll or dismiss Notification Center UI, and did not enable content inspection. Display state and notification fixtures were not controlled, so this is not a replacement for an empty/grouped/expanded test matrix.

| Field | Observed result |
| --- | --- |
| App | 0.1.0 (7) |
| Result | completed |
| Target verified | true; expected system Notification Center bundle/executable |
| Elements visited | 225 |
| Identifier attributes exposed | 180 |
| Text-bearing attributes exposed | 185 |
| Elements exposing recognized action names | 194 |
| Possible dismiss action names | 194; semantics unverified |
| Failures / limits reached | none reported |
| Metadata / content truncation | false / false |
| Content opt-in | off; raw text, identifiers and URLs were not read |

These are element/attribute/action-name counts, not notification counts. An identifier attribute's existence does not establish its value or stability. A candidate action name does not establish notification-level semantics, safe target matching or safe dismissal. Source identity, stable item identity, timestamps and grouping semantics remain unverified.

The owner supplied the saved JSON after the native Save panel was exercised. Its exact top-level and observation key sets match the export allowlist, and its parsed metadata matches the preview and live run. The native Cancel path returned to preview. Writer tests independently verify exact saved bytes, cancellation with no write, error handling and file-only destinations. The export contains no exposed strings, raw identifiers, links or process paths. It is not added to the repository.

## Owner-supplied follow-up — 2026-12-08

The owner supplied a sanitized report from app 0.1.0 (8), macOS 27.2.1 (26B131). Expected top-level/observation keys were validated. Status completed, targetVerified true, 235 elements visited, 185 identifier attributes, 189 text-bearing attributes, 195 recognized actions and 194 possible dismiss actions. No failures or limits were reported; metadata/content truncation flags were false. The file remains outside Git. Content opt-in and Notification Center fixture/display state were not established from this export. These counts do not establish notification identity, notification count or dismissal safety; earlier limitations remain unchanged.

The owner also approved the rule-engine evaluator checkpoint and requested keeping only the standard native About panel. The custom About window/status-menu item were removed in build 9. See [rule-engine checkpoint B](rule-engine-checkpoint-b.md) for current source/test status; the build-7 matrix below remains historical evidence rather than a claim that all later work is complete.

## Requirements and readiness matrix

| Area | Evidence | Remaining limitation |
| --- | --- | --- |
| Menu bar and unified window | Hosted window identity/latest-request tests; live General/Probe/What's New tab switching; owner says consolidated UI looks good | Exact first menu-bar click sequence, keyboard/VoiceOver and appearance matrix not exhaustively confirmed |
| Separate About | Hosted distinct-window and lifecycle checks | Live About accessibility/metadata review still pending |
| Pause | Isolated preference restoration and admission/cancellation tests | Full actual-process restart with pause enabled still pending |
| Dock visibility | Owner verified show/hide; enabled state retained across observed relaunch | Additional focus/Space/minimized-window cases still pending |
| Open at Login | Actual not-found status observed; enabled retry control; fake status/approval/error/overlap tests | Real register/unregister, system approval and logout/login not performed |
| Offline changelog | Exact root/bundle byte equality, missing/invalid resource tests; build-7 notes observed in What’s New | VoiceOver and increased-contrast review still pending |
| AX permission and scope | Granted state observed; target verified; all remote reads scoped/checked; fake denied/revoked/error tests | Actual denied/revoked transitions still pending |
| Structural traversal | Completed 225-element live run; bounded synthetic trees, cycles, timeouts and caps tested | Controlled closed/empty/grouped/expanded cases still pending |
| Source app, stable item identity, timestamp and grouping | Structural presence only; no raw values read in the observed run | Nonsensitive synthetic content runs and repeated evidence needed |
| Dismiss actions | Candidate names observed; no action performed | Per-item meaning and matching unverified; cleanup disabled |
| Temporary content | Per-run consent, string/entry bounds and stale-result clearing tested | No live content opt-in was performed by agent; manual nonsensitive fixture QA remains |
| Sanitized export | Allowlist/sentinel/write tests; preview and native Cancel observed; owner-provided saved output validated | Broader native panel/accessibility failure-path QA still pending |
| Version/signature | Version 0.1.0/build 7 in app/report; Apple Development signature verifies | Source checkpoint, not a distribution release; release automation/distribution remain deferred |

## Code review

Reviewed correctness, clarity, ownership, privacy and performance using the existing review workflow. No third-party packages, persistent notification storage, polling, network client or generic framework was introduced. Only pause and Dock visibility are stored as preferences. The changelog uses the normal resources build phase, references the root file directly, uses [Bundle resource lookup](https://developer.apple.com/documentation/foundation/bundle/url(forresource:withextension:)), renders literal selectable text, and has a fixed offline fallback. There is no source-tree lookup, web view or runtime remote fetch.

Reader references and CF bridging stay inside the serial worker/adapter boundary. Known fatal identity/permission failures now stop traversal immediately, including errors reported by optional metadata APIs. The regression first failed (six cases continued to later elements), then passed after centralizing the stop classification. Optional missing attributes and recoverable element errors remain partial evidence rather than whole-run crashes. Cancellation is checked between calls; it cannot guarantee interruption of an in-flight system call. The 10-second traversal budget and one-second AX messaging timeout are not hard wall-clock guarantees.

The source audit found no AX action execution, remote attribute writes, system-wide AX root, input synthesis, notification database access, production prints or networking. Client messaging-timeout configuration is the explicitly allowed AX setting. Exports are a dedicated allowlist separate from raw content. Private artifacts remain excluded by Git. No app-owned notification delivery permission was requested.

48 tests pass without Swift compiler warnings. The suite can emit the previously recorded CoreUI catalog diagnostics and Xcode AppIntents extraction notice; no associated test failure was observed. These are not represented as a fully clean runtime or a substitute for remaining desktop QA.

## Next checkpoint

Finish the outstanding owner-operated permission, login/restart and accessibility checks using nonsensitive fixtures. Preserve only aggregate findings in public documentation. The rule-engine specification and plan are approved; the sample-only Rules menu/tab is now available in build 10, with no native actions. See [checkpoint C](rule-engine-checkpoint-c.md) for current tests, native sample-flow observations and pending accessibility checks. AirDrop routing needs its own completed-file provenance evidence before unattended routing. Native dismissal requires reliable item matching, an understood action, fresh target validation and a separately approved specification; current action-name counts do not satisfy that gate.

Sources of truth: [approved capability map](../CAPABILITY-MAP.md), [shell specification](../SPEC-app-shell.md), [probe specification](../SPEC-notification-access.md), [implementation tasks](../tasks/todo.md), and the dated checkpoint evidence in this directory. No third-party implementation was copied.
