# Implementation tasks

Status: Plan approved on 2026-12-04. Checkpoint A approved by the owner on 2026-12-04. Checkpoint B approved. Checkpoint C continuation approved 2026-12-05 with remaining live QA open. Checkpoint D approved 2026-12-05. Checkpoint E continuation approved 2026-12-07. Task 11 implemented and verified; Task 12 review matrix prepared with live structural evidence and remaining manual QA open. Checkpoint F review pending. Launch/Quit/reopen observed in build 7; remaining desktop QA is tracked in docs/feasibility.md.

Use the build/test commands in [plan.md](plan.md). Feature paths below are relative to NotificationManager/ unless rooted at the repository level. Each task includes a focused simplicity review and any applicable changelog update.

## Task 1: Toolchain and local app identity

- [x] Complete Task 1.

**Description:** Inspect installed Xcode/SDKs and supported signing options; settle the local bundle configuration before creating the app.

**Acceptance criteria:**

- [x] Record actual Xcode, SDK, Swift and OS versions, or a concrete setup blocker.
  - Xcode 27.2 (27B52), macOS SDK 27.2, Swift 6.4.2; host macOS 27.2.1 (26B131). Use per-command DEVELOPER_DIR; system selection remains unchanged.

- [x] Obtain owner decision on bundle identifier and local signing approach without committing private account details.
  - Owner selected existing Apple Development identity; com.chrstphr84.notification-manager accepted with the approved plan. Local signing configuration lives in ignored local-only/Signing.xcconfig.


**Verification:** Run xcodebuild -version and xcodebuild -showsdks with the selected DEVELOPER_DIR; compare API availability against official documentation and SDK declarations.

**Dependencies:** None.

**Files likely touched:** README.md; local-only/toolchain.md.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.

## Task 2: Minimal reproducible app bundle

- [x] Complete Task 2 (signed bundle, tests and launch/Quit/reopen observed).

**Description:** Create the original native app target, shared scheme, Swift Testing target and release metadata convention.

**Acceptance criteria:**

- [x] Build a menu bar-only bundle with LSUIElement, Swift 6 mode and the approved deployment minimum.

- [x] Shared scheme runs a meaningful smoke test; local development metadata differs clearly from tagged release metadata.
  - Two hosted Swift Testing checks passed. Generated plist initially omitted custom metadata; explicit input plist fixes it. Signature verified. Build-7 launch/Quit/reopen observed; broader desktop checks remain in the feasibility matrix.


**Verification:** Run the plan build and test commands; inspect built Info.plist and launch/quit the bundle. Record actual commands and signing setup.

**Dependencies:** 1.

**Files likely touched:** NotificationManager.xcodeproj/project.pbxproj; shared NotificationManager.xcscheme; App/NotificationManagerApp.swift; NotificationManagerTests/BootstrapTests.swift; README.md.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.


## Checkpoint A: after Tasks 1–2

- [x] Relevant tests and build pass, or setup blockers are explicitly recorded.
- [x] Runtime evidence and remaining manual checks are recorded without personal content.
- [x] Focused review finds no unnecessary dependencies, duplication, retained data or speculative abstractions.
- [x] Owner reviews concrete results before the next pair of tasks. Approved 2026-12-04; manual QA remains explicitly pending.

## Task 3: Reachable menu and independent windows

- [ ] Complete Task 3.

**Description:** Deliver menu controls, one main window with General/Probe/What’s New tabs, separate About and explicit Quit (owner-requested consolidation, 2026-12-05).

**Acceptance criteria:**

- [ ] Cold launch shows no window or Dock icon; menu text states that no automation exists.

- [ ] Repeated window requests focus the same window; closing Settings preserves the app; Quit exits.


**Implementation evidence:** Native hosted tests confirm main-window reuse after close, tab routing, separate About, rapid selection and pause state. Live tab switching was verified in build 6. Manual menu, keyboard, relaunch and Quit checks remain pending.

**Verification:** Test shell transitions; build and manually exercise keyboard access, reopen, relaunch and Quit in the built app.

**Dependencies:** 2.

