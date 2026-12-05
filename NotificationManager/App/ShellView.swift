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
                    Text("No automation is implemented. Dock visibility and login launch settings are coming in a later checkpoint.")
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
