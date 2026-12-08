import Foundation
import Observation

@MainActor
@Observable
final class RulesController {
    enum Phase { case idle, running, cancelled, finished, failed }
    typealias Operation = @Sendable (RuleRequest) async throws -> RulePreview

    private(set) var items: [RuleItem] = []
    private(set) var reference: Date?
    var drafts: [RuleDraft] = [] { didSet { invalidate() } }
    private(set) var preview: RulePreview?
    private(set) var errorMessage: String?
    private(set) var phase: Phase = .idle
    private(set) var isRunning = false
    var isPaused = false { didSet { if isPaused { clearPreview() } } }
    @ObservationIgnored private var generation: UInt64 = 0
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let operation: Operation

    init(operation: @escaping Operation = RulesController.evaluateOffMain) {
        self.operation = operation
    }

    var canPreview: Bool { !isPaused && !isRunning && !items.isEmpty }
    var sources: [RuleToken] { Array(Set(items.map(\.source))).sorted() }

    func load(_ items: [RuleItem], reference: Date) {
        clearPreview()
        self.items = items
        self.reference = reference
        drafts = []
    }

    func addRule() {
        guard drafts.count < 20, let source = sources.first else { return }
        drafts.append(RuleDraft(source: source))
    }

    func removeRule(_ id: UUID) { drafts.removeAll { $0.id == id } }

    func reset() {
        clearPreview()
        items = []
        reference = nil
        drafts = []
    }

    func clearPreview() { invalidate() }

    private func invalidate() {
        generation &+= 1
        task?.cancel()
        preview = nil
        errorMessage = nil
        phase = isRunning ? .cancelled : .idle
        // Keep admission closed until the previous worker has actually returned.
    }

    func startPreview() {
        guard canPreview, let reference else { return }
        invalidate()
        let request: RuleRequest
        do {
            request = try RuleRequest(items: items, rules: drafts.map { try $0.compiled() },
                                      reference: reference, generation: generation)
        } catch {
            fail(error)
            return
        }
        isRunning = true
        phase = .running
        task = Task {
            defer { isRunning = false; task = nil }
            do {
                let result = try await operation(request)
                guard generation == request.generation, !Task.isCancelled, !isPaused else { return }
                guard result.generation == request.generation else {
                    phase = .failed
                    errorMessage = "The preview returned an outdated result. Try Preview again. No items were changed."
                    return
                }
                preview = result
                phase = .finished
            } catch {
                guard generation == request.generation, !Task.isCancelled, !isPaused else { return }
                if error is CancellationError { phase = .cancelled } else { fail(error) }
            }
        }
    }

    private func fail(_ error: any Error) {
        preview = nil
        phase = .failed
        switch error {
        case RuleValidationError.invalidKeepCount:
            errorMessage = "Keep newest N must be a whole number from 1 to 1,000."
        case RuleValidationError.invalidDuration:
            errorMessage = "Age must be between 1 minute and 8,760 hours (365 fixed days)."
        case is RuleValidationError:
            errorMessage = "The sample or rule configuration is invalid. Reset and load the sample items again."
        default:
            errorMessage = "The preview could not finish. Try again. No items were changed."
        }
    }

    func waitForCompletion() async { await task?.value }

    @concurrent
    nonisolated private static func evaluateOffMain(_ request: RuleRequest) async throws -> RulePreview {
        // Run on the generic executor in the same task, preserving cancellation automatically.
        try RuleEngine.evaluate(request)
    }
}
