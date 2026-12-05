# Spec: notification-access — early read-only probe

Status: Approved by the project owner on 2026-12-04. Implementation plan approved on 2026-12-04; current evidence is tracked in tasks/todo.md. Only the feasibility slice is specified here. Native dismissal and rule-engine integration require later specifications.

## Objective and dependency boundary

Determine what Notification Center exposes through public Accessibility APIs on macOS 27.2.1, using a manual, bounded inspection. Distinguish observed data from inferred identity, unavailable attributes, incomplete traversal, and unsupported cases. A readable tree does not establish safe dismissal.

Depends only on app-shell for this early slice, as allowed by the capability map's build order. The full module still depends on app-shell and rule-engine. No rule-engine implementation or contract is introduced here.

## User flow and permission

1. The user chooses Read-only Probe and sees scope, privacy, and permission status. No scan at startup, login, permission grant, or resume.
2. Check Accessibility trust without prompting. Only an explicit “Request Accessibility Access” action may request the system prompt; show instructions to grant access manually and recheck. Denial/revocation is a normal state, never a crash or prompt loop.
3. Ask the user to open Notification Center manually and place synthetic, nonsensitive notifications there. The probe does not open it, click, hover, scroll, expand groups, change focus, or synthesize input.
4. Run inspects only the identified Notification Center process. Verify and record its observed executable/bundle identity and PID. Do not hard-code a PID or silently fall back to a system-wide tree. If process ownership cannot be established, report unsupported/ambiguous and stop.
5. Present results in a dedicated view, including run status, limits reached, OS/build, app version, process metadata, counts, errors, and evidence availability. No background observer or polling continues after completion.
6. Cancel, Pause, window close, or Quit stops traversal and discards late results. Only one run at a time. Retry is manual.

## Read-only contract

Allow only trust/process discovery, AX element creation, attribute-name/value reads, child reads, action-name enumeration and action-description reads. Configuring an AX client messaging timeout is permitted; it must not mutate target UI. Never call AXUIElementPerformAction or AXUIElementSetAttributeValue, send events/AppleScript, inspect notification databases, read source-app payloads, or install hooks/helpers.

Read roles, subroles, hierarchy, grouping, identifiers, and available action names. In an explicitly enabled “Inspect exposed content” mode, read the relevant text/description/value attributes to assess source identity, timestamps and potential links. Default structural mode skips content-bearing values and replaces potentially sensitive identifiers/descriptions with presence/type indicators. Treat arbitrary strings as sensitive; never assume an AX identifier is safe to log.

Process identity identifies the UI owner, not the source app for a notification. Track source app identity, item identity, time, grouping, and per-item dismiss action as independently observed, ambiguous, or unavailable. Localized labels, visual order, relative times, and matching text alone are not stable identifiers. Action names are observations, not proof of semantics or safety.

## Limits, responsiveness, and privacy

Proposed initial hard caps: depth 20, total 1,000 elements, 100 children per element, 4,096 characters per explicitly requested string value, one-second AX messaging timeout, and ten-second traversal deadline. Count visited elements and detect repeats. Read child counts and bounded child ranges rather than fetching unbounded child arrays. Mark every truncation and partial run; never report a partial result as complete.

AX calls may block and timeout is not a hard wall-clock guarantee. Isolate synchronous AX traversal on a serial worker away from MainActor. Check cancellation/deadline between calls, stop scheduling reads immediately, and discard stale completions. Do not promise immediate interruption of an in-flight system call. Pass only immutable Sendable report values to the UI; confine AX references and C pointer interoperability to the adapter. No unchecked Sendable escape hatch.

Keep results in memory. Default: no export, content logging, crash breadcrumbs containing strings, screenshots, telemetry, or network access. Reset/close clears retained reports and content mode; content inspection requires fresh explicit opt-in per run. The OS's own diagnostics are outside the application's guarantees.

An optional export action writes only structural, sanitized metadata and capability outcomes after preview to a user-chosen location (suggest local-only/ during development). Exclude notification text, raw identifiers, links, and free-form AX error descriptions; use typed error codes. Do not offer raw tree export in this slice. No report automatically enters the repository.

## Internal result boundary

Use a small probe service with start/cancel semantics and an injectable AX reader for tests. Return a value report: run ID, environment, process identity evidence, completion status, applied limits, structural counts, typed failures, and capability findings. Keep any opt-in content in a separate ephemeral view model excluded from export serialization.

Completion states: permissionRequired, targetUnavailable, unsupported, completed, partial, cancelled, failed. Attribute unavailable/type mismatch is local evidence, not necessarily whole-run failure. Process exit or permission loss ends the run with an explicit partial/failure status. The shell consumes only progress/status and the immutable sanitized report.

Original style example (illustrative only):

```swift
enum EvidenceAvailability: String, Sendable {
    case observed
    case ambiguous
    case unavailable
}
```

Use Swift 6, explicit CF type checks before bridging, bounded ownership/lifetimes, and no force casts/unwraps. Avoid retaining AX trees. Project structure, proposed executable build/test commands, and formatting conventions are in SPEC-app-shell.md; no probe target exists yet.

## Verification and success criteria

- Fake-reader Swift Testing cases cover trust denied/revoked, missing/ambiguous target, attribute absence, wrong CF types, stale elements, process exit, timeout, repeated elements, each cap, cancellation, and overlapping run attempts.
- Adapter review confirms only the documented read allowlist plus client timeout configuration; no mutating APIs or event synthesis. Tests verify no reads occur before Run, after cancellation is observed, or while paused.
- Structural mode and export tests use synthetic sentinel strings and verify they cannot appear in sanitized reports or logs. Opt-in content is cleared on close/reset and not serialized.
- On the target Mac, test denied permission, granted permission, and revocation; Notification Center closed, open/empty, multiple source apps, grouped items, expanded groups opened manually, and relative timestamps. Use synthetic content and record exact OS/build and manual setup.
- With Notification Center foreground/open, verify the menu and Settings remain responsive during slow AX calls; cancel/pause must stop scheduling reads and never mutate a notification. Record any deadline overrun honestly.
- Record a small evidence matrix in local-only/: source identity, stable item ID, timestamp, grouping, dismiss-action exposure, and limits. “Not observed” is a valid successful probe result; native cleanup remains disabled for all results.
- After runtime QA, publish only a sanitized feasibility summary with explicit unsupported cases and no personal notification data. Repeat on OS updates before relying on findings.

## Boundaries and open decisions

Always: manual consent, target-scoped reads, bounded traversal, original implementation, typed failures, and honest evidence. Review unsafe interoperability and retained data before each milestone.

Ask first: observers/continuous capture, raw exports, persistence, integration with rules, broader process inspection, any UI action, or native dismissal. Never bypass permission or equate an exposed action with reliable item-level cleanup.

Resolve during implementation: actual Notification Center process identity and available AX attributes on this Mac; they are deliberately unverified. The initial caps are tuning proposals, to be adjusted only with measured evidence and a documented reason.

## Official references

- [Accessibility API surface](https://developer.apple.com/documentation/applicationservices/axuielement_h): trust checks, attribute reads, action enumeration, messaging errors and timeouts. Recheck exact Swift signatures in the selected SDK before implementing.
- [User Notifications](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter): app-owned notification scope; not general third-party interception.
- [Swift concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/): isolation and Sendable report values.
