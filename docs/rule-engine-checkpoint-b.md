# Rule-engine checkpoint B — 2026-12-08

Tasks 3–4 implemented; owner review pending before Tasks 5–6. Development build 9, source checkpoint v0.1.0-rules.2. Also addresses the owner’s duplicate-About feedback. The Rules menu/tab is not available yet; this checkpoint provides its controller and standalone view component.

## Delivered and reviewed

- RulesController uses explicit Preview admission, immutable request snapshots and generations. Loading/editing/reset never evaluates automatically. Pause blocks work, cancel/edits clear results, and late completions cannot repopulate the preview. Admission stays closed until the worker returns. No persistence or probe types.
- A reviewed @concurrent nonisolated async boundary moves evaluation off MainActor in the same task, preserving cancellation without detached-task forwarding. UI state remains MainActor isolated. Exact request/result generation must match; an unexpected result ends in a visible error instead of a stuck running phase.
- Original fixed-clock synthetic items from two sources; repeatable fixtures and display-only labels. Native rule editors default disabled, with explicit keep/age/supersession parameters and bounded numeric parsing. The view starts empty, offers manual load/preview/reset, and shows newest-first items plus explained cleanup/kept/insufficient-metadata totals.
- Removed the redundant status-menu About item and custom About view/controller. The app-title menu’s standard macOS About panel remains. Standard panel behavior is owned by macOS; no click-outside behavior is claimed.

## Verification

76 Swift Testing tests in 15 suites pass, including all existing evaluator/probe/settings coverage. New tests cover explicit-only evaluation, paused admission/resume, edits dropping late completion, busy gating, reset during evaluation, invalid input, rule defaults/bounds, exact editor parameters, fixture repeatability, newest-first display and outcome labels. Initial tests failed before controller/presentation types existed. A separate review regression reproduced a completed worker stuck in running phase after returning a mismatched generation; it passes after the fix.

Signed build succeeds with Swift 6 strict concurrency; signature verification and exact canonical bundled changelog comparison pass. Private build logs stay in local-only/. No compiler warnings were observed; existing hosted-shell CoreUI diagnostics are not represented as a fully clean native UI runtime.

Controller/view tests and compilation do not prove live playground interaction. The component is intentionally not routed into the main window until Tasks 5–6 wire shell pause, close, tab exit and termination. Keyboard/VoiceOver, appearance, editing and focus QA for that integrated playground remain unverified. Prior permission/login/grouping QA remains open.

Native runtime check: launched the updated app, opened the application-title menu, and selected its About command (standard orderFrontStandardAboutPanel action). The native dialog displayed NotificationManager Version 0.1.0 (9), then closed back to the same main window. The old custom About window was observed in the previously running build 8 and that process was quit before verification. The status-menu item removal is source-verified; a separate live status-icon menu inspection was not performed. No native click-outside dismissal claim is made.

## Source and clean-code review

Used official API contracts, writing original implementation code: [Swift @concurrent isolation](https://docs.swift.org/latest/documentation/diagnostics/nonisolated-nonsending-by-default/), [Observation macro](https://developer.apple.com/documentation/observation/observable()), [Picker selection binding](https://developer.apple.com/documentation/swiftui/picker), and [standard About panel](https://developer.apple.com/documentation/appkit/nsapplication/orderfrontstandardaboutpanel(_:)). Toolchain is Swift 6.4.2 in Swift 6 mode; lower supported macOS versions remain untested.

Reviewed correctness, state lifetime, bounds, privacy, performance and clarity. Kept source files focused, removed the unused custom About branch and a now-unused private routing argument, and replaced detached-worker bookkeeping with one documented concurrent function. No libraries, general workflow framework, AX actions, remote writes, notification store, networking or logging were added. No personal fixture/report/image is committed.

## Latest owner report

The supplied build-8 export completed with 235 elements and no failures/limits; allowlisted keys were validated. This is additional structural evidence only. Stable source/item identity and cleanup remain unverified. See the [feasibility review](feasibility.md) for aggregate details; the provided JSON/image remain private and outside Git.
