import AppKit

@MainActor
protocol DockPolicy {
    var isVisible: Bool { get }
    func setVisible(_ visible: Bool) -> Bool
}

@MainActor
struct AppDockPolicy: DockPolicy {
    var isVisible: Bool { NSApplication.shared.activationPolicy() == .regular }

    func setVisible(_ visible: Bool) -> Bool {
        let application = NSApplication.shared
        let window = application.keyWindow
        let wasVisible = window?.isVisible == true
        // https://developer.apple.com/documentation/appkit/nsapplication/setactivationpolicy(_:)
        guard application.setActivationPolicy(visible ? .regular : .accessory) else { return false }
        if wasVisible {
            application.activate()
            window?.orderFrontRegardless()
            window?.makeKeyAndOrderFront(nil)
        }
        return true
    }
}
