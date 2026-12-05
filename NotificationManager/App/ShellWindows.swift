import AppKit
import SwiftUI

@MainActor
final class ShellWindows: NSObject, NSWindowDelegate {
    enum Destination: String, CaseIterable {
        case settings = "Settings"
        case probe = "Read-only Probe"
        case changelog = "What’s New"
        case about = "About notification-manager"
    }

    let state: ShellState

    init(state: ShellState = ShellState()) {
        self.state = state
        super.init()
    }
    var isPaused: Bool {
        get { state.isPaused }
        set { state.isPaused = newValue }
    }
    private var pendingDestination: Destination?
    private var controllers: [Destination: NSWindowController] = [:]

    var status: String {
        isPaused ? "Paused — no automation available" : "Exploratory — no automation available"
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if let pendingDestination, window === controllers[pendingDestination]?.window {
            self.pendingDestination = nil
        }
        if window === controllers[.probe]?.window { state.probe.clearAndCancel() }
    }

    func window(for destination: Destination) -> NSWindow? {
        controllers[destination]?.window
    }

    @discardableResult
    func show(_ destination: Destination) -> Task<Void, Never> {
        if controllers[destination] == nil {
            // Retain one native controller per destination, including after close.
            // https://developer.apple.com/documentation/appkit/nswindowcontroller
            let window = NSWindow(contentViewController: NSHostingController(
                rootView: ShellView(destination: destination, shell: state)
            ))
            window.delegate = self
            window.title = destination.rawValue
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            switch destination {
            case .probe:
                window.setContentSize(NSSize(width: 620, height: 640))
                window.minSize = NSSize(width: 480, height: 480)
            case .settings:
                window.setContentSize(NSSize(width: 520, height: 480))
                window.minSize = NSSize(width: 420, height: 360)
            case .about, .changelog:
                window.setContentSize(NSSize(width: 460, height: 300))
                window.minSize = NSSize(width: 380, height: 240)
            }
            window.collectionBehavior.insert(.moveToActiveSpace)
            window.isReleasedWhenClosed = false
            window.center()
            controllers[destination] = NSWindowController(window: window)
        }
        pendingDestination = destination
        if destination == .probe { state.probe.recheckPermission() }
        if destination == .settings { state.login.refresh() }
        // Menu actions must finish before activation/window ordering, otherwise the
        // status menu can restore focus to the previously active application.
        return Task { @MainActor [weak self] in
            await Task.yield()
            guard let self, self.pendingDestination == destination else { return }
            NSApplication.shared.activate()
            self.presentRequestedWindow()
        }
    }

    func applicationDidBecomeActive() {
        state.probe.recheckPermission()
        state.login.refresh()
        presentRequestedWindow()
    }

    private func presentRequestedWindow() {
        guard let destination = pendingDestination, let window = window(for: destination) else { return }
        if window.isMiniaturized { window.deminiaturize(nil) }
        controllers[destination]?.showWindow(nil)
        // Only a user-requested window is brought forward; no polling or global focus tricks.
        // https://developer.apple.com/documentation/appkit/nswindow/orderfrontregardless()
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
        if NSApplication.shared.isActive { pendingDestination = nil }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let shell: ShellWindows

    override init() {
        shell = ShellWindows()
        super.init()
    }

    init(shell: ShellWindows) {
        self.shell = shell
        super.init()
    }

    // https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldhandlereopen(_:hasvisiblewindows:)
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard !hasVisibleWindows else { return true }
        shell.show(.settings)
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) { shell.state.restoreDockPreference() }

    func applicationDidBecomeActive(_ notification: Notification) { shell.applicationDidBecomeActive() }

    func applicationWillTerminate(_ notification: Notification) { shell.state.probe.clearAndCancel() }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