**Files likely touched:** App/NotificationManagerApp.swift; App/ShellState.swift; App/SettingsView.swift; App/AboutView.swift; NotificationManagerTests/ShellStateTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.

## Task 4: Bounded traversal with a fake reader

- [x] Complete Task 4 (synthetic core only).

**Description:** Define typed reports and a minimal reader boundary, then exercise the traversal without live personal data.

**Acceptance criteria:**

- [x] Depth, node, child and time limits produce explicit partial results; repeats and typed attribute failures are handled. String-summary limits are tested without retaining strings; the live adapter must propagate string truncation when content inspection is added.

- [x] Serial worker design confines reader references; cancellation and one-run limits are tested without unsafe concurrency opt-outs.


**Verification:** Use fake trees and a controllable clock for every cap, cycles, cancellation, timeout, missing values and concurrent-start rejection; run build/tests in Swift 6 mode.

**Dependencies:** 3.

**Files likely touched:** Probe/ProbeReport.swift; Probe/ProbeReader.swift; Probe/ProbeTraversal.swift; NotificationManagerTests/ProbeTraversalTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.


## Checkpoint B: after Tasks 3–4

- [x] Relevant tests and build pass, or setup blockers are explicitly recorded. 13 tests passed on the target Mac.
- [x] Runtime evidence and remaining manual checks are recorded without personal content. See docs/checkpoint-b.md.
- [x] Focused review finds no unnecessary dependencies, duplication, retained data or speculative abstractions. See docs/checkpoint-b.md.
- [x] Owner reviews concrete results before the next pair of tasks. Owner: “Looks good,” 2026-12-04.

## Task 5: Permission and target-scoped read adapter

- [ ] Complete Task 5.

**Description:** Implement only the approved AX read surface and verified Notification Center process discovery.

**Acceptance criteria:**

- [x] Trust checks do not prompt; only a dedicated user action can request the system prompt; ambiguous/missing ownership fails closed.

- [x] Type-checked CF reads use bounded child ranges and client timeouts; no mutation, events, global tree traversal or database access exists.


**Verification:** Test adapter error mapping and target ambiguity with fixtures; audit each AX call against the approved allowlist; manually verify denied permission and process identity without notification content.

**Dependencies:** 4.

**Files likely touched:** Probe/AccessibilityReader.swift; Probe/NotificationCenterTarget.swift; Probe/AccessibilityTrust.swift; NotificationManagerTests/AccessibilityReaderTests.swift; NotificationManagerTests/TargetTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.

## Task 6: Manual structural probe experience

- [ ] Complete Task 6.

**Description:** Connect Run/Cancel to the worker and display typed status and sanitized capability evidence.

**Acceptance criteria:**

- [x] No reads start before Run or on trust grant, startup or resume; only one run is allowed.

- [x] Close, Quit, Cancel and in-memory Pause stop scheduling reads and discard stale completions; slow calls leave the UI responsive.

- [x] Structural mode contains no arbitrary notification strings; result states distinguish unavailable, unsupported, failed and partial.


**Verification:** Test stale completion races, pause/start rejection and cancellation; manually test empty/open/closed Notification Center and slow-reader responsiveness. Record sanitized feasibility evidence privately.

**Dependencies:** 5.

**Files likely touched:** Probe/ProbeController.swift; Probe/ProbeView.swift; App/NotificationManagerApp.swift; NotificationManagerTests/ProbeControllerTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.


## Checkpoint C: after Tasks 5–6

- [x] Relevant tests and build pass, or setup blockers are explicitly recorded. 20 tests pass.
- [x] Runtime evidence and remaining manual checks are recorded without personal content. See docs/checkpoint-c.md.
- [x] Focused review finds no unnecessary dependencies, duplication, retained data or speculative abstractions. See docs/checkpoint-c.md.
- [x] Owner reviews concrete results before the next pair of tasks. Approved continuation 2026-12-05; live evidence remains pending.

## Task 7: Per-run ephemeral content inspection

- [ ] Complete Task 7.

**Description:** Add explicit opt-in inspection needed to assess source/item/time/grouping evidence while keeping it out of sanitized reports.

