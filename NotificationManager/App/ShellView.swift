import SwiftUI

struct ShellView: View {
    let destination: ShellWindows.Destination
    @Bindable var shell: ShellState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(destination.rawValue)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                switch destination {
                case .settings:
                    Text(shell.isPaused ? "Paused — no automation available" : "Exploratory — no automation available")
                    Toggle("Pause automation", isOn: $shell.isPaused)
                    Toggle("Show in Dock", isOn: Binding(get: { shell.showsDockIcon }, set: { shell.setDockVisibility($0) }))
                    if shell.dockChangeFailed {
                        Text("Dock visibility could not be changed. Your previous saved preference was kept. Try again.")
                    }
                    Text("Pause and Dock visibility are saved on this Mac. Resume never starts a probe automatically.")
                        .foregroundStyle(.secondary)
                    Divider()
                    Toggle("Open at Login", isOn: Binding(get: { shell.login.isRegistered }, set: { enabled in
                        Task { await shell.login.setEnabled(enabled) }
                    }))
                    .disabled(shell.login.isUpdating || !shell.login.canChangeRegistration)
                    Text(shell.login.statusText)
                    if shell.login.isUpdating {
                        HStack {
                            ProgressView().controlSize(.small)
                            Text("Updating login registration…")
                        }
                    }
                    if let failure = shell.login.failureText { Text(failure) }
                    HStack {
                        Button("Recheck Login Status") { shell.login.refresh() }
                            .disabled(shell.login.isUpdating)
                        Button("Login Items Settings…") { shell.login.openSystemSettings() }
                    }
                    Text("Login launch uses this app’s current location. Keep it in a stable location before enabling. macOS may require approval in Login Items.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                case .probe:
                    ProbeView(probe: shell.probe)
                case .changelog:
                    Text("The offline changelog viewer is not available yet. Project changes are recorded in CHANGELOG.md in the repository.")
                case .about:
                    Text("notification-manager")
                        .font(.headline)
                    Text(versionDescription)
                    Text("Exploratory work. Notification Center inspection is manual and read-only. No cleanup is available. Do not rely on this app for important alerts.")
                }
            }
            .textSelection(.enabled)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var versionDescription: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "unknown"
        let build = info["CFBundleVersion"] as? String ?? "unknown"
        let label = info["NMBuildLabel"] as? String ?? "development"
        return "Version \(version) (\(build)) · \(label)"
    }
}
