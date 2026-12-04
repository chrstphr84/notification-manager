# notification-manager

Exploratory work on a local macOS menu bar utility for notification rules and related workflows. This is the current project name; it may change.

The intention is to reduce notification clutter using explicit, understandable rules, previews, and user control. Feasibility comes first: macOS does not provide general third-party notification management through User Notifications. Accessibility may expose useful Notification Center UI, but its reliability and available information must be measured on the target Mac.

**Status:** approved capability map and specifications; implementation plan approved; signed menu bar shell and synthetic probe core build and pass 13 tests. The app contains menu commands, independent Settings and About windows, in-memory pause, and explanatory placeholders for the probe and changelog viewer. The bounded probe core is tested with synthetic data only; no live Accessibility reader exists. Notification access is unverified. No guarantees of compatibility, reliability, delivery, cleanup, or future features. Do not rely on this project for important alerts.

## Direction

1. A menu bar shell with independent Settings, optional Dock visibility and login launch, global pause, and an offline in-app changelog.
2. An early, manually triggered, read-only Notification Center Accessibility probe. Establish what is exposed before considering cleanup.
3. A rule engine with preview before automatic actions, and the first integration supported by evidence, potentially completed AirDrop file routing.
4. Link archiving, calendar matching, and app-owned reminders or digests as reliable source data becomes available.

The approved [capability map](CAPABILITY-MAP.md) defines module boundaries. Approved specifications: [app shell](SPEC-app-shell.md) and [read-only probe](SPEC-notification-access.md). Later notification actions require a separate specification and evidence; these drafts authorize no dismissal.

## Technology and development

Use Swift 6 language mode with strict concurrency checking, SwiftUI, and small AppKit/Application Services/Service Management boundaries. Prefer Apple frameworks and original implementations; no third-party dependencies are planned. Read official documentation before choosing APIs. Do not copy or adapt code from other projects or online sources. Documentation is for understanding API contracts; examples in this repository must be original.

Use Agent Skills for specification, planning, incremental development, testing, review, and versioning. Review each milestone for unnecessary dependencies, abstractions, duplication, polling, and retained data. Record meaningful user-facing changes in [CHANGELOG.md](CHANGELOG.md), which the future app will bundle for offline display.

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

The bundle identifier is `com.chrstphr84.notification-manager`. Default version is 0.1.0, build 1, with `NMBuildLabel=development`. For future tagged release builds, verify a clean checkout at the intended annotated tag, then pass `NM_BUILD_LABEL` equal to that tag, `MARKETING_VERSION` equal to its numeric version, and a monotonically increasing `CURRENT_PROJECT_VERSION`. Documentation-only tags do not produce release binaries. Do not claim a release build from an untagged or dirty checkout. No release automation exists yet.

The 13 Swift Testing tests cover bundle configuration, independent window reuse, pause state, traversal limits, typed failures, cycle detection and worker cancellation/overlap. Tests passed on this Mac; manual menu, keyboard, VoiceOver, appearance and Quit QA remain pending. See [Checkpoint B evidence](docs/checkpoint-b.md). macOS 14 is the deployment minimum, not a tested compatibility claim. No AX calls, network requests, permission prompts or automation are present in the bootstrap.

## Private working files

Place unpublished notes, assets, screenshots, or probe reports in `local-only/` (create it with `mkdir -p local-only` on a fresh checkout). Git ignores the entire directory. This is a publishing exclusion, not encryption or access control. Review staged files before each push; keep secrets out of the repository.

## Versions and license

Use annotated `vMAJOR.MINOR.PATCH` tags for reviewed milestones, including clearly labeled prerelease checkpoints before a runnable app exists. Keep tags, release notes, and eventual app version aligned. Never move a published tag. The initial `v0.1.0-spec.1` checkpoint contains documentation only; it is not an application release.

Original project work is licensed under [MIT](LICENSE), a simple permissive license allowing reuse with preservation of its notice and carrying an as-is warranty disclaimer. This grants no rights to third-party material and does not permit importing other projects' code against the development policy above.
