import AppKit
import SwiftUI

/// https://developer.apple.com/documentation/swiftui/menubarextra
@main
struct NotificationManagerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    private var shell: ShellWindows { delegate.shell }

    var body: some Scene {
        MenuBarExtra("notification-manager", systemImage: "bell.badge") {
            Text(shell.status)
            Button(shell.isPaused ? "Resume Automation" : "Pause Automation") {
                shell.isPaused.toggle()
            }
            Divider()
            Button("Settings…") { shell.show(.settings) }
                .keyboardShortcut(",")
            Button("Read-only Probe…") { shell.show(.probe) }
            Button("What’s New…") { shell.show(.changelog) }
            Button("About…") { shell.show(.about) }
            Divider()
            Button("Quit notification-manager") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}
