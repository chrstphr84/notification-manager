import Foundation
import Testing
@testable import NotificationManager

@MainActor
final class TestDockPolicy: DockPolicy {
    var isVisible = false
    var succeeds = true
    func setVisible(_ visible: Bool) -> Bool {
        guard succeeds else { return false }
        isVisible = visible
        return true
    }
}

@MainActor
struct SettingsTests {
    private func defaults() throws -> (UserDefaults, String) {
        let name = "notification-manager-tests.\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: name)), name)
    }

    @Test func pausePersistsAndBlocksProbeAfterRestart() throws {
        let (store, name) = try defaults()
        defer { store.removePersistentDomain(forName: name) }
        let first = ShellState(defaults: store, dockPolicy: TestDockPolicy())
        #expect(!first.isPaused)
        first.isPaused = true
        let restarted = ShellState(defaults: store, dockPolicy: TestDockPolicy())
        #expect(restarted.isPaused)
        #expect(restarted.probe.isPaused)
        #expect(!restarted.probe.canRun)
        #expect(!restarted.probe.isRunning)
        restarted.isPaused = false
        #expect(!ShellState(defaults: store, dockPolicy: TestDockPolicy()).isPaused)
    }

    @Test func dockPreferencePersistsOnlyOnSuccess() throws {
        let (store, name) = try defaults()
        defer { store.removePersistentDomain(forName: name) }
        let policy = TestDockPolicy()
        let state = ShellState(defaults: store, dockPolicy: policy)
        policy.succeeds = false
        state.setDockVisibility(true)
        #expect(!state.showsDockIcon)
        #expect(state.dockChangeFailed)
        let restoredPolicy = TestDockPolicy()
        let restarted = ShellState(defaults: store, dockPolicy: restoredPolicy)
        restarted.restoreDockPreference()
        #expect(!restoredPolicy.isVisible)
        policy.succeeds = true
        state.setDockVisibility(true)
        #expect(state.showsDockIcon)
        #expect(!state.dockChangeFailed)
        ShellState(defaults: store, dockPolicy: restoredPolicy).restoreDockPreference()
        #expect(restoredPolicy.isVisible)
        policy.succeeds = false
        state.setDockVisibility(false)
        #expect(state.showsDockIcon)
        let again = TestDockPolicy()
        ShellState(defaults: store, dockPolicy: again).restoreDockPreference()
        #expect(again.isVisible)
    }
    @Test func savedPauseReachesRulesBeforeAdmissionAndResumeDoesNotPreview() async throws {
        let (store, name) = try defaults()
        defer { store.removePersistentDomain(forName: name) }
        store.set(true, forKey: "automationPaused")
        let rules = RulesController()
        rules.load(SampleItems.items, reference: SampleItems.reference)
        let state = ShellState(defaults: store, dockPolicy: TestDockPolicy(), rules: rules)
        #expect(state.rules.isPaused)
        state.rules.startPreview()
        await state.rules.waitForCompletion()
        #expect(state.rules.preview == nil)
        state.isPaused = false
        #expect(!state.rules.isPaused && !state.probe.isPaused)
        #expect(!state.rules.isRunning && state.rules.preview == nil)
        state.rules.startPreview()
        await state.rules.waitForCompletion()
        #expect(state.rules.preview != nil)
        state.isPaused = true
        #expect(state.rules.preview == nil && state.rules.isPaused && state.probe.isPaused)
    }

    @Test func leavingRulesClearsPreviewButRetainsSampleEdits() async throws {
        let (store, name) = try defaults()
        defer { store.removePersistentDomain(forName: name) }
        let state = ShellState(defaults: store, dockPolicy: TestDockPolicy())
        state.section = .rules
        state.rules.load(SampleItems.items, reference: SampleItems.reference)
        state.rules.addRule()
        state.rules.drafts[0].enabled = true
        state.rules.startPreview()
        await state.rules.waitForCompletion()
        #expect(state.rules.preview != nil)
        state.section = .settings
        #expect(state.rules.preview == nil && state.rules.items.count == 7)
        #expect(state.rules.drafts.first?.enabled == true)
        state.section = .rules
        #expect(!state.rules.isRunning && state.rules.preview == nil)
    }

}
