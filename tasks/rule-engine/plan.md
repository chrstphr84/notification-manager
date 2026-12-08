# Implementation plan: rule-engine preview

Status: Approved by the owner on 2026-12-08. Specification: [approved rule-engine spec](../../SPEC-rule-engine.md). Task list: [todo.md](todo.md).

The owner authorized this separate plan location on 2026-12-08. The existing shell/probe plan and its unfinished QA remain unchanged in tasks/plan.md and tasks/todo.md. This plan does not close those checks or authorize native actions.

## Outcome

An explicit, sample-only preview in the existing main window. Keep-last-N retains the newest N notifications; only older excess items become cleanup candidates. Age and supersession independently nominate older items under their configured rules. These relevance semantics are local to notification-manager. UI presents newest first within each source, while engine output uses canonical identity order. No capture integration, persistence, automatic evaluation or action execution.

## Architecture decisions

- Original Swift 6 value models and pure evaluator under NotificationManager/Rules/. Inputs include an explicit reference instant. Validate complete requests before producing results; typed errors, bounded collections, no silent truncation.
- Retain exact source-scoped identity and stable ordering from the spec. Evaluate rules against one immutable snapshot, combine matches by union, and retain per-rule reasons. Insufficient metadata never invents a match.
- Sort eligible timestamped items for keep-last-N and index correlation groups for supersession. Bound to 1,000 items and 20 rules including disabled ones; no all-pairs successor scan. Check cancellation between validation/evaluation stages.
- Main-actor observable RulesController owns editable configuration, sample snapshots, explicit preview admission and a generation identifier. Use a small injectable evaluator boundary for deterministic cancellation/stale-result tests, not a generic workflow framework. Run evaluation outside MainActor; confirm task-isolation behavior against official documentation and installed compiler before selecting the exact task API.
- Load original synthetic fixtures manually with a fixed disclosed reference instant so previews are repeatable. Fixture labels are display-only and never matching keys. Default rules disabled, keep count 10 and age 24 hours.
- Reuse ShellState, MainWindowView and ShellWindows. Add Rules to the same destination routing and native main window; About stays separate. Shell pause, tab exit, window close and termination cancel/invalidate previews. Resume has no work side effect.
- No dependency on Probe types, AX, notification frameworks or external stores. No metadata logging, network, permissions or file writes. Do not add libraries or global relevance preferences.

## Dependency graph and ordered task index

```text
1 Retention evaluation → 2 Supersession evaluation
                         → 3 Preview controller → 4 Sample playground view
                                                 → 5 Shell lifecycle wiring
                                                 → 6 Menu/tab routing
                                                 → 7 Editing and explanation review
                                                 → 8 Runtime evidence and milestone review
```

Execute sequentially. Tasks 1–2 establish tested semantics before UI work; Tasks 3–4 provide a testable playground component; Tasks 5–6 expose it through the app. Checkpoints follow every two tasks and require owner review before the next pair. No delegation is planned.

## Verification commands

Run these from the repository root with the owner-local signing configuration:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build -xcconfig local-only/Signing.xcconfig build
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build -xcconfig local-only/Signing.xcconfig test
open build/Build/Products/Debug/NotificationManager.app
codesign --verify --strict build/Build/Products/Debug/NotificationManager.app
cmp CHANGELOG.md build/Build/Products/Debug/NotificationManager.app/Contents/Resources/CHANGELOG.md
git diff --check
```

Use Swift Testing. Demonstrate failing behavior tests before implementing each slice. Run the full suite at checkpoints and preserve all existing tests (48 at the recorded build-7 baseline). New tests must cover behavior, not duplicate implementation. Cancellation tests use controlled handoffs rather than sleeps. Test bounds and deterministic reorderings; no fabricated performance or compatibility claims.

This is planning only: no new build, test or runtime result is claimed. The app remains build 7 until an implementation milestone. Every implementation task includes a focused simplicity/privacy review and appropriate changelog bookkeeping. Reviewed executable checkpoints increment build numbers and receive small commits and annotated tags; reserve unused tags only after checking the actual repository. Before any push inspect staged content, remote destination and remote history. Never publish private reports or move existing tags.

## Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| “Candidate” confused with relevance or retention | Label cleanup candidates explicitly; test newest two kept/oldest two nominated; newest-first UI is separate from canonical result order. |
| Missing/future time accidentally treated as old | Typed per-rule insufficient metadata, exclude from ranking and explain; test finite bounds and exact age cutoff. |
| One rule unexpectedly overrides keeping under another | Preserve approved union semantics and show every matching reason and other outcomes. |
| Unicode token equality differs from ordinal ordering | Verify Swift String equality/order behavior before implementation; resolve any mismatch with the spec’s exact-token requirement explicitly rather than silently normalizing. |
| Task cancellation alone permits stale results | Generation validation on MainActor plus pause/tab/window guards; deterministic stale-completion tests. |
| New Rules lifecycle regresses probe clearing or window presentation | Extend shell tests; retain existing probe cases and one-main-window routing; live first-click checks. |
| Small dataset hides expensive supersession | Index source/kind/key groups; exercise supported maximum input without claiming a timing guarantee. |
| Sample playground mistaken for notification integration | Persistent sample-only label, no Apply control, no permission prompts, no imports. |

## Approval and pending work

Review this plan and its task breakdown before implementation, per AGENTS.md. Plan approval is not proof of runtime behavior and does not close prior platform QA. Remaining VoiceOver, real permission/login and controlled Notification Center checks stay explicitly pending in the existing feasibility matrix. No additional product decisions are proposed beyond the approved spec.
