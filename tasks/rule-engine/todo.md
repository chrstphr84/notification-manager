# Task list: rule-engine preview

Status: Approved by the owner on 2026-12-08. [Plan](plan.md); [approved specification](../../SPEC-rule-engine.md). Owner authorized this directory on 2026-12-08. Prior shell/probe tasks remain untouched. Source paths beginning Rules/ or App/ are relative to NotificationManager/. Every task includes original-code/API-source review, appropriate tests and changelog bookkeeping.

## Task 1: Retention evaluation

- [x] Complete Task 1.

**Description:** Implement immutable request/result models, complete-request validation, keep-last-N and age evaluation as a testable core.

**Acceptance criteria:**

- [x] Newest N are kept; older excess and strictly older-than-cutoff items are cleanup candidates, with typed reasons.
- [x] Missing/future/nonfinite times, duplicate IDs, invalid parameters, token limits and oversized requests follow the spec without partial results.
- [x] Explicit time, deterministic ordering, cancellation checks and union aggregation leave inputs unchanged.

**Dependencies:** None.

**Files likely touched:** `Rules/RuleModels.swift`, `Rules/RuleEngine.swift`, `NotificationManagerTests/RuleEngineTests.swift`, `NotificationManager.xcodeproj/project.pbxproj`

**Estimated scope and verification:** Four feature files. Test keep-last-2, exact age boundary, per-source isolation, disabled rules, input reorderings and supported limits. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Task 2: Supersession evaluation

- [x] Complete Task 2.

**Description:** Extend the evaluator with explicitly configured older/newer kinds and indexed source/key successor lookup.

**Acceptance criteria:**

- [x] Only strictly newer confirmed successors of the configured kind in the same source/key establish matches; equal times never do.
- [x] Select the newest qualifying successor deterministically; incomplete metadata is explained and nonmatching kinds are not applicable.
- [x] All rules use the original snapshot; union outcomes include every reason even when a successor is nominated elsewhere.

**Dependencies:** 1.

**Files likely touched:** `Rules/RuleEngine.swift`, `NotificationManagerTests/RuleEngineTests.swift`

**Estimated scope and verification:** Two feature files. Test multiple successors, equal kinds, source/key separation, missing metadata, mixed rules and maximum-size inputs. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Checkpoint A: after Tasks 1–2

- [x] Relevant tests and full build pass; existing tests remain intact.
- [x] Simplicity/privacy review and runtime evidence or pending status are recorded.
- [x] Changelog/build metadata and version checkpoint are appropriate to the actual delivered changes.
- [x] Owner reviews concrete results before the next pair of tasks (or completion). Approved 2026-12-08; About feedback handled separately.

Evidence: [rule-engine checkpoint A](../../docs/rule-engine-checkpoint-a.md). 64 tests pass; build 8; sample UI and prior platform QA remain pending. Owner approved continuation to Tasks 3–4 on 2026-12-08.

## Task 3: Explicit preview controller

- [x] Complete Task 3.

**Description:** Add main-actor in-memory state and bounded off-main evaluation using immutable snapshots.

**Acceptance criteria:**

- [x] No evaluation occurs on initialization, load, edit or resume; explicit Preview is the only admission path.
- [x] Pause, edit, reset and cancellation invalidate generations; late results cannot reappear or be reported as completed.
- [x] Validation errors clear old previews; repeated requests and cancellation use controlled, testable evaluator handoffs.

**Dependencies:** 2.

**Files likely touched:** `Rules/RulesController.swift`, `NotificationManagerTests/RulesControllerTests.swift`, `NotificationManager.xcodeproj/project.pbxproj`

**Estimated scope and verification:** Three feature files. Test admission, invalidation, pending completion, reset and pause without wall-clock sleeps. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Task 4: Sample playground view

- [x] Complete Task 4.

**Description:** Build the native sample-only view with manual fixture loading, bounded parameter editors and explained results.

**Acceptance criteria:**

- [x] Start empty; load original fixed-clock samples manually; newly added rules are disabled with approved defaults.
- [x] Preview/reset and source/type/parameter controls produce explicit errors and distinguish cleanup candidates, kept and insufficient metadata.
- [x] Display newest first within each source, unknown/invalid timestamps last, with selectable reasons and no action controls.

**Dependencies:** 3.

**Files likely touched:** `Rules/RulesView.swift`, `Rules/SampleItems.swift`, `NotificationManagerTests/RulesPresentationTests.swift`, `NotificationManager.xcodeproj/project.pbxproj`

**Estimated scope and verification:** Four feature files. Test fixture determinism, display ordering and labels; compile the standalone view. Live app interaction follows routing in Task 6. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Checkpoint B: after Tasks 3–4

- [x] Relevant tests and full build pass; existing tests remain intact.
- [x] Simplicity/privacy review and runtime evidence or pending status are recorded.
- [x] Changelog/build metadata and version checkpoint are appropriate to the actual delivered changes.
- [x] Owner reviews concrete results before the next pair of tasks (or completion). Approved 2026-12-08.

