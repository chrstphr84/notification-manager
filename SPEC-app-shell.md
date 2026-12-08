# Spec: app-shell

Status: Approved by the project owner on 2026-12-04. Implementation plan approved on 2026-12-04; current evidence is tracked in tasks/todo.md.

## Objective and assumptions

Provide the smallest useful native host for exploratory notification workflows on this Mac. Current name: notification-manager. Initial validation targets macOS 27.2.1 on Apple silicon, not a claim of support for other OS versions. Proposed deployment minimum is macOS 14; compatibility below the target Mac remains unverified.

The shell owns lifecycle, settings, global pause, and release information. It hosts the early notification-access probe without depending on rule-engine. This follows the map's explicit early-probe build order; the full notification-access module retains its later rule-engine dependency.

## User-visible behavior

- Launch into a persistent SwiftUI MenuBarExtra with a template icon and accessible name “notification-manager.” Default: no Dock icon, no window opened, login launch off, no automation or probe running.
- Menu: status (“Exploratory — no automation available” initially), Pause/Resume Automation, Settings…, Read-only Probe…, What’s New…, Quit. Do not imply that Resume enables an implemented cleanup capability.
- User revision, 2026-12-05: General settings, Read-only Probe and What’s New share one independent main window with native SwiftUI tabs. Menu items select the corresponding tab and focus that same window; About stays separate. Leaving the Probe tab cancels/clears its temporary data. AppKit automatic window tabbing is disabled for the main window. Repeated requests focus the existing window. Closing it leaves the menu bar app running. Keyboard navigation and VoiceOver labels work; state is conveyed by text as well as icons.
- General settings: Show in Dock and Open at Login. Persist Dock preference only after a successful policy change; report failure and preserve a reachable menu bar control. Hiding the Dock icon must not close Settings or remove the menu bar item. Quit terminates the app rather than just closing a window.
- Open at Login uses SMAppService.mainApp. Display actual service status, including pending user approval, disabled, unavailable, and registration errors. Refresh on activation and after a change. Do not present a stored Boolean as proof of registration. No launch agent or privileged helper.
- Global pause persists across restarts and blocks future automatic work. There is no automatic work in this milestone. Pause cancels an active probe and prevents new runs until resumed. Settings, About, and changelog remain available.
- Owner revision, 2026-12-08: keep the standard macOS About panel in the application-title menu, showing native version/build information. Remove About from the status-icon menu and remove the custom About window. Leave standard panel activation/dismissal behavior to macOS; no click-outside customization is required. Exploratory status remains in the main UI and documentation. What’s New opens a single offline window containing the bundled CHANGELOG.md with selectable, accessible text; missing content gives a clear fallback. No remote web view or update checker.

## Technology and boundaries

Swift 6 language mode, strict concurrency, SwiftUI scenes, AppKit for activation policy only as needed, Service Management for login launch, Foundation for simple preferences. Initial app bundle uses LSUIElement; runtime Dock changes use documented activation policy APIs. No third-party packages, network calls, elevated privileges, or notification permission prompt in this milestone.

Keep UI state on MainActor. Wrap login service and lifecycle access behind small injectable interfaces only where needed for tests. Prefer value types and explicit result states; no forced unwraps, unchecked Sendable, unsafe concurrency opt-outs, generic plugin framework, or speculative database. Any unavoidable unsafe pointer use belongs only in the reviewed AX adapter, not UI code.

Original style example (illustrative only, not an implementation):

```swift
enum AutomationState: Equatable, Sendable {
    case paused
    case ready
}
```

Use descriptive lowerCamelCase members, UpperCamelCase types, four-space indentation, narrow access levels, and explicit errors. Avoid logging personal data.

## Proposed structure and commands

Proposed layout, to be created after spec and plan approval:

- NotificationManager.xcodeproj: native macOS app and test targets, shared NotificationManager scheme.
- NotificationManager/App/: lifecycle, menu, Settings and changelog views; macOS supplies the standard About panel.
- NotificationManager/Probe/: read-only adapter and typed reports, defined in SPEC-notification-access.md.
- NotificationManager/Resources/: bundled changelog generated/copied from root CHANGELOG.md during build, with no manually maintained duplicate.
- NotificationManagerTests/: Swift Testing tests for state and adapters; UI checks use XCTest where necessary.
- local-only/: ignored private reports and QA notes.

Commands are proposed contracts, not currently runnable:

```sh
xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS' -derivedDataPath build build
xcodebuild -project NotificationManager.xcodeproj -scheme NotificationManager -configuration Debug -destination 'platform=macOS' -derivedDataPath build test
open build/Build/Products/Debug/NotificationManager.app
```

Select an installed full Xcode before using these commands. Implementation must document the selected Xcode/SDK, signing setup, actual runnable commands, and bundle identifier; verify availability against that SDK. Use compiler diagnostics and Xcode formatting initially, with no added lint dependency.

## Testing and acceptance criteria

1. Cold launch, relaunch, Settings close/reopen, and Quit leave no stranded process or inaccessible controls. Verify manually on the target Mac.
2. Both Dock settings work across relaunch; Settings remains reachable in either state. Tests cover preference success/failure transitions, with manual lifecycle checks.
3. Login service adapter tests cover enabled, disabled, approval-required, missing service, and errors. Verify a signed local bundle with login launch on/off and after logout/login; mocks alone do not establish login support.
4. Pause persists, blocks probe runs, and cancels an active run; tests cover state transitions and restart. No worker begins automatically.
5. Changelog is present in built resources, readable offline, and consistent with root contents. Test missing-resource fallback. Display version/build matching release metadata.
6. Menu and windows work by keyboard and VoiceOver, with readable text in light/dark appearance and increased contrast.
7. Build and tests pass in Swift 6 mode without project warnings. Review state ownership, dependencies, duplicate UI logic, and resource handling for bloat before tagging.

No numerical coverage target substitutes for these behavioral checks. UI/platform failures require runtime evidence; no app exists yet, so all runtime criteria are pending.

## Working boundaries

Always: use official API contracts, original code, explicit errors, appropriate tests, milestone cleanup review, and changelog entries. Keep private QA artifacts out of Git.

Ask first: capability expansion, new third-party dependencies, persistent notification storage, distribution/signing identity decisions, or destructive actions.

Never: imply native cleanup works, prompt for unrelated permissions, add telemetry, change source notification settings, or treat a prototype as a supported release.

## Sources and open decisions

- [MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra) and [activation policy](https://developer.apple.com/documentation/appkit/nsapplication/setactivationpolicy(_:)): menu bar presence and Dock behavior.
- [SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice): system-managed login launch.
- [Swift data-race safety](https://www.swift.org/migration/documentation/swift-6-concurrency-migration-guide/enabledataracesafety/): Swift 6 language mode.

Review decisions: accept proposed macOS minimum and lifecycle behavior. Bundle identifier and signing team must be settled before building the app, with the developer team kept out of shared configuration where practical. Distribution and sandbox strategy remain deferred; do not claim App Store eligibility or assume AX will work under a future sandbox profile.
