import Foundation

enum ProbeStartError: Error { case alreadyRunning }

/// Actor gates admission; blocking reads execute on a dedicated serial queue, not the actor pool.
actor ProbeWorker {
    private let queue = DispatchQueue(label: "notification-manager.read-only-probe", qos: .utility)
    private var isRunning = false

    func run<R: ProbeReader>(
        limits: ProbeLimits = ProbeLimits(),
        cancellation: ProbeCancellation = ProbeCancellation(),
        makeReader: @escaping @Sendable () throws -> R
    ) async throws -> ProbeReport {
        guard !isRunning else { throw ProbeStartError.alreadyRunning }
        isRunning = true
        defer { isRunning = false }
        // Cancellation cannot interrupt an in-flight system call; it prevents subsequent reads.
        // https://developer.apple.com/documentation/swift/withtaskcancellationhandler(operation:oncancel:isolation:)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                queue.async {
                    guard !cancellation.isCancelled else {
                        continuation.resume(returning: ProbeReport(status: .cancelled))
                        return
                    }
                    // The reader and all of its elements are created, used and released here.
                    do {
                        let report = ProbeTraversal.run(reader: try makeReader(), limits: limits, cancellation: cancellation)
                        continuation.resume(returning: report)
                    } catch {
                        let failure = error as? ProbeFailure ?? .unknown
                        let status: ProbeStatus
                        switch failure {
                        case .permissionRequired: status = .permissionRequired
                        case .targetUnavailable: status = .targetUnavailable
                        case .unsupported, .targetIdentityUnavailable, .targetIdentityMismatch, .ambiguousTarget: status = .unsupported
                        default: status = cancellation.isCancelled ? .cancelled : .failed
                        }
                        continuation.resume(returning: ProbeReport(status: status, failures: [failure]))
                    }
                }
            }
        } onCancel: {
            cancellation.cancel()
        }
    }
}