Evidence: [checkpoint B](../../docs/rule-engine-checkpoint-b.md). 76 tests pass; component compiles, but Rules menu/tab integration and playground runtime QA remain pending.

## Task 5: Shell lifecycle wiring

- [x] Complete Task 5.

**Description:** Connect the rules controller to existing shell pause and clearing boundaries before exposing its menu entry.

**Acceptance criteria:**

- [x] Saved pause applies before any preview admission; later pause reaches both probe and rules without auto-evaluation on resume.
- [x] Leaving Rules, closing the main window and termination cancel/clear previews; in-memory edits may remain until reset or termination.
- [x] Existing probe clearing and preference behavior are preserved.

**Dependencies:** 4.

**Files likely touched:** `App/ShellState.swift`, `App/ShellWindows.swift`, `NotificationManagerTests/SettingsTests.swift`, `NotificationManagerTests/ShellWindowsTests.swift`

**Estimated scope and verification:** Four feature files. Extend injected-state tests for pause, section changes, close and termination; rerun existing shell tests. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Task 6: Rules menu and tab routing

- [x] Complete Task 6.

**Description:** Expose the ready playground in the existing main window using the current presentation coordinator.

**Acceptance criteria:**

- [x] Rules menu command selects the Rules tab and brings the existing main window forward; About remains separate.
- [x] Rapid alternating destinations use the existing latest-request presentation behavior and cancellation boundaries.
- [x] Actual app flow supports load → configure → explicit preview → reset with no notifications or permissions touched.

**Dependencies:** 5.

**Files likely touched:** `App/NotificationManagerApp.swift`, `App/MainWindowView.swift`, `App/ShellView.swift`, `App/ShellWindows.swift`, `NotificationManagerTests/ShellWindowsTests.swift`

**Estimated scope and verification:** Five feature files. Route-test window identity and selections; live-check first menu click, tab switching and paused preview. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Checkpoint C: after Tasks 5–6

- [x] Relevant tests and full build pass; existing tests remain intact.
- [x] Simplicity/privacy review and runtime evidence or pending status are recorded.
- [x] Changelog/build metadata and version checkpoint are appropriate to the actual delivered changes.
- [ ] Owner reviews concrete results before the next pair of tasks (or completion).

Evidence: [checkpoint C](../../docs/rule-engine-checkpoint-c.md). 80 tests pass, signature and resource bytes verify; live newest-two preview, tab clearing, pause/resume and reset observed. Exact status-icon first-click and broader accessibility QA remain unverified.

## Task 7: Editing and explanation review

- [ ] Complete Task 7.

**Description:** Verify the integrated editor/result flow and simplify any unnecessary state or duplicated matching logic.

**Acceptance criteria:**

- [ ] Edits immediately invalidate displayed results; explicit subsequent Preview shows all rule outcomes with clear union semantics.
- [ ] Keyboard focus, control labels and text explanations do not rely on color; newest-first retention remains unmistakable.
- [ ] Review concurrency, bounded work and data retention; resolve observed defects in focused changes rather than expand scope.

**Dependencies:** 6.

**Files likely touched:** `Rules/RulesView.swift`, `Rules/RulesController.swift`, `NotificationManagerTests/RulesControllerTests.swift`, `NotificationManagerTests/RulesPresentationTests.swift`

**Estimated scope and verification:** Up to four feature files. Exercise mixed-rule scenarios and keyboard navigation; record VoiceOver and appearance checks as passed only when observed. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Task 8: Runtime evidence and milestone review

- [ ] Complete Task 8.

**Description:** Record actual build/test/UI evidence and a clean-code review, then prepare the reviewed development milestone.

**Acceptance criteria:**

- [ ] Full suite/build, signature and exact bundled changelog checks pass or blockers are explicit; baseline tests remain intact.
- [ ] Document observed sample-only behavior and pending QA separately, without private notification content or claims of cleanup.
- [ ] Update build/changelog and readiness docs; verify staged privacy/remote and create a new annotated tag only at a reviewed milestone.

**Dependencies:** 7.

**Files likely touched:** `NotificationManager.xcodeproj/project.pbxproj`, `CHANGELOG.md`, `README.md`, `docs/rule-engine-preview.md`

**Estimated scope and verification:** Up to four milestone files plus task tracking. Run all plan commands, audit Rules imports/side effects, inspect staged files and report runtime limitations. Use the full build/test commands in plan.md at each checkpoint, plus `git diff --check`. Record runtime evidence or an explicit unverified status.

## Checkpoint D: after Tasks 7–8

- [ ] Relevant tests and full build pass; existing tests remain intact.
- [ ] Simplicity/privacy review and runtime evidence or pending status are recorded.
- [ ] Changelog/build metadata and version checkpoint are appropriate to the actual delivered changes.
- [ ] Owner reviews concrete results before the next pair of tasks (or completion).
