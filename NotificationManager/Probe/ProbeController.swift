import Foundation
import Observation

@MainActor
@Observable
final class ProbeController {
    enum Phase: String { case idle, running, cancelled, permissionRequired, finished, failed }
    typealias Operation = @Sendable (ProbeCancellation, Bool) async throws -> ProbeRunResult

    private(set) var phase: Phase = .idle
    var inspectContent = false
    private(set) var content: [EphemeralContent] = []
    private(set) var report: ProbeReport?
    private(set) var runNumber = 0
    private(set) var completedAt: Date?
    private(set) var isRunning = false
    private(set) var permissionGranted: Bool
    var isPaused = false {
        didSet { if isPaused { cancel() } }
    }
    @ObservationIgnored private let isGranted: @MainActor () -> Bool
    @ObservationIgnored private let request: @MainActor () -> Void
    @ObservationIgnored private let run: Operation
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var token: ProbeCancellation?
    @ObservationIgnored private var runID: UUID?

    init(isGranted: @escaping @MainActor () -> Bool = AccessibilityTrust.isGranted,
         request: @escaping @MainActor () -> Void = AccessibilityTrust.request,
         run: Operation? = nil) {
        self.isGranted = isGranted
        self.request = request
        permissionGranted = isGranted()
        let worker = ProbeWorker()
        self.run = run ?? { token, includeContent in
            try await worker.inspect(cancellation: token, includeContent: includeContent) {
                try AccessibilityReader(cancellation: token, inspectContent: includeContent)
            }
        }
    }

    // Cached permission is display state, not an admission gate. start() checks live trust.
    var canRun: Bool { !isRunning && !isPaused }

    func requestPermission() {
        request()
        recheckPermission()
    }

    func recheckPermission() {
        permissionGranted = isGranted()
        if !permissionGranted && isRunning { cancel() }
    }

    func start() {
        guard !isRunning, !isPaused else { return }
        let includeContent = inspectContent
        inspectContent = false
        content = []
        report = nil
        completedAt = nil
        recheckPermission()
        guard permissionGranted else { phase = .permissionRequired; return }
        runNumber += 1
        let id = UUID()
        let cancellation = ProbeCancellation()
        runID = id
        token = cancellation
        report = nil
        isRunning = true
        phase = .running
        task = Task {
            defer { isRunning = false; token = nil; task = nil }
            do {
                let result = try await run(cancellation, includeContent)
                guard runID == id, !cancellation.isCancelled else { return }
                report = result.report
                content = includeContent ? result.content : []
                completedAt = Date()
                phase = .finished
            } catch {
                guard runID == id, !cancellation.isCancelled else { return }
                phase = .failed
            }
        }
    }

    func cancel() {
        runID = nil
        inspectContent = false
        content = []
        token?.cancel()
        task?.cancel()
        report = nil
        completedAt = nil
        phase = .cancelled
        // Admission stays closed until any in-flight call actually returns.
    }

    func clearAndCancel() { cancel(); phase = .idle }

    func waitForCompletion() async { await task?.value }
}