**Acceptance criteria:**

- [x] Fresh opt-in is required per run; content clears on close/reset and does not enter report serialization or logs.

- [x] Observed text is labeled as evidence rather than treated as stable identity or proof of dismiss semantics.


**Implementation evidence:** Consent/bounds tests and cancellation tests pass. No live content run is claimed; manual UI QA remains pending.

**Verification:** Inject distinctive synthetic sentinel strings and verify lifecycle clearing and report exclusion; manually inspect only user-prepared synthetic items.

**Dependencies:** 6.

**Files likely touched:** Probe/ProbeView.swift; Probe/ProbeController.swift; Probe/EphemeralContent.swift; Probe/AccessibilityReader.swift; NotificationManagerTests/ContentPrivacyTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.

## Task 8: Previewed sanitized report export

- [x] Complete Task 8 (writer tests, native preview/Cancel and owner-saved export validated; broader accessibility QA remains open).

**Description:** Provide explicit export of structural metadata and typed outcomes only, using the system save panel.

**Acceptance criteria:**

- [x] Preview displays exactly the sanitized payload; save is user initiated and cancellation writes nothing.

- [x] Export excludes raw identifiers, links, text, arbitrary AX strings and free-form errors; no raw dump option exists.


**Implementation evidence:** Allowlist, exact saved bytes, cancel-with-no-write and local-file-only tests pass. Native Save panel interaction remains pending.

**Verification:** Run sentinel tests across every serialized field and export failure/cancel tests; inspect a synthetic saved report in local-only/ and verify no network activity is introduced.

**Dependencies:** 7.

**Files likely touched:** Probe/ReportExport.swift; Probe/ProbeView.swift; NotificationManagerTests/ReportExportTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.


## Checkpoint D: after Tasks 7–8

- [x] Relevant tests and build pass, or setup blockers are explicitly recorded. 33 tests pass; signature verified.
- [x] Runtime evidence and remaining manual checks are recorded without personal content. See docs/checkpoint-d.md.
- [x] Focused review finds no unnecessary dependencies, duplication, retained data or speculative abstractions. See docs/checkpoint-d.md.
- [x] Owner reviews concrete results before the next pair of tasks. Approved 2026-12-05; remaining native UI QA stays open.

## Task 9: Persistent pause and optional Dock visibility

- [ ] Complete Task 9.

**Description:** Complete Settings persistence and activation-policy behavior while retaining menu access.

**Acceptance criteria:**

- [x] Pause restores from saved preferences on a new state instance, blocks new runs and cancels active work without enabling any automatic feature on resume.

- [x] Dock preference persists only after successful change; failures are visible and Settings/menu remain reachable.


**Implementation evidence:** Isolated defaults and fake Dock tests pass. Actual app restart, Dock focus/visibility and menu reachability remain manual QA.

**Verification:** Test preference success/failure and restart transitions; manually toggle both policies with Settings open and relaunch in each state.

**Dependencies:** 6.

**Files likely touched:** App/ShellState.swift; App/SettingsView.swift; App/DockPolicy.swift; Probe/ProbeController.swift; NotificationManagerTests/SettingsTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.

## Task 10: System-managed login launch

- [ ] Complete Task 10.

**Description:** Expose the real SMAppService status and implement user-requested registration changes.

**Acceptance criteria:**

- [x] UI represents actual enabled, disabled, approval-required, unavailable and error states and refreshes on activation.

- [x] No custom launch agent, privileged helper or stored Boolean substitutes for system registration status.


**Implementation evidence:** Native enum mapping, fake approval/error cases and overlapping-request tests pass. Build 6 permits an explicit attempt from the native not-found state; the enabled control was observed live. Real registration and logout/login remain manual QA; no real registration was changed.

**Verification:** Test all service outcomes via a small fake; verify signed local bundle enable/disable and owner-operated logout/login. Mark any unavailable verification pending.

**Dependencies:** 9.

**Files likely touched:** App/LoginLaunchService.swift; App/SettingsView.swift; NotificationManagerTests/LoginLaunchTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.


