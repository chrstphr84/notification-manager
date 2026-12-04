import Foundation

enum ProbeStartError: Error { case alreadyRunning }

/// Actor gates admission; blocking reads execute on a dedicated serial queue, not the actor pool.
actor ProbeWorker {
    private let queue = DispatchQueue(label: "notification-manager.read-only-probe", qos: .utility)
    private var isRunning = false

    func run<R: ProbeReader>(
        limits: ProbeLimits = ProbeLimits(),
        cancellation: ProbeCancellation = ProbeCancellation(),
        makeReader: @escaping @Sendable () -> R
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
                    let report = ProbeTraversal.run(reader: makeReader(), limits: limits, cancellation: cancellation)
                    continuation.resume(returning: report)
                }
            }
        } onCancel: {
            cancellation.cancel()
        }
    }
}
