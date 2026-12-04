import AppKit
import Testing
@testable import NotificationManager

@Suite(.serialized)
@MainActor
struct ShellWindowsTests {
    @Test func reusesSettingsAfterClose() throws {
        let shell = ShellWindows()
        shell.show(.settings)
        let first = try #require(shell.window(for: .settings))
        shell.show(.settings)
        #expect(shell.window(for: .settings) === first)
        first.close()
        shell.show(.settings)
        #expect(shell.window(for: .settings) === first)
        #expect(first.isVisible)
        first.close()
    }

    @Test func windowsAreIndependentAndPauseIsExplicit() throws {
        let shell = ShellWindows()
        #expect(shell.isPaused == false)
        #expect(shell.window(for: .settings) == nil)
        shell.show(.settings)
        shell.show(.probe)
        let settings = try #require(shell.window(for: .settings))
        let probe = try #require(shell.window(for: .probe))
        settings.close()
        #expect(probe.isVisible)
        shell.isPaused = true
        #expect(shell.status == "Paused — no automation available")
        probe.close()
    }
}