## Checkpoint E: after Tasks 9–10

- [x] Relevant tests and build pass, or setup blockers are explicitly recorded. 42 tests pass; signature verified.
- [x] Runtime evidence and remaining manual checks are recorded without personal content. See docs/checkpoint-e.md.
- [x] Focused review finds no unnecessary dependencies, duplication, retained data or speculative abstractions. See docs/checkpoint-e.md.
- [x] Owner reviews concrete results before the next pair of tasks. Owner: “this looks good. Let’s continue,” 2026-12-07. Remaining platform checks stay open.

## Task 11: Offline in-app release information

- [x] Complete Task 11 (implementation/resource/UI observation; VoiceOver QA remains open).

**Description:** Bundle the canonical changelog and display accessible selectable text with version/build metadata.

**Acceptance criteria:**

- [x] Built changelog matches root CHANGELOG.md without a manually edited duplicate; missing-resource fallback is clear.

- [x] What’s New reuses one window and works offline; About version/build matches the documented release convention.


**Evidence:** 48 tests pass, root/bundle bytes match, and build-7 notes were observed in the existing What’s New tab. See docs/feasibility.md for remaining accessibility checks.

**Verification:** Test resource loading and fallback; compare bundled bytes with the root file and inspect the window with keyboard and VoiceOver.

**Dependencies:** 2, 3.

**Files likely touched:** NotificationManager.xcodeproj/project.pbxproj; App/ChangelogView.swift; App/NotificationManagerApp.swift; NotificationManagerTests/ChangelogTests.swift.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.

## Task 12: Feasibility matrix and release review

- [ ] Complete Task 12.

**Description:** Complete target-Mac QA, simplify the implementation and publish only a sanitized readiness summary. Review is prepared in docs/feasibility.md; controlled permission/grouping/login/accessibility tests remain open. Live structural run: completed, 225 elements, no failures or limits. Owner-supplied saved export validated without publishing it.

**Acceptance criteria:**

- [ ] Record denied/granted/revoked permission, grouped/expanded synthetic items, multiple sources, timestamps, cancellation and limit behavior with exact OS/build.

- [ ] Review keyboard/VoiceOver, light/dark/increased contrast, lifecycle, privacy, C lifetimes, concurrency and unnecessary abstractions; fixes become separate small tasks if needed.

- [x] All approved spec criteria have evidence or explicit pending status; native cleanup stays disabled; tag only a reviewed milestone and make no unsupported compatibility claim.


**Verification:** Run full build/tests and read-only API audit; review sanitized staged files and clean diff; verify remote before publishing. User-operated permission/logout steps remain pending until observed.

**Dependencies:** 7, 8, 9, 10, 11.

**Files likely touched:** docs/feasibility.md; README.md; CHANGELOG.md; tasks/todo.md; local-only/runtime-qa.md.

**Estimated scope:** Small to medium, at most five feature files plus task/changelog bookkeeping.


## Checkpoint F: after Tasks 11–12

- [x] Relevant tests and build pass, or setup blockers are explicitly recorded. 48 tests pass; signature and changelog bytes verified.
- [x] Runtime evidence and remaining manual checks are recorded without personal content. See docs/feasibility.md.
- [x] Focused review finds no unnecessary dependencies, duplication, retained data or speculative abstractions. Fatal identity-stop gap fixed and regression-tested.
- [ ] Owner reviews concrete results before the next pair of tasks.

## Owner-reported shell remediation — 2026-12-05

- [x] Record owner verification that Show in Dock works both ways.
- [x] Consolidate General/Probe/What’s New in one native window; keep About separate and disable automatic window tabbing.
- [x] Test last-selection routing and clearing on leaving Probe; defer presentation past menu tracking in default run-loop mode.
- [x] Fix not-found login state dead end; test explicit register attempt and unknown-state rejection without mutating real registration.
- [x] Verify 44 tests, signature, live tab switching and enabled login control. See docs/checkpoint-e.md.
- [ ] Owner retests status-menu first-click sequence and real login registration. These remain open; prior checkpoint approval is not assumed from bug feedback.
