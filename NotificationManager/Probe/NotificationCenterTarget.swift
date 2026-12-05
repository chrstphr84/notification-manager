import AppKit

struct NotificationCenterTarget: Equatable, Sendable {
    static let bundleID = "com.apple.notificationcenterui"
    static let bundlePath = "/System/Library/CoreServices/NotificationCenter.app"
    static let executablePath = bundlePath + "/Contents/MacOS/NotificationCenter"

    let pid: pid_t
    let bundleIdentifier: String
    let bundle: String
    let executable: String
    let launched: Date

    static func select(_ candidates: [Self]) throws -> Self {
        guard !candidates.isEmpty else { throw ProbeFailure.targetUnavailable }
        guard candidates.count == 1, let target = candidates.first,
              target.pid > 0, target.bundleIdentifier == bundleID,
              target.bundle == bundlePath, target.executable == executablePath else {
            throw ProbeFailure.unsupported
        }
        return target
    }

    static func discover() throws -> Self {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        guard !apps.isEmpty else { throw ProbeFailure.targetUnavailable }
        // Do not discard ambiguous or incomplete candidates and silently select another.
        return try select(apps.map { app in
            guard !app.isTerminated, let bundle = app.bundleURL, let executable = app.executableURL,
                  let launched = app.launchDate else { throw ProbeFailure.unsupported }
            return Self(pid: app.processIdentifier, bundleIdentifier: app.bundleIdentifier ?? "",
                        bundle: bundle.resolvingSymlinksInPath().path,
                        executable: executable.resolvingSymlinksInPath().path, launched: launched)
        })
    }

    func validate() throws {
        guard let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated,
              app.launchDate == launched else { throw ProbeFailure.targetExited }
        guard app.bundleIdentifier == bundleIdentifier,
              app.bundleURL?.resolvingSymlinksInPath().path == bundle,
              app.executableURL?.resolvingSymlinksInPath().path == executable else {
            throw ProbeFailure.unsupported
        }
    }
}
