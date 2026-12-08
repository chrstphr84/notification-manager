# Rule-engine checkpoint C — 2026-12-08

Tasks 5–6 implemented; owner review pending before Tasks 7–8. Development build 10, source checkpoint v0.1.0-rules.3. The sample-only Rules tab is now available. No live capture or native cleanup is enabled.

## Delivered behavior

- Rules menu command selects the Rules tab in the existing main window. The native About panel remains separate and supplied by macOS.
- Saved global pause reaches the rule controller before admission, alongside the probe. Pause clears/cancels both; resume never evaluates automatically.
- Leaving Rules clears its preview; closing the main window or terminating clears both transient probe and rule previews. Rule edits/sample items stay in memory until Reset or termination. Reopening does not evaluate.
- Rules shares the shell’s existing scroll container and heading instead of nesting another scroll view. No new presentation coordinator, polling, persistence or dependencies.

## Tests and build evidence

80 Swift Testing tests in 15 suites pass, preserving the prior 76 tests. New tests first demonstrated absent lifecycle behavior: saved pause, tab exit, window close and termination left rule previews accessible before wiring. A routing test then demonstrated that the Rules destination did not exist before implementation. Regression coverage now checks saved pause admission/resume, tab exit retaining edits, close/termination, same-window reuse, rapid latest-selection routing, probe consent clearing and reopen without evaluation.

Signed build and full test run succeeded with Swift 6 strict concurrency. Signature verification succeeds; bundled CHANGELOG.md matches root bytes. No Swift compiler warnings were observed. Hosted shell tests still emit previously recorded CoreUI/view-geometry diagnostics; this is not a claim of a fully clean framework runtime. Private logs remain in ignored local-only/.

## Native runtime observations

On the target Mac, the previous running copy was quit and build 10 opened. The main window exposed General, Read-only Probe, Rules and What’s New; bundled notes identified build 10.

- Rules started empty with Preview disabled and an explicit sample-only warning.
- Load Sample Items populated seven original synthetic items without evaluating. Add Rule created a disabled rule with count 10.
- Included the build-source keep-newest rule, changed count to 2 and clicked Preview. Two newest build samples were kept; two older build samples were cleanup candidates. Total: 2 cleanup candidates, 5 kept, 0 insufficient metadata. Other-source samples were not applicable and retained. Rank explanations matched each outcome.
- Reviewed the rendered dark native layout: one scroll container, visible preview warning, native controls and explanatory text. This is a visual observation, not a contrast/VoiceOver audit.
- Switched to What’s New and back: preview results cleared, edits remained, rows showed Not previewed, and no automatic run occurred.
- Enabled pause through General: Preview became disabled in Rules. Restored pause to its original off state; rows remained Not previewed. No Dock/login/permission settings were changed.
- Reset returned to the empty state with Preview disabled. The app was left on the empty Rules tab for the owner.

The exact status-icon first-click sequence was not exercised live; its command targets the tested presentation path, but this is not a substitute for that specific check. Repeated first-click foreground behavior across Spaces/minimized windows, VoiceOver, keyboard-only navigation, light/high-contrast appearance, mixed age/supersession editing and prior permission/login QA remain pending. Window close/termination are covered by hosted lifecycle tests, not claimed as a full manual restart matrix.

## Clean-code and privacy review

Reviewed correctness, state ownership, concurrency, bounds, clarity and data exposure. Shell state owns one rule controller; initialization explicitly propagates saved pause because property observers do not run during initialization. A small shell method shares probe/rule clearing between close and termination. Existing deferred menu presentation remains unchanged. The Rules content reuses existing shell scrolling rather than adding duplicate window or scrolling systems.

Only synthetic sample metadata was used. No new AX calls, AX actions, remote attribute writes, private databases, input synthesis in application code, telemetry, networking, file writes or third-party code/dependencies were introduced. Public source contains aggregate evidence only; no screenshots or private exports. Newest-first relevance remains specific to notification-manager.

API contracts were checked using official [TabView selection binding](https://developer.apple.com/documentation/swiftui/tabview) and [NSWindowDelegate.windowWillClose](https://developer.apple.com/documentation/appkit/nswindowdelegate/windowwillclose(_:)) documentation. Original implementation extends the existing project’s routing; no external code was copied.

## Next gate

Review this concrete checkpoint before Tasks 7–8, as required by the approved implementation plan. Those tasks review integrated editing/explanations/accessibility and complete milestone evidence. No notification actions or new live source integration are authorized by this checkpoint.
