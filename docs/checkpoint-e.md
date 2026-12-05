# Checkpoint E: persistent settings and login launch

2026-12-05, build 5. Owner approved Checkpoint D and continued implementation. Tasks 9–10 are implemented and tested; native Dock, app-restart and real login QA remain pending. Earlier notification/content/Save panel QA remains open. No cleanup capability or platform reliability claim is added.

## Implemented behavior

- Pause is stored as a Boolean in app-owned UserDefaults and restored into the probe controller before admission is allowed. Resume does not start work. Probe content/consent remains temporary; no notification data is stored in preferences.
- Dock visibility uses AppKit activation policy. Successful changes are checked against the observed policy before the Boolean preference is saved. Failures show the observed state and keep the prior saved preference. Startup attempts the saved policy without rewriting it. Changing policy preserves the current visible key window and the persistent menu bar item. Real policy animations/focus still need desktop QA.
- Reopening the already-running app from Dock/Finder opens Settings when no windows are visible. Otherwise AppKit keeps its normal reopen behavior. Cold launch creates no startup window.
- Open at Login uses SMAppService.mainApp only. Displayed states map from macOS: not registered, enabled, requires approval, unavailable, or unknown. Pending approval is registered but not eligible to launch; the UI says so explicitly. No registration occurs in initialization, activation, refresh or pause/resume.
- Only an explicit settings change registers or unregisters. Unregistration uses the asynchronous completion API; an admission flag prevents overlapping changes. Each completion/error refreshes actual system state. Failures use fixed app-owned guidance and never substitute a stored Boolean for system state. The Login Items button opens the native settings pane without approving anything on the user's behalf.

## Verification and review

42 hosted Swift Testing tests pass with Swift 6 checking. Apple Development signature verified, bundle version 0.1.0/build 5. No Swift compiler warnings; Xcode's known AppIntents extraction notice remains. Local evidence is in ignored local-only/checkpoint-e-tests.log and build/Logs/Test/.

Preference tests use random isolated defaults suites and remove them afterward. They exercise new-state restoration of pause, blocked probe admission, successful Dock persistence and failure preserving the prior preference. Window tests also use isolated preferences/fake Dock policies, including Dock reopen routing. These are not evidence of actual login/restart behavior.

Fake login-service tests cover all display states, pending approval rather than assumed success, registration/unregistration errors, unavailable service, native enum mapping and overlapping-request rejection. No real register/unregister operation was invoked by tests or the development agent. Native status reads are allowed during initialization/activation; they do not change registration.

Reviewed lifecycle ownership, preference writes, actor boundaries, async completion and UI state. Only two nonsensitive preference keys are written: automationPaused and showDockIcon. Login status, raw errors, consent, reports and content are not persisted. There are no new dependencies, helpers, launch agents, privileged operations, timers or network calls. State was split from window management to keep ownership and side effects clear. Tests inject only the platform boundaries that need failure control.

Official contracts checked: [UserDefaults](https://developer.apple.com/documentation/foundation/userdefaults), [activation policy](https://developer.apple.com/documentation/appkit/nsapplication/setactivationpolicy(_:)), [Dock/Finder reopen](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldhandlereopen(_:hasvisiblewindows:)), [SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice), [service status](https://developer.apple.com/documentation/servicemanagement/smappservice/status-swift.enum), and selected SDK SMAppService.h for synchronous registration/asynchronous unregistration signatures. All implementation is original.

## Manual QA required before claiming support

Quit the old copy and reopen build 5. In Settings, pause, quit and relaunch; confirm pause is restored and manual Run is blocked. Resume and confirm nothing starts automatically. Toggle Show in Dock both ways with Settings open; verify the menu remains reachable, window focus is preserved and the setting restores after relaunch. Close all windows and reopen through Dock/Finder; verify Settings appears. Check keyboard, VoiceOver and light/dark/increased-contrast appearance.

With a signed bundle at a stable location, explicitly enable Open at Login and compare its status with System Settings. Complete approval yourself if requested, then return and confirm refresh. Disable and verify the system registration is removed. At an appropriate time, manually logout/login to establish that enabled registration launches the app with no window, no scan, and the saved pause/Dock settings. The development agent will not automatically logout the user or alter real login registration for testing. A development build directory may not be an appropriate long-term app location.

Checkpoint E owner review is pending. Next is the offline in-app changelog and final feasibility/readiness matrix. Pending native tests remain open until actually observed; test doubles and a passing signature cannot establish login launch or Notification Center feasibility.
