# Implementation plan: menu bar shell and early read-only probe

Status: Approved by the project owner on 2026-12-04. Checkpoint A approved 2026-12-04. Checkpoint B approved. Checkpoint C continuation approved 2026-12-05 with remaining live QA open. Checkpoint D approved 2026-12-05. Checkpoint E continuation approved 2026-12-07. Task 11 implemented and verified; Task 12 review matrix prepared with live structural evidence and remaining manual QA open. Checkpoint F review pending. Task tracking: [todo.md](todo.md).

## Outcome and scope

Deliver a local Swift 6 menu bar app that remains reachable without a Dock icon, offers independent Settings and release information, and runs a bounded, manual, read-only Notification Center Accessibility inspection. Native cleanup, rules, AirDrop routing, notification scheduling, continuous capture, and third-party dependencies remain outside this milestone.

## Architecture decisions

- Use the approved native Xcode app/test structure, macOS 14 deployment minimum, Swift 6 strict concurrency, SwiftUI, small AppKit and Service Management adapters, and Application Services for AX reads. Validate availability in the installed SDK before coding.
- Keep lifecycle and presentation on MainActor. A dedicated serial worker confines AX references; communicate immutable Sendable values and cancellation state through supported Swift synchronization/isolation. Do not assume an actor alone makes blocking calls safe for the UI or bypass checking with unchecked Sendable.
- The early probe depends on the shell only, honoring the capability map's explicit feasibility exception. Full notification-access integration still waits for rule-engine and a later spec.
- Implement structural inspection first, then explicit per-run content opt-in and sanitized export. Reject uncertain process ownership rather than traversing other applications.
- Use small state models and injectable adapters where tests need failure control. No generic workflow framework, persistent notification store, dependency injection container, or speculative module hierarchy.
- Root CHANGELOG.md is the sole maintained release text; include it as a build resource without a second edited copy. Annotated milestone tags supply release version metadata through a small documented build convention established in Task 2; local untagged builds must identify themselves as development builds.
- Use a locally installed full Xcode via per-command DEVELOPER_DIR when possible; do not change system selection or download tools silently. Inventory signing capabilities without publishing private team details. No entitlements or distribution claims until verified.

## Dependency graph and order

```text
1 Toolchain and identity decisions
└─ 2 Minimal app bundle
   └─ 3 Reachable menu and windows
      ├─ 4 Bounded probe core and fake reader
      │  └─ 5 Permission and target-scoped AX adapter
      │     └─ 6 Manual probe UI and cancellation
      │        ├─ 7 Ephemeral content inspection
      │        │  └─ 8 Sanitized export
      │        └─ 9 Persistent pause and Dock settings
      ├─ 10 Login launch (after 9)
      └─ 11 Offline changelog (after 2 and 3)
7, 8, 9, 10, 11 ── 12 Runtime feasibility and release review
```

Execute sequentially in task-number order, bringing the platform risk forward before polishing login launch and changelog UI. Task 9 completes pause persistence; Task 6 must already honor in-memory pause/cancellation. Checkpoints occur after every two tasks. No delegated agents are planned.

## Verification contract

After Task 2 establishes the shared project and scheme, use:

```sh
xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS' -derivedDataPath build build
xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS' -derivedDataPath build test
open build/Build/Products/Debug/NotificationManager.app
```

Prefix with the actual documented DEVELOPER_DIR when needed. These commands are currently prospective, not evidence of a successful build. Each task below names focused behavior; run the full suite at checkpoints, plus the build for source changes. Use Swift Testing for deterministic state/reader tests and runtime checks for system behavior. Keep signing/permission/login tests distinct from mock results. Do not fabricate runtime success when a user-operated step is pending.

Each implementation task also updates the changelog as appropriate and receives a focused simplicity review; the file estimates below count feature files, not shared task/changelog bookkeeping. Use original code only, checking official documentation and SDK declarations at each API boundary.

## Review checkpoints and stop conditions

- A (1–2): toolchain, identity/signing decisions, reproducible bundle and tests.
- B (3–4): reachable shell and tested traversal bounds before touching live AX data.
- C (5–6): read-only surface audit, permission handling, cancellation, and initial target evidence. Unsupported AX exposure is a valid finding. Pause feature expansion if a safe target cannot be established; record evidence and review the remaining probe work with the owner.
- D (7–8): ephemeral content and export privacy review with sentinel tests.
- E (9–10): lifecycle persistence and real login status; logout/login may require the owner.
- F (11–12): complete criteria matrix, accessibility/runtime QA, clean-code review, and release readiness.

Checkpoint reviews are recorded in todo.md. Human review is required before crossing checkpoints; finish code/tests and provide concrete results before seeking review. Unavailable physical interaction or permissions leave the relevant criteria pending, not silently passed.

## Risks and mitigations

| Risk | Mitigation |
| --- | --- |
| Full Xcode not selected or installed | Inventory installations in Task 1; select per command if available; report installation needs before build work. |
| Signing identity/bundle identifier not chosen | Settle concrete local-development choices with owner before app creation; no distribution assumptions. |
| Notification Center ownership or tree changes | Validate actual process identity, fail closed, record OS/build and evidence; no global fallback. |
| AX call blocks beyond deadline | Client timeout plus bounded traversal; serial worker and cancellation between calls; disclose overrun. |
| Personal strings escape through identifiers/errors | Structural allowlist, typed errors, separate ephemeral content, sentinel export/log tests, private QA files. |
| Dock/settings/login behavior differs from mocks | Exercise built local bundle and real service status; keep user-operated QA explicit. |
| Claimed macOS 14 support without testing | Treat it as deployment minimum only; publish only tested OS/builds. |
| Prototype complexity grows before feasibility is known | Early live probe checkpoint; no speculative integrations; milestone bloat reviews. |

## Open decisions before implementation

Task 1 must identify full Xcode availability and settle a bundle identifier and local signing approach with the owner, as required by the approved shell spec. Inventory first so any question is concrete. Proposed bundle identifier for review: `com.chrstphr84.notification-manager`; no identifier or developer account has been registered. Accessibility consent remains an explicit app action by the user. Distribution and App Store/sandbox eligibility remain deferred.

Approval of this plan authorizes implementation within the approved specs; it does not approve notification mutation, content persistence, broader process inspection, or private exports.

## Owner-requested shell remediation, 2026-12-05

Before final review: consolidate General/Probe/What’s New into one tabbed main window, with About separate. Menu navigation must reuse the same native window, latest rapid selection wins, leaving Probe clears/cancels temporary data, and closing the main window must not uncover an older per-section window. Defer presentation to the default run-loop mode after menu tracking and disable automatic native window tabbing. Regression tests cover these routing/lifetime invariants; first-click foreground behavior remains a desktop QA check. This revises existing app-shell presentation, not the capability map.

Fix the not-found login control dead end: show the actual unresolved state but permit an explicit register attempt, refresh real status afterward, and block unknown future states. Tests must prove no automatic registration and preserve failure handling. No real registration will be changed by agent tests. Owner verified Show in Dock works in both directions; remaining restart/login checks stay open.
