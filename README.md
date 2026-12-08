# notification-manager

Exploratory work on a local macOS menu bar utility for notification rules and related workflows. This is the current project name; it may change.

The intention is to reduce notification clutter using explicit, understandable rules, previews, and user control. Feasibility comes first: macOS does not provide general third-party notification management through User Notifications. Accessibility may expose useful Notification Center UI, but its reliability and available information must be measured on the target Mac.

**Status:** approved specifications and plan. The signed shell, per-run content inspection and sanitized export build and pass 80 tests, including the preview-only rule evaluator. Structural reports completed with 225 elements on build 7 and 235 on build 8; the owner’s sanitized exports were validated. Source/item identity and native cleanup remain unverified. The app includes one tabbed main window plus the standard macOS About panel and persistent pause. Pause/Dock preferences persist locally, and Open at Login reflects macOS service state. What’s New includes the offline bundled changelog. The feasibility review records remaining platform QA. No guarantees of compatibility, reliability, delivery, cleanup, or future features. Do not rely on this project for important alerts.

## Direction

1. A menu bar shell with independent Settings, optional Dock visibility and login launch, global pause, and an offline in-app changelog.
2. An early, manually triggered, read-only Notification Center Accessibility probe. Establish what is exposed before considering cleanup.
3. A rule engine with preview before automatic actions, and the first integration supported by evidence, potentially completed AirDrop file routing.
4. Link archiving, calendar matching, and app-owned reminders or digests as reliable source data becomes available.

The approved [capability map](CAPABILITY-MAP.md) defines module boundaries. Approved specifications: [app shell](SPEC-app-shell.md) and [read-only probe](SPEC-notification-access.md). The [rule-engine specification](SPEC-rule-engine.md) and [implementation plan](tasks/rule-engine/plan.md) are approved. The sample-only Rules menu/tab is available with its evaluator and preview controller. See [checkpoint C](docs/rule-engine-checkpoint-c.md). Later notification actions require a separate specification and evidence; these specifications authorize no dismissal.

## Technology and development

Use Swift 6 language mode with strict concurrency checking, SwiftUI, and small AppKit/Application Services/Service Management boundaries. Prefer Apple frameworks and original implementations; no third-party dependencies are planned. Read official documentation before choosing APIs. Do not copy or adapt code from other projects or online sources. Documentation is for understanding API contracts; examples in this repository must be original.

Use Agent Skills for specification, planning, incremental development, testing, review, and versioning. Review each milestone for unnecessary dependencies, abstractions, duplication, polling, and retained data. Record meaningful user-facing changes in [CHANGELOG.md](CHANGELOG.md), which the app bundles for offline display.

The target Mac runs macOS 27.2.1. Verified toolchain: Xcode 27.2 (27B52), macOS SDK 27.2, Swift 6.4.2. Keep signing team details in ignored `local-only/Signing.xcconfig`:

```xcconfig
DEVELOPMENT_TEAM = YOUR_LOCAL_TEAM_ID
CODE_SIGN_IDENTITY = Apple Development
CODE_SIGN_STYLE = Manual
```

