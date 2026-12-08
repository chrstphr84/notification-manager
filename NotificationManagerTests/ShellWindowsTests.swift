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

    @Test func sectionsShareOneWindowWithoutCustomAboutDestination() async throws {
        let suite = "notification-manager-windows.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let shell = ShellWindows(state: ShellState(defaults: defaults, dockPolicy: TestDockPolicy()))
        #expect(shell.isPaused == false)
        #expect(shell.window(for: .settings) == nil)
        await shell.show(.settings).value
        await shell.show(.probe).value
        let main = try #require(shell.window(for: .settings))
        #expect(shell.window(for: .probe) === main)
        await shell.show(.changelog).value
        #expect(shell.window(for: .changelog) === main)
        #expect(shell.state.section == .changelog)
        #expect(main.tabbingMode == .disallowed)
        #expect(main.isVisible)
        shell.isPaused = true
        #expect(shell.status == "Paused — no automation available")
        main.close()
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

    @Test func rapidMenuSelectionsChooseLastSectionWithoutHiddenWindows() async throws {
        let suite = "notification-manager-routing.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = ShellState(defaults: defaults, dockPolicy: TestDockPolicy())
        let shell = ShellWindows(state: state)
        let probe = shell.show(.probe)
        let changes = shell.show(.changelog)
        await probe.value
        await changes.value
        #expect(state.section == .changelog)
        let window = try #require(shell.window(for: .changelog))
        #expect(shell.window(for: .probe) === window)
        #expect(window.isVisible)
        state.section = .probe
        state.probe.inspectContent = true
        state.section = .settings
        #expect(!state.probe.inspectContent)
        #expect(state.probe.content.isEmpty)
        window.close()
        #expect(shell.window(for: .probe)?.isVisible == false)
    }

    @Test func windowCloseAndTerminationClearRulePreviews() async throws {
        let suite = "notification-manager-rules-close.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = ShellState(defaults: defaults, dockPolicy: TestDockPolicy())
        let shell = ShellWindows(state: state)
        await shell.show(.settings).value
        state.rules.load(SampleItems.items, reference: SampleItems.reference)
        state.rules.startPreview()
        await state.rules.waitForCompletion()
        #expect(state.rules.preview != nil)
        let window = try #require(shell.window(for: .settings))
        window.close()
        #expect(state.rules.preview == nil)
        state.rules.startPreview()
        AppDelegate(shell: shell).applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
        await state.rules.waitForCompletion()
        #expect(state.rules.preview == nil && !state.rules.isRunning)
    }

}
