# Checkpoint B: shell and synthetic probe core

2026-12-04. Checkpoint A approved by the owner. No live Notification Center inspection is implemented.

## Implemented and verified

- Native menu commands expose Settings, read-only probe placeholder, changelog placeholder, About and Quit. Status clearly says that no automation exists.
- Hosted tests create actual NSWindows: repeated Settings requests reuse the same object after close; closing Settings preserves the independent probe window. No windows are created by the shell constructor. The delegate keeps the utility running when its last window closes.
- Pause state is shared by menu and Settings and is deliberately in memory until Task 9. Dock/login controls and the changelog viewer remain later tasks; placeholders explain this.
- A synthetic reader exercises bounded traversal: defaults are 1,000 elements, depth 20, 100 children per node, ten seconds. A scalar-count summary caps string inspection at 4,096 without retaining text. No strings are read from the system; the future content adapter must propagate truncation into its partial-report evidence.
- Typed failures distinguish unsupported/missing attributes, type mismatch, timeout, stale elements, process exit and revoked permission. Unknown errors never retain arbitrary error strings.
- A serial DispatchQueue creates/uses/releases the reader. An actor rejects overlapping starts; cancellation stops scheduling subsequent calls and does not claim to interrupt a blocked system read. Only Sendable reports and a short-lock cancellation token cross the worker boundary.
- Full hosted test run: 13 tests passed on macOS 27.2.1 with Xcode 27.2/Swift 6.4.2. `local-only/checkpoint-b-tests.log` and the ignored xcresult contain local evidence. No Swift compiler warnings remain; Xcode emits its tooling notice that App Intents metadata extraction was skipped because this app does not use AppIntents.

## Review

Reviewed correctness, readability, architecture, privacy and performance. Fixed a potential window/view ownership cycle by separating observable pause state from window ownership. Fixed the reader metatype concurrency contract using SendableMetatype instead of suppressing isolation diagnostics. No dependencies, AX APIs, telemetry, network access, notifications, raw report logging or persistence were added. The only reusable interfaces are the reader boundary required for synthetic tests and the worker admission gate. Recursion is depth-capped and child reads are range-bounded.

Official API contracts used: [NSWindowController](https://developer.apple.com/documentation/appkit/nswindowcontroller), [NSHostingController](https://developer.apple.com/documentation/swiftui/nshostingcontroller), [activation](https://developer.apple.com/documentation/appkit/nsapplication/activate()), [OSAllocatedUnfairLock](https://developer.apple.com/documentation/os/osallocatedunfairlock), [cancellation handlers](https://developer.apple.com/documentation/swift/withtaskcancellationhandler(operation:oncancel:isolation:)), and [SendableMetatype](https://developer.apple.com/documentation/swift/sendablemetatype). All implementation is original; references establish API behavior only.

## Manual checks still pending

Use the README's launch command on the built app. Confirm that cold launch shows a menu bar icon and no Dock icon or startup window; open each menu item repeatedly; close/reopen Settings; toggle pause in both menu and Settings; verify About metadata; Quit and relaunch. Exercise keyboard access, VoiceOver, light/dark appearance and increased contrast. Hosted window tests do not substitute for these visual and interaction checks. No UI automation result is claimed.

Checkpoint B owner review is pending. Task 5 is the next implementation slice after approval: explicit Accessibility permission handling and verified target-scoped reads. Native cleanup remains disabled regardless of later probe findings.
