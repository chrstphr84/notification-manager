import AppKit
import Testing
@testable import NotificationManager

@Suite(.serialized)
@MainActor
struct ShellWindowsTests {
    @Test func reusesSettingsAfterClose() async throws {
        let suite = "notification-manager-windows.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let shell = ShellWindows(state: ShellState(defaults: defaults, dockPolicy: TestDockPolicy()))
        await shell.show(.settings).value
        let first = try #require(shell.window(for: .settings))
        await shell.show(.settings).value
        #expect(shell.window(for: .settings) === first)
        first.close()
        await shell.show(.settings).value
        #expect(shell.window(for: .settings) === first)
        #expect(first.isVisible)
        first.close()
    }

    @Test func windowsAreIndependentAndPauseIsExplicit() async throws {
        let suite = "notification-manager-windows.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let shell = ShellWindows(state: ShellState(defaults: defaults, dockPolicy: TestDockPolicy()))
        #expect(shell.isPaused == false)
        #expect(shell.window(for: .settings) == nil)
        await shell.show(.settings).value
        await shell.show(.probe).value
        let settings = try #require(shell.window(for: .settings))
        let probe = try #require(shell.window(for: .probe))
        settings.close()
        #expect(probe.isVisible)
        shell.isPaused = true
        #expect(shell.status == "Paused — no automation available")
        probe.close()
    }
    @Test func closingBeforeDeferredPresentationDoesNotReopenWindow() async throws {
        let suite = "notification-manager-windows.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let shell = ShellWindows(state: ShellState(defaults: defaults, dockPolicy: TestDockPolicy()))
        let presentation = shell.show(.settings)
        let window = try #require(shell.window(for: .settings))
        window.close()
        await presentation.value
        #expect(!window.isVisible)
    }

    @Test func dockReopenCreatesSettingsOnlyWhenNoWindowIsVisible() throws {
        let suite = "notification-manager-reopen.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let shell = ShellWindows(state: ShellState(defaults: defaults, dockPolicy: TestDockPolicy()))
        let delegate = AppDelegate(shell: shell)
        #expect(delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: true))
        #expect(shell.window(for: .settings) == nil)
        #expect(!delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false))
        let settings = try #require(shell.window(for: .settings))
        settings.close()
    }

}
