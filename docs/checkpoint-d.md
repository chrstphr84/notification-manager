# Checkpoint D: per-run content and sanitized export

2026-12-05, build 4. Owner authorized continued roadmap work past Checkpoint C while its remaining live evidence stays open. Tasks 7–8 are implemented and tested; live content and native Save panel interaction remain pending. No native notification mutation or cleanup exists.

## Behavior

Structural inspection remains the default. The user must select content inspection for each run. Starting consumes that consent, including when permission is absent; a subsequent run needs fresh consent. The read-only adapter requests only exposed title, description, value, identifier and URL attributes in opted-in runs. Only string and URL values are retained. Each of the 64 maximum entries is bounded to 4,096 Unicode scalars. Hitting an entry/string cap marks the report partial through a typed content limit. CF APIs may allocate a complete returned value before the app can bound its retained copy; this is not a hard bound on system-call allocation.

Raw entries are returned separately from ProbeReport in a non-Codable result type and held only by the temporary controller/view. Structural runs reject content even if an injected runner incorrectly supplies it. Close, cancellation, pause, Clear and subsequent starts drop retained content. Cancellation still waits for in-flight system calls and rejects late results. Clearing is app-level retention control, not a secure-memory-erasure guarantee; OS diagnostics are outside the app's guarantees.

Sanitized export accepts only ProbeReport and encodes a private, explicit schema: schema version, OS/app version, typed status/failures/limits, visited count, a target-verified Boolean and structural observation counts. No raw entries, arbitrary AX names/errors, target paths, identifiers or links can enter through that model. Source/item identity and action semantics remain explicitly unverified. The preview displays the exact immutable bytes used by Save, rather than regenerating data after user review. The native Save panel chooses the destination; only file URLs are accepted. Cancel writes nothing and errors show fixed guidance. Saved sanitized files persist intentionally until the user removes them.

## Verification and review

- Full Swift 6 hosted suite: 33 tests pass on the target Mac. Apple Development signature verified, app version 0.1.0/build 4. No Swift compiler warnings; Xcode's known AppIntents extraction notice remains. Ignored local evidence: local-only/checkpoint-d-tests.log and build/Logs/Test/.
- Tests cover default-off capture, scalar/entry bounds, per-run consent consumption, raw-content rejection in structural mode and late-result clearing after close/pause.
- Export tests inject private sentinel strings, URL/path fields and content, assert the exact exported key allowlist, verify absent sentinels, compare saved bytes to preview, verify no files on cancellation, and exercise write errors and non-file destinations.
- Reviewed API scope, CF type checks/lifetimes, reader isolation, cancellation, ownership and dependencies. The same target/process checks apply to each content read. No timers, observers for continuous capture, persistence layer, networking, logging, raw export, new package or generic abstraction was added. The small worker wrapper retains structural callers while sharing the existing single-run gate.
- Original code informed by [NSSavePanel](https://developer.apple.com/documentation/appkit/nssavepanel), [JSONEncoder](https://developer.apple.com/documentation/foundation/jsonencoder) and [DisclosureGroup](https://developer.apple.com/documentation/swiftui/disclosuregroup); AX signatures were checked in the selected SDK. No external implementation was copied.

## Pending manual checks

Quit the old copy and reopen build 4. Run with default structural mode and verify no content appears. With nonsensitive synthetic notifications, opt in once, run, expand the temporary content section and verify bounds/partial notices as applicable. Run again without opting in and verify content clears. Exercise pause, Clear and close during a run.

Open Preview Sanitized Export, inspect its field list, cancel Save and verify no file. Save a synthetic report to local-only/ and compare the bytes with the preview. Exercise native keyboard and VoiceOver navigation, light/dark appearance and increased contrast. Automated writer tests do not establish native panel interaction quality. No live content inspection or granted-access feasibility result was collected by the development agent.

Checkpoint D review is pending before Tasks 9–10: persistent pause/Dock controls and actual system-managed login launch. Earlier live permission/revocation and Notification Center evidence checks remain open; no unsupported platform compatibility or cleanup claim is made.
