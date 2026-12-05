import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class ShellState {
    let probe = ProbeController()
    var isPaused = false {
        didSet { probe.isPaused = isPaused }
    }
}

@MainActor
final class ShellWindows: NSObject, NSWindowDelegate {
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

    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window === controllers[.probe]?.window {
            state.probe.clearAndCancel()
        }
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
            window.delegate = self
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

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let shell = ShellWindows()

    func applicationWillTerminate(_ notification: Notification) { shell.state.probe.clearAndCancel() }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
