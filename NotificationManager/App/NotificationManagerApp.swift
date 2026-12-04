import AppKit
import SwiftUI

/// Menu-bar lifecycle follows Apple's MenuBarExtra contract:
/// https://developer.apple.com/documentation/swiftui/menubarextra
@main
struct NotificationManagerApp: App {
    var body: some Scene {
        MenuBarExtra("notification-manager", systemImage: "bell.badge") {
            Text("Exploratory — no automation available")
            Divider()
            Button("Quit notification-manager") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
