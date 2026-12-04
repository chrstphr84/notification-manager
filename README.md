# notification-manager

Exploratory work on a local macOS menu bar utility for notification rules and related workflows. This is the current project name; it may change.

The intention is to reduce notification clutter using explicit, understandable rules, previews, and user control. Feasibility comes first: macOS does not provide general third-party notification management through User Notifications. Accessibility may expose useful Notification Center UI, but its reliability and available information must be measured on the target Mac.

**Status:** approved capability map and specifications; implementation plan awaiting review. No application code, runnable app, or verified notification access yet. No guarantees of compatibility, reliability, delivery, cleanup, or future features. Do not rely on this project for important alerts.

## Direction

1. A menu bar shell with independent Settings, optional Dock visibility and login launch, global pause, and an offline in-app changelog.
2. An early, manually triggered, read-only Notification Center Accessibility probe. Establish what is exposed before considering cleanup.
3. A rule engine with preview before automatic actions, and the first integration supported by evidence, potentially completed AirDrop file routing.
4. Link archiving, calendar matching, and app-owned reminders or digests as reliable source data becomes available.

The approved [capability map](CAPABILITY-MAP.md) defines module boundaries. Approved specifications: [app shell](SPEC-app-shell.md) and [read-only probe](SPEC-notification-access.md). Later notification actions require a separate specification and evidence; these drafts authorize no dismissal.

## Technology and development

Use Swift 6 language mode with strict concurrency checking, SwiftUI, and small AppKit/Application Services/Service Management boundaries. Prefer Apple frameworks and original implementations; no third-party dependencies are planned. Read official documentation before choosing APIs. Do not copy or adapt code from other projects or online sources. Documentation is for understanding API contracts; examples in this repository must be original.

Use Agent Skills for specification, planning, incremental development, testing, review, and versioning. Review each milestone for unnecessary dependencies, abstractions, duplication, polling, and retained data. Record meaningful user-facing changes in [CHANGELOG.md](CHANGELOG.md), which the future app will bundle for offline display.

No build or test command exists yet. The specs define the proposed Xcode project and commands to establish during implementation. The target Mac reports macOS 27.2.1 and Swift 6.4.2; the active developer directory currently selects Command Line Tools rather than full Xcode. Build and runtime verification remain pending.

## Private working files

Place unpublished notes, assets, screenshots, or probe reports in `local-only/` (create it with `mkdir -p local-only` on a fresh checkout). Git ignores the entire directory. This is a publishing exclusion, not encryption or access control. Review staged files before each push; keep secrets out of the repository.

## Versions and license

Use annotated `vMAJOR.MINOR.PATCH` tags for reviewed milestones, including clearly labeled prerelease checkpoints before a runnable app exists. Keep tags, release notes, and eventual app version aligned. Never move a published tag. The initial `v0.1.0-spec.1` checkpoint contains documentation only; it is not an application release.

Original project work is licensed under [MIT](LICENSE), a simple permissive license allowing reuse with preservation of its notice and carrying an as-is warranty disclaimer. This grants no rights to third-party material and does not permit importing other projects' code against the development policy above.
