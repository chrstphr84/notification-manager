import Foundation

enum ProbeRole: Sendable { case application, group, item, other }
enum ProbeFailure: Error, Sendable {
    case permissionRequired, targetUnavailable, targetIdentityUnavailable, targetIdentityMismatch
    case ambiguousTarget, unsupported, unavailable, wrongType, timeout, staleElement
    case targetExited, permissionRevoked, repeatedElement, invalidResponse, unknown

    var stopsTraversal: Bool {
        switch self {
        case .permissionRequired, .permissionRevoked, .targetExited, .targetUnavailable,
             .targetIdentityUnavailable, .targetIdentityMismatch, .ambiguousTarget, .unsupported:
            return true
        default: return false
        }
    }
}
enum ProbeLimit: Sendable { case nodes, depth, children, deadline, metadata, content }
enum ProbeStatus: Sendable { case permissionRequired, targetUnavailable, unsupported, completed, partial, cancelled, failed }

struct ProbeReport: Sendable {
    var status: ProbeStatus = .completed
    var visitedCount = 0
    let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
    let appVersion = "\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "unknown"))"
    var limitsReached: Set<ProbeLimit> = []
    var failures: Set<ProbeFailure> = []
    var evidence = ProbeEvidence()

    var explanation: String {
        if failures.contains(.targetIdentityUnavailable) {
            return "Notification Center’s process identity could not be read. No notification UI was inspected."
        }
        if failures.contains(.ambiguousTarget) {
            return "More than one matching Notification Center process was found. Inspection stopped rather than choosing one."
        }
        if failures.contains(.targetIdentityMismatch) {
            return "The process did not match the expected system bundle and executable. No notification UI was inspected."
        }
        switch status {
        case .permissionRequired: return "Accessibility access is required. Grant access, then run again."
        case .targetUnavailable: return "Notification Center was not found. Open it manually, then run again."
        case .unsupported: return "This target could not be verified. No notification UI was inspected."
        case .completed: return "Read-only inspection finished. No notifications were changed."
        case .partial: return "Inspection returned incomplete structural data. See the limits and read failures below."
        case .cancelled: return "Inspection was cancelled."
        case .failed: return "Inspection failed. See the read failure codes below."
        }
    }

}

struct ProbeLimits: Sendable {
    let maxNodes: Int
    let maxDepth: Int
    let maxChildren: Int
    let seconds: Double

    init(maxNodes: Int = 1_000, maxDepth: Int = 20, maxChildren: Int = 100, seconds: Double = 10) {
        self.maxNodes = min(max(maxNodes, 0), 1_000)
        self.maxDepth = min(max(maxDepth, 0), 20)
        self.maxChildren = min(max(maxChildren, 0), 100)
        self.seconds = seconds.isFinite ? min(max(seconds, 0), 10) : 10
    }
}

/// Only counts are retained. Scalar limits avoid traversing arbitrarily large grapheme clusters.
struct ProbeStringSummary: Sendable {
    let scalarCount: Int
    let isTruncated: Bool

    init(_ value: String, limit: Int = 4_096) {
        let cap = min(max(limit, 0), 4_096)
        let count = value.unicodeScalars.prefix(cap + 1).count
        scalarCount = min(count, cap)
        isTruncated = count > cap
    }
}

struct ProbeEvidence: Sendable {
    var target: NotificationCenterTarget?
    var elementsWithIdentifiers = 0
    var elementsWithTextAttributes = 0
    var elementsWithActions = 0
    var possibleDismissActions = 0
    var metadataTruncated = false
    var contentTruncated = false
    var metadataFailures: Set<ProbeFailure> = []
}
