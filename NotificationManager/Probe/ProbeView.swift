import SwiftUI

struct ProbeView: View {
    @Bindable var probe: ProbeController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Manual inspection only. Open Notification Center yourself and use nonsensitive test notifications. This probe never clicks, dismisses, expands or scrolls items.")
            Label(probe.permissionGranted ? "Accessibility access granted" : "Accessibility access required",
                  systemImage: probe.permissionGranted ? "checkmark.shield" : "lock.shield")
            HStack {
                if !probe.permissionGranted {
                    Button("Request Accessibility Access") { probe.requestPermission() }
                        .disabled(probe.isRunning)
                }
                Button("Recheck Permission") { probe.recheckPermission() }
                    .disabled(probe.isRunning)
            }
            if !probe.permissionGranted {
                Text("Enable this app in System Settings → Privacy & Security → Accessibility, then recheck. Permission alone does not start a run.")
                    .foregroundStyle(.secondary)
            }
            HStack {
                Button(probe.permissionGranted ? "Run Read-only Probe" : "Check Access & Run") { probe.start() }
                    .disabled(!probe.canRun)
                    .help("Checks current Accessibility access before starting a manual read-only inspection.")
                Button("Cancel") { probe.cancel() }
                    .disabled(!probe.isRunning)
                Button("Clear") { probe.clearAndCancel() }
            }
            if probe.isPaused { Text("Paused. Resume automation from Settings or the menu to allow a manual run.") }
            if probe.isRunning {
                HStack {
                    ProgressView().controlSize(.small)
                    Text(probe.phase == .running ? "Inspecting…" : "Cancelling — waiting for an in-flight read…")
                }
            } else if let report = probe.report {
                reportView(report)
            } else {
                Text(statusText)
                    .foregroundStyle(.secondary)
            }
            Text("Structural mode: notification text, identifiers and descriptions are not read. Reports stay in memory and clear on close. Content inspection and export are not available in this checkpoint.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func reportView(_ report: ProbeReport) -> some View {
        Divider()
        Text("Run \(probe.runNumber): \(String(describing: report.status))")
            .font(.headline)
        Text(report.explanation)
        if let completedAt = probe.completedAt {
            Text("Finished at \(completedAt.formatted(date: .omitted, time: .standard))")
                .font(.caption)
        }
        Text("Elements visited: \(report.visitedCount)")
        Text("Limits: 1,000 elements · depth 20 · 100 children · 10-second traversal budget · 1-second AX timeout")
        if !report.limitsReached.isEmpty {
            Text("Limits reached: \(report.limitsReached.map { String(describing: $0) }.sorted().joined(separator: ", "))")
        }
        if !report.failures.isEmpty {
            Text("Unavailable or incomplete reads: \(report.failures.map { String(describing: $0) }.sorted().joined(separator: ", "))")
        }
        if let target = report.evidence.target {
            Text("UI owner: \(target.bundleIdentifier) · PID \(target.pid)")
            Text(target.executable).font(.caption)
        }
        Text("Identifier attributes exposed: \(report.evidence.elementsWithIdentifiers)")
        Text("Text-bearing attributes exposed: \(report.evidence.elementsWithTextAttributes)")
        Text("Elements exposing recognized actions: \(report.evidence.elementsWithActions)")
        Text("Possible dismiss action names: \(report.evidence.possibleDismissActions) — semantics unverified")
        Text("Source identity, stable item identity, timestamps and grouping semantics remain unverified. No cleanup is enabled.")
        Text(report.osVersion).font(.caption)
        Text("App: \(report.appVersion)").font(.caption)
    }

    private var statusText: String {
        switch probe.phase {
        case .idle: return probe.permissionGranted ? "Ready for a manual run. No inspection has started." : "Accessibility access is required. Check Access & Run will recheck it without requesting permission."
        case .permissionRequired: return "Grant access and recheck before running."
        case .cancelled: return "Cancelled. Results cleared."
        case .failed: return "The run could not start. Recheck permission and try again."
        case .running: return "Inspecting…"
        case .finished: return "Finished."
        }
    }
}
