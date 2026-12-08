import AppKit
import SwiftUI

@MainActor
final class ShellWindows: NSObject, NSWindowDelegate {
    enum Destination: String, CaseIterable {
        case settings = "Settings"
        case probe = "Read-only Probe"
        case rules = "Rules"
        case changelog = "What’s New"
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
    private struct Presentation {
        let id: UUID
        let window: NSWindow
        var ready = false
    }
    private var pending: Presentation?
    private var mainController: NSWindowController?

    var status: String {
        isPaused ? "Paused — no automation available" : "Exploratory — no automation available"
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if pending?.window === window { pending = nil }
        if window === mainController?.window { state.clearTransientPreviews() }
    }

    func window(for destination: Destination) -> NSWindow? {
        mainController?.window
    }

    @discardableResult
    func show(_ destination: Destination) -> Task<Void, Never> {
        switch destination {
        case .settings: state.section = .settings
        case .probe: state.section = .probe
        case .rules: state.section = .rules
        case .changelog: state.section = .changelog
        }
        if window(for: destination) == nil { createWindow() }
        let id = UUID()
        if let window = window(for: destination) { pending = Presentation(id: id, window: window) }
        return Task { @MainActor [weak self] in
            // Task.yield alone can resume while a status menu is still tracking.
            // Resume only after the main run loop returns to default mode.
            // https://developer.apple.com/documentation/foundation/runloop/perform(inmodes:block:)
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                RunLoop.main.perform(inModes: [.default]) { continuation.resume() }
            }
            guard let self, self.pending?.id == id else { return }
            self.pending?.ready = true
            NSApplication.shared.activate()
            self.presentRequestedWindow()
        }
    }

    private func createWindow() {
        let content = MainWindowView(shell: state)
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.delegate = self
        window.title = "notification-manager"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.tabbingMode = .disallowed
        window.setContentSize(NSSize(width: 720, height: 680))
        window.minSize = NSSize(width: 580, height: 480)
        window.collectionBehavior.insert(.moveToActiveSpace)
        window.isReleasedWhenClosed = false
        window.center()
        let controller = NSWindowController(window: window)
        mainController = controller
    }

    func applicationDidBecomeActive() {
        state.probe.recheckPermission()
        state.login.refresh()
        presentRequestedWindow()
    }

    private func presentRequestedWindow() {
        guard let pending, pending.ready else { return }
        let window = pending.window
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
        if NSApplication.shared.isActive { self.pending = nil }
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

    func applicationWillTerminate(_ notification: Notification) { shell.state.clearTransientPreviews() }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
