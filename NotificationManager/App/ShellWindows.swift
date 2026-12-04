import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class ShellState {
    var isPaused = false
}

@MainActor
final class ShellWindows {
    enum Destination: String, CaseIterable {
        case settings = "Settings"
        case probe = "Read-only Probe"
        case changelog = "What’s New"
        case about = "About notification-manager"
    }

    let state = ShellState()
    var isPaused: Bool {
        get { state.isPaused }
        set { state.isPaused = newValue }
    }
    private var controllers: [Destination: NSWindowController] = [:]

    var status: String {
        isPaused ? "Paused — no automation available" : "Exploratory — no automation available"
    }

    func window(for destination: Destination) -> NSWindow? {
        controllers[destination]?.window
    }

    func show(_ destination: Destination) {
        if controllers[destination] == nil {
            // Retain one native controller per destination, including after close.
            // https://developer.apple.com/documentation/appkit/nswindowcontroller
            let window = NSWindow(contentViewController: NSHostingController(
                rootView: ShellView(destination: destination, shell: state)
            ))
            window.title = destination.rawValue
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 460, height: 300))
            window.minSize = NSSize(width: 380, height: 240)
            window.isReleasedWhenClosed = false
            window.center()
            controllers[destination] = NSWindowController(window: window)
        }
        controllers[destination]?.showWindow(nil)
        window(for: destination)?.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
