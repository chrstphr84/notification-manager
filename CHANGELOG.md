# Changelog

Human-readable project changes. The application bundles this file and displays it offline; documentation milestones are not app releases.

## 0.1.0-rules.3 — 2026-12-08

Development build 10. Sample-only Rules integration; native cleanup remains disabled.

### Added
- Rules menu command and tab in the existing main window, with manual sample loading, explicit previews and newest-first results. No live notifications are loaded or changed.
- Global pause and tab/window/termination clearing for rule previews. Sample edits stay in memory; reopening and resume never evaluate automatically.

## 0.1.0-rules.2 — 2026-12-08

Development build 9. Sample controller/view component checkpoint; Rules menu/tab integration remains pending. Native cleanup remains disabled.

### Fixed
- Keep only the standard macOS About panel in the application-title menu; remove the redundant status-menu item and custom About window.

### Added
- An explicit, in-memory sample-preview controller that invalidates results on edits, reset and cancellation; pause blocks admission and resume does not evaluate.
- A sample-only playground component with disabled-by-default rule editors, fixed-clock synthetic items, newest-first display and explained per-rule outcomes. It will become available after shell/menu integration.

### Verified
- Synthetic lifecycle tests cover late completions, pause, edits, reset, invalid parameters and stale generation results.
- No live notifications, storage, network access or action executor are connected.

## 0.1.0-rules.1 — 2026-12-08

Development build 8. Rule evaluator checkpoint; the sample playground UI is not available yet. Native cleanup remains disabled.

### Added
- In-memory rule evaluation for keeping the newest N items, age limits and explicit source-specific supersession.
- Typed per-rule explanations, conservative handling of missing metadata, deterministic identity ordering and bounded inputs.
- Exact UTF-8 identifier comparison, disabled-by-default rules and cooperative cancellation.

### Verified
- Synthetic tests cover retention relevance, cutoff boundaries, supersession, validation, cancellation and maximum supported input.
- No live notification adapter, action executor, persistence or automatic evaluation is connected.

## 0.1.0-settings.3 — 2026-12-07

Development build 7. Exploratory shell checkpoint; native cleanup remains disabled and final platform QA remains open.

### Added
- Offline, selectable in-app changelog in What’s New, bundled directly from the canonical root file.
- Clear fallback if release notes are missing or unreadable.
- Feasibility/readiness evidence matrix separating tests, observations and pending platform checks.

### Fixed
- Stop traversal immediately after fatal process-identity or permission failures, including optional metadata reads.

### Verified
- 48 tests pass, including exact changelog resource bytes, offline fallback and fatal-stop regressions.

## 0.1.0-settings.2 — 2026-12-05

Development build 6. Live tab navigation verified; status-menu first-click and real login registration need retest.

### Changed
- General, Read-only Probe and What’s New share one tabbed main window. About remains separate.
- Leaving Probe clears temporary data and cancels inspection; menu commands select tabs in the existing main window.

### Fixed
- Defer window presentation until the default run-loop mode after menu tracking; latest rapid request wins. Disable automatic native window tabbing.
- Allow an explicit login-registration attempt when macOS reports not found, rather than permanently disabling the control. Unknown future status still blocks changes.

### Verified
- 44 tests pass; live General/Probe/What’s New switching and enabled login control observed. Owner verified Show in Dock both ways.

## 0.1.0-settings.1 — 2026-12-05

Development build 5; native Dock/restart/login QA remains pending.

### Added
- Persistent global pause, restored before manual probe admission.
- Optional Dock visibility, saved only after a successful policy change, with explicit failure feedback.
- Dock/Finder reopen opens Settings when no windows are visible.
- Open at Login uses the actual macOS registration/approval state, with explicit changes and failure feedback. No registration changes happen on startup or recheck.
- Isolated preference and login-service tests; all 42 tests pass.

## 0.1.0-probe.4 — 2026-12-05

Development build 4; live content and native Save panel QA remain pending.

### Added
- Explicit per-run exposed-content inspection, off by default, with 64-value and 4,096-scalar bounds.
- Temporary content view cleared on next run, close, pause, cancellation or Clear; no content is part of the structural report.
- Previewed sanitized JSON export with native Save panel; content, raw identifiers, links and process paths are excluded.
- Privacy, consent, exact-byte export and cancellation regression tests; all 33 tests pass.

## 0.1.0-probe.3 — 2026-12-05

Development build 3. Production target discovery verified on this Mac; live AX traversal remains pending.

### Fixed
- Accept the verified system Notification Center process when AppKit cannot provide a LaunchServices launch date. Kernel process-start timestamps preserve the PID-reuse check; exact bundle/executable checks remain required.
- Explain target-verification failures with specific typed reasons rather than only “unsupported.”
- Identify each completed run with a run number and finish time, making fast repeated results visible.

### Added
- Kernel response validation and specific failure propagation tests; all 26 tests pass.

## 0.1.0-probe.2 — 2026-12-05

Development build 2. Intermittent foreground behavior and live probe results require user retest.

### Fixed
- Refresh Accessibility permission when returning to the app or opening the probe; manual Run checks live access instead of staying disabled by cached permission.
- Defer menu window presentation, bring the requested window forward, and restore minimized windows. Closing a pending window prevents it from reopening.
- Give the probe a larger window and visible progress feedback.

### Added
- Regression tests for permission changes and deferred presentation; all 23 tests pass.

## 0.1.0-probe.1 — 2026-12-04

Development checkpoint; live permission and notification evidence remain pending.

### Added
- Target-scoped read-only AX adapter with explicit trust controls, per-element PID validation and checked CF bridging.
- Structural counts for exposed identifiers, text attributes and possible action names; no notification strings retained.
- Manual Run/Cancel controls, permission guidance, and cancellation on pause, close or Quit.
- Controller tests for explicit permission requests, stale results and pause/close cancellation; all 20 tests pass.

## 0.1.0-shell.1 — 2026-12-04

Development checkpoint; manual menu/keyboard/Quit QA remains pending. No live Accessibility reader yet.

### Added
- Independent Settings, About and probe placeholder windows, with menu commands and in-memory pause.
- Synthetic read-only traversal core with depth, node, child and time bounds, typed failures and cycle detection.
- Dedicated serial worker, cancellation between reads and overlapping-run rejection.
- Window lifecycle and synthetic traversal tests; 13 tests pass.

## 0.1.0-bootstrap.1 — 2026-12-04

Development checkpoint; interactive menu appearance and manual Quit verification pending.

### Added
- Minimal native menu bar app with exploratory status and Quit; no automation or notification access.
- Swift 6 Xcode project, shared scheme, and two passing app-bundle contract tests.
- Local signing setup and explicit development-build metadata.

## 0.1.0-plan.1 — 2026-12-04

Documentation checkpoint only; implementation plan awaits approval. No application binary.

### Changed
- Recorded approval of the shell and read-only probe specifications.

### Added
- Ordered implementation tasks, verification checkpoints, and explicit platform QA gates.

## 0.1.0-spec.1 — 2026-12-04

Documentation checkpoint only; specifications remain draft. No application binary.

### Added
- Approved capability map for exploratory macOS notification workflows.
- Draft specifications for the menu bar shell and read-only Accessibility feasibility probe.
- Project intentions, roadmap, MIT license, and Git exclusions for private working files.