Build and test using full Xcode without changing the system developer selection:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build -xcconfig local-only/Signing.xcconfig build
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build -xcconfig local-only/Signing.xcconfig test
open build/Build/Products/Debug/NotificationManager.app
```

The bundle identifier is `com.chrstphr84.notification-manager`. Default version is 0.1.0, build 10, with `NMBuildLabel=development`. For future tagged release builds, verify a clean checkout at the intended annotated tag, then pass `NM_BUILD_LABEL` equal to that tag, `MARKETING_VERSION` equal to its numeric version, and a monotonically increasing `CURRENT_PROJECT_VERSION`. Documentation-only tags do not produce release binaries. Do not claim a release build from an untagged or dirty checkout. No release automation exists yet.

The 80 tests cover shell routing, preference restoration, login status/error handling, bounded read-only traversal, fatal-stop/cancellation behavior, consent/content retention, export privacy, bundled changelog/fallback behavior, deterministic preview-only retention/supersession semantics, controller invalidation and sample presentation. They pass on this Mac. See the [feasibility/readiness matrix](docs/feasibility.md) for observed results and remaining checks. macOS 14 is a deployment minimum, not a tested compatibility claim.

## Trying the read-only probe

Quit any older running copy from its bell menu before reopening the newly built app. Choose **Read-only Probe…** from that menu. Use **Request Accessibility Access** only when ready, grant access to this app in System Settings → Privacy & Security → Accessibility, then return to the app. Permission refreshes on activation and when the probe window opens; **Recheck Permission** remains available. Granting access never starts a scan. If the displayed permission is stale, **Check Access & Run** rechecks it before attempting inspection and never requests access itself.

Manually open Notification Center with nonsensitive test notifications, then choose **Run Read-only Probe**. By default the scan reads structural metadata only, from the verified system Notification Center process. It does not click, scroll, expand, dismiss or change notifications. Raw notification text, identifier values and descriptions are not read in default structural mode. Results remain in memory and clear on close, pause, cancellation or Clear. Source identity, item identity, timestamps and dismissal semantics remain unverified, even if an action name is exposed. There is no telemetry or network access.

Build 3 corrects target discovery for system-launched Notification Center processes without an AppKit launch date. The production process-only check passes on the target Mac. Build 7 additionally completed a structural-only run with 225 elements and no reported failures or limits reached. These are element counts, not notification counts or evidence that cleanup is safe. Each result includes a run number, finish time and failure explanation.

For content feasibility checks, select **Inspect exposed content for the next run only** before Run. This reads exposed title/description/value/identifier/URL strings into a separate temporary view, capped at 64 values and 4,096 Unicode scalars per value. Consent resets when Run is clicked; a subsequent run requires opting in again. Values clear on next run, close, pause, cancellation or Clear. They are observations, not proof of stable source/item identity or safe dismissal. Use nonsensitive test notifications. App-level clearing is not a secure-memory-erasure guarantee.

After a run, **Preview Sanitized Export…** shows the exact JSON bytes that **Save JSON…** will write to a user-selected file. The schema includes OS/app version, typed status/failures/limits, counts and a target-verified Boolean. It omits all exposed content, raw identifiers, links, process paths and timestamps from notifications. Cancel writes nothing; there is no raw export option. During development, choose ignored `local-only/` as the destination. Manually saved sanitized reports persist until you remove them.

Report only the sanitized counts/status and limitations when sharing results; do not send notification screenshots or personal content. Test denied/granted/revoked permission, empty/open/closed Notification Center, synthetic grouped items and cancellation before claiming feasibility.

## Main window

General, Read-only Probe, Rules and What’s New are tabs in one main window. Each menu command selects its tab and brings that window forward; The application-title menu keeps the standard macOS About panel; the status-icon menu has no duplicate About item. Closing the main window clears probe and rule previews. Leaving either tab clears its temporary results; sample rule edits remain in memory until Reset or app termination. What’s New displays the canonical CHANGELOG.md bundled with the app, with selectable offline text and a missing-resource fallback. Automatic native window tabbing is disabled so these windows cannot be silently grouped by the system preference.

## Trying the sample Rules playground

Choose **Rules…** from the bell menu or the **Rules** tab. Load Sample Items, Add Rule, select Include in preview, set Keep newest N to 2, then click Preview. The fixed-clock build samples retain the two newest items and mark two older items as cleanup candidates; samples from another source remain unaffected. Results explain each rule. New rules default disabled; loading and editing never evaluate automatically.

The playground supports keep-newest-N, age limits in elapsed hours, and explicit source/kind/key supersession. It loads synthetic metadata only, not live notifications or probe exports. No Apply or cleanup action exists. Leaving the tab, closing the main window or pausing clears the preview. Resume and reopening never evaluate; edits remain only in memory until Reset or quitting. See the checkpoint for tested and unverified behavior.

## General settings

**Pause automation** is saved on this Mac and restored before a manual probe can run. Resuming never starts a probe automatically. **Show in Dock** switches between a menu bar utility and a Dock-visible app; the preference is saved only after a successful change. Failures show guidance and keep the previous saved preference. The menu remains available in both modes. Clicking the Dock icon or reopening the running app opens Settings when all windows are closed; cold launch remains windowless.

**Open at Login** reads the actual `SMAppService.mainApp` status. A checked control with an approval-required message means registration exists but the app is not yet eligible to launch. Use **Login Items Settings…** to review approval, or **Recheck Login Status** to refresh. Initialization, activation and recheck do not register or unregister anything. Changes happen only when you use the control; errors retain the real system state. A not-found status allows an explicit registration attempt; it is not treated as proof of a signature or location problem. An unknown future status still blocks changes. No login Boolean is saved in app preferences.

Use a signed app at a stable location before enabling login launch. The owner verified Show in Dock in both directions. Live tab navigation and the enabled login control were verified on build 6. Status-menu first-click foreground behavior, remaining restart checks, and signed-bundle enable/disable plus logout/login QA remain unverified. The automated tests use isolated preferences and fake login services; they do not establish real login launch.

## Private working files

Place unpublished notes, assets, screenshots, or probe reports in `local-only/` (create it with `mkdir -p local-only` on a fresh checkout). Git ignores the entire directory. This is a publishing exclusion, not encryption or access control. Review staged files before each push; keep secrets out of the repository.

## Versions and license

Use annotated `vMAJOR.MINOR.PATCH` tags for reviewed milestones, including clearly labeled prerelease checkpoints before a runnable app exists. Keep tags, release notes, and eventual app version aligned. Never move a published tag. The initial `v0.1.0-spec.1` checkpoint contains documentation only; it is not an application release.

Original project work is licensed under [MIT](LICENSE), a simple permissive license allowing reuse with preservation of its notice and carrying an as-is warranty disclaimer. This grants no rights to third-party material and does not permit importing other projects' code against the development policy above.
