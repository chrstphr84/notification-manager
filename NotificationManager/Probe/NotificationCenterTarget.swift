import AppKit
import Darwin

struct NotificationCenterTarget: Equatable, Sendable {
    static let bundleID = "com.apple.notificationcenterui"
    static let bundlePath = "/System/Library/CoreServices/NotificationCenter.app"
    static let executablePath = bundlePath + "/Contents/MacOS/NotificationCenter"

    let pid: pid_t
    let bundleIdentifier: String
    let bundle: String
    let executable: String
    // launchDate is LaunchServices-only and may be nil for this system process.
    // https://developer.apple.com/documentation/appkit/nsrunningapplication/launchdate
    let generation: ProcessGeneration

    static func select(_ candidates: [Self]) throws -> Self {
        guard !candidates.isEmpty else { throw ProbeFailure.targetUnavailable }
        guard candidates.count == 1, let target = candidates.first else { throw ProbeFailure.ambiguousTarget }
        guard target.pid > 0, target.bundleIdentifier == bundleID,
              target.bundle == bundlePath, target.executable == executablePath else {
            throw ProbeFailure.targetIdentityMismatch
        }
        return target
    }

    static func discover() throws -> Self {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        guard !apps.isEmpty else { throw ProbeFailure.targetUnavailable }
        // Do not discard ambiguous or incomplete candidates and silently select another.
        return try select(apps.map { app in
            guard !app.isTerminated, let bundle = app.bundleURL, let executable = app.executableURL else {
                throw ProbeFailure.targetIdentityUnavailable
            }
            return Self(pid: app.processIdentifier, bundleIdentifier: app.bundleIdentifier ?? "",
                        bundle: bundle.resolvingSymlinksInPath().path,
                        executable: executable.resolvingSymlinksInPath().path, generation: try ProcessGeneration.read(pid: app.processIdentifier))
        })
    }

    func validate() throws {
        guard let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated else {
            throw ProbeFailure.targetExited
        }
        guard try ProcessGeneration.read(pid: pid) == generation else { throw ProbeFailure.targetExited }
        guard app.bundleIdentifier == bundleIdentifier,
              app.bundleURL?.resolvingSymlinksInPath().path == bundle,
              app.executableURL?.resolvingSymlinksInPath().path == executable else {
            throw ProbeFailure.targetIdentityMismatch
        }
    }
}

/// Kernel process identity, independent of LaunchServices registration. Only the start
/// timestamp is retained; the other BSD metadata never leaves this function's stack.
struct ProcessGeneration: Equatable, Sendable {
    let seconds: UInt64
    let microseconds: UInt64

    init(pid: pid_t, info: proc_bsdinfo, byteCount: Int32) throws {
        guard byteCount == MemoryLayout<proc_bsdinfo>.size, pid > 0,
              info.pbi_pid == UInt32(pid), info.pbi_start_tvsec > 0,
              info.pbi_start_tvusec < 1_000_000 else { throw ProbeFailure.targetIdentityUnavailable }
        seconds = info.pbi_start_tvsec
        microseconds = info.pbi_start_tvusec
    }

    static func read(pid: pid_t) throws -> Self {
        var info = proc_bsdinfo()
        // Public SDK contract: libproc.h and sys/proc_info.h (PROC_PIDTBSDINFO).
        // The buffer is initialized, has the exact struct size, and stays scoped to the call.
        let count = withUnsafeMutableBytes(of: &info) { bytes in
            proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, bytes.baseAddress, Int32(bytes.count))
        }
        return try Self(pid: pid, info: info, byteCount: count)
    }
}
