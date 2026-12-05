# Checkpoint C: manual structural probe

2026-12-04. Owner approved Checkpoint B (“Looks good”). Tasks 5–6 are implemented and tested; live permission/notification QA and Checkpoint C review remain pending. No permission was granted or live probe run by the development agent.

## Verified implementation evidence

- Xcode build and all 20 hosted Swift Testing tests pass with no Swift compiler warnings. Xcode emits the known AppIntents extraction tooling notice; this app has no AppIntents dependency. Apple Development signature verification passes. Local test evidence is in ignored local-only/checkpoint-c-tests.log and build/Logs/Test/.
- Process-only inspection on this Mac verified Notification Center's executable, bundle path and bundle identifier: /System/Library/CoreServices/NotificationCenter.app/Contents/MacOS/NotificationCenter, com.apple.notificationcenterui. No notification tree or content was read during that inspection.
- Target selection rejects missing, ambiguous or incomplete candidates. Before each read it rechecks bundle/executable identity and launch date; every element's PID must match. No system-wide fallback exists.
- AX reads are explicit and bounded: trust checks, application element creation, client messaging timeout, element PID, role, child count/ranges, attribute names and action names. Only the role value is read; text, description and identifier values are not requested. Free-form names are discarded after comparison with known constants. Whole attribute/action name array APIs have no ranged variant; processing is capped at 100 entries and metadata truncation is reported. Name processing is capped at 4,096 bytes, separately from the scalar-summary helper intended for later content inspection.
- Reports contain fixed typed status/error codes, structural counts, verified process metadata, OS/build and app version. A candidate dismiss action name never proves its semantics or safe item matching. Source identity, stable item IDs, timestamps and grouping semantics remain unverified.
- Permission requests happen only through the user's button. Initial checks, rechecks, grant, resume and window opening do not start scans. Tests use injected permission controls; no system prompt was requested in tests.
- MainActor controller tests confirm explicit start, denied permission, pause cancellation, window-close clearing, in-flight admission gating and discarded stale completions. The shell closes/reset path and application termination hook call cancellation. No worker is allowed to mutate notifications.

## Review and API ownership

Reviewed concurrency, CF lifetimes/type checks, target scope, data retention, error paths and UI state. CF element conversion uses unsafeDowncast only after exact CF type validation; no pointer or element leaves the serial worker. Factory failures return typed reports without error descriptions. A short-lock token stops subsequent reads after cancellation, while an in-flight call may outlast the traversal budget. The controller retains its admission gate until that call finishes. Clear/close invalidates the run ID so late reports cannot repopulate the UI. App ownership is centralized in the application delegate; no speculative persistence or dependencies were added.

Official references: [AXUIElement API](https://developer.apple.com/documentation/applicationservices/axuielement_h), selected SDK AXUIElement.h for exact signatures, [NSRunningApplication](https://developer.apple.com/documentation/appkit/nsrunningapplication), and the cancellation/locking references recorded in Checkpoint B. The permission prompt option string was checked against the SDK constant locally to avoid importing a mutable C global into Swift isolation; no concurrency checks were disabled. All code is original.

## Required manual evidence

Quit the previous running copy and open the new build. From the bell menu open Read-only Probe. First confirm that denied access is explained without scanning or repeated prompts. Use Request Accessibility Access, grant access to this app yourself, then Recheck Permission. Open Notification Center yourself with nonsensitive synthetic notifications and choose Run Read-only Probe.

Record exact OS/build, permission state, Notification Center setup (closed/open/empty/grouped/expanded manually), status, limits, counts and exposed-action candidates privately in local-only/. Test cancel, pause and close during a run, revoke access, and verify menu/Settings responsiveness. Do not publish notification screenshots, raw identifiers or notification text. Granting/revoking permissions is user-operated QA, not something the agent has completed.

No finding about native cleanup can be made until this evidence is observed. Unsupported or incomplete results are valid probe findings; keep cleanup disabled. Do not proceed to content inspection/export (Tasks 7–8) until Checkpoint C review. Keyboard, VoiceOver and appearance QA not explicitly confirmed in earlier reviews remain pending.

## Follow-up: activation and cached permission, 2026-12-05

The owner reported windows appearing behind other applications and Run remaining inactive after access was granted. A regression test reproduced the disabled-button cause: canRun depended on a cached false permission value. The gate now covers only pause/in-flight work; start checks current trust. Opening the probe and application activation refresh the displayed permission, without prompting or running. A denied attempt shows guidance, not an inert disabled control.

Window presentation previously ran synchronously during the menu action, before a cooperative activation request. Apple's activate() API explicitly does not guarantee immediate activation. Presentation now yields out of the menu action, activates, brings only the requested window to the front and repeats key-window ordering on didBecomeActive if needed. Minimized windows are restored; windows move to the active Space on explicit presentation. Closing a pending window cancels its presentation. No timers or repeated focus stealing were added. The probe window is larger and shows a progress indicator while work is in flight.

23 hosted tests pass, including cached permission, non-running refresh and deferred-close regressions. A proposed minimization test could not establish a minimized window in the hosted runner; it is not counted as runtime minimization evidence. Manual foreground/minimization behavior and live granted-access probe output remain pending. Build 2 distinguishes this build in About and reports. Official activation/window-ordering contracts: [activate()](https://developer.apple.com/documentation/appkit/nsapplication/activate()) and [orderFrontRegardless()](https://developer.apple.com/documentation/appkit/nswindow/orderfrontregardless()).

## Follow-up: system process identity, 2026-12-05 (build 3)

The owner's recording shows build 2 with Accessibility granted, followed by “unsupported” and zero visited elements after Run. This is a fast pre-traversal rejection, not evidence that clicks fail to reach the controller. Only this sanitized status is recorded here; the video and extracted frames stay in ignored local-only/ and are not published.

Production target validation reproduced the failure without any AX UI reads. Notification Center's PID, bundle identifier and executable path matched, but NSRunningApplication.launchDate was nil. Apple's [launchDate contract](https://developer.apple.com/documentation/appkit/nsrunningapplication/launchdate) limits it to apps launched by LaunchServices. Requiring it for this system process was incorrect.

The target now uses the public proc_pidinfo PROC_PIDTBSDINFO start timestamp for PID-reuse protection. It requires the exact returned struct size, matching PID, positive seconds and valid microseconds. The initialized C buffer stays within withUnsafeMutableBytes; only the start timestamp is retained. This uses system SDK libproc.h/sys/proc_info.h declarations, with no third-party dependency or process-memory inspection. Exact system bundle/executable checks and per-element PID validation remain unchanged. Missing kernel metadata fails closed with a specific reason.

The same production process-only smoke check failed before this change and passes afterward, on this Mac. No notification UI was read by that check. Kernel response validation, distinct failure propagation and repeated-run feedback tests bring the suite to 26 passing tests, with no Swift compiler warnings. Xcode's known AppIntents metadata notice remains. Test permission stubs now keep mutable state in a MainActor class instead of captured mutable local variables.

Completed results now include a run number, finish time and fixed explanation. Live AX traversal and its actual counts still require an explicit run in the updated app. Native cleanup remains disabled. This fix addresses the observed pre-traversal blocker; it does not establish notification-management feasibility.
