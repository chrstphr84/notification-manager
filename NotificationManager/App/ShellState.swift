import Foundation
import Observation

enum ShellSection: String, CaseIterable, Identifiable {
    case settings = "General"
    case probe = "Read-only Probe"
    case rules = "Rules"
    case changelog = "What’s New"
    var id: Self { self }
}

@MainActor
@Observable
final class ShellState {
    var section: ShellSection = .settings {
        didSet {
            if oldValue == .rules && section != .rules { rules.clearPreview() }
            if oldValue == .probe && section != .probe { probe.clearAndCancel() }
            if section == .probe { probe.recheckPermission() }
            if section == .settings { login.refresh() }
        }
    }
    let rules: RulesController
    let probe: ProbeController
    let login = LoginLaunchController()
    var isPaused: Bool {
        didSet {
            defaults.set(isPaused, forKey: "automationPaused")
            probe.isPaused = isPaused
            rules.isPaused = isPaused
        }
    }
    private(set) var showsDockIcon: Bool
    private(set) var dockChangeFailed = false
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let dockPolicy: any DockPolicy

    init(defaults: UserDefaults = .standard, dockPolicy: any DockPolicy = AppDockPolicy(),
         probe: ProbeController = ProbeController(), rules: RulesController = RulesController()) {
        self.defaults = defaults
        self.dockPolicy = dockPolicy
        self.probe = probe
        self.rules = rules
        isPaused = defaults.bool(forKey: "automationPaused")
        showsDockIcon = dockPolicy.isVisible
        // Initialization doesn't invoke didSet. Apply saved pause before any manual run is allowed.
        probe.isPaused = isPaused
        rules.isPaused = isPaused
    }

    func clearTransientPreviews() {
        probe.clearAndCancel()
        rules.clearPreview()
    }

    func restoreDockPreference() {
        applyDockVisibility(defaults.bool(forKey: "showDockIcon"), persist: false)
    }

    func setDockVisibility(_ visible: Bool) {
        applyDockVisibility(visible, persist: true)
    }

    private func applyDockVisibility(_ visible: Bool, persist: Bool) {
        guard dockPolicy.setVisible(visible) else {
            showsDockIcon = dockPolicy.isVisible
            dockChangeFailed = true
            return
        }
        showsDockIcon = dockPolicy.isVisible
        guard showsDockIcon == visible else { dockChangeFailed = true; return }
        dockChangeFailed = false
        if persist { defaults.set(visible, forKey: "showDockIcon") }
    }
}
