import Foundation
import Testing
@testable import NotificationManager

private actor PreviewGate {
    private var request: RuleRequest?
    private var reply: CheckedContinuation<RulePreview, Never>?
    private var startWaiter: CheckedContinuation<Void, Never>?

    func run(_ value: RuleRequest) async -> RulePreview {
        request = value
        return await withCheckedContinuation { continuation in
            reply = continuation
            startWaiter?.resume()
            startWaiter = nil
        }
    }
    func waitForStart() async {
        if request != nil { return }
        await withCheckedContinuation { startWaiter = $0 }
    }
    func finish() throws {
        guard let request, let reply else { throw GateError.notStarted }
        let result = try RuleEngine.evaluate(request)
        self.reply = nil
        reply.resume(returning: result)
    }
    enum GateError: Error { case notStarted }
}

@Suite("Explicit rule previews")
@MainActor
struct RulesControllerTests {
    let reference = Date(timeIntervalSince1970: 10_000)
    var items: [RuleItem] {
        [RuleItem(source: "sample", id: "old", timestamp: reference.addingTimeInterval(-100)),
         RuleItem(source: "sample", id: "new", timestamp: reference)]
    }
    func draft() -> RuleDraft {
        var draft = RuleDraft(source: "sample")
        draft.enabled = true
        draft.keepCount = "1"
        return draft
    }

    @Test func loadAndEditNeverStartEvaluation() async {
        let controller = RulesController()
        #expect(controller.items.isEmpty)
        #expect(!controller.canPreview)
        controller.load(items, reference: reference)
        controller.drafts = [draft()]
        #expect(controller.preview == nil && !controller.isRunning)
        controller.startPreview()
        await controller.waitForCompletion()
        #expect(controller.phase == .finished)
        #expect(controller.preview?.items.filter { $0.verdict == .cleanupCandidate }.map(\.identity.id) == ["old"])
        controller.drafts[0].keepCount = "2"
        #expect(controller.preview == nil && !controller.isRunning)
    }

    @Test func pausedAdmissionAndResumeHaveNoAutomaticWork() async {
        let controller = RulesController()
        controller.load(items, reference: reference)
        controller.isPaused = true
        controller.startPreview()
        #expect(!controller.isRunning && controller.preview == nil)
        controller.isPaused = false
        #expect(!controller.isRunning && controller.preview == nil)
    }

    @Test func editingDropsLateCompletionAndBlocksOverlappingWorker() async throws {
        let gate = PreviewGate()
        let controller = RulesController(operation: { await gate.run($0) })
        controller.load(items, reference: reference)
        controller.drafts = [draft()]
        controller.startPreview()
        await gate.waitForStart()
        controller.drafts[0].keepCount = "2"
        #expect(controller.isRunning && !controller.canPreview)
        try await gate.finish()
        await controller.waitForCompletion()
        #expect(controller.preview == nil && !controller.isRunning)
    }

    @Test func pauseAndClearRejectLateResultsWithoutLosingEdits() async throws {
        let gate = PreviewGate()
        let controller = RulesController(operation: { await gate.run($0) })
        controller.load(items, reference: reference)
        controller.drafts = [draft()]
        controller.startPreview()
        await gate.waitForStart()
        controller.isPaused = true
        controller.clearPreview()
        try await gate.finish()
        await controller.waitForCompletion()
        #expect(controller.preview == nil)
        #expect(controller.items.count == 2 && controller.drafts.count == 1)
        controller.reset()
        #expect(controller.items.isEmpty && controller.drafts.isEmpty && controller.reference == nil)
    }

    @Test func invalidEditorInputShowsAnErrorAndNeverKeepsOldPreview() async {
        let controller = RulesController()
        controller.load(items, reference: reference)
        controller.drafts = [draft()]
        controller.startPreview()
        await controller.waitForCompletion()
        controller.drafts[0].keepCount = "not a number"
        controller.startPreview()
        #expect(controller.phase == .failed && controller.errorMessage != nil)
        #expect(controller.preview == nil && !controller.isRunning)
    }

    @Test func rulesDefaultDisabledAndCollectionIsBounded() {
        let controller = RulesController()
        controller.load(items, reference: reference)
        for _ in 0..<21 { controller.addRule() }
        #expect(controller.drafts.count == 20)
        #expect(controller.drafts.allSatisfy { !$0.enabled && $0.keepCount == "10" && $0.ageHours == "24" })
    }
    @Test func mismatchedGenerationCannotLeaveACompletedWorkerRunning() async {
        let controller = RulesController(operation: { request in
            RulePreview(generation: request.generation &+ 1, items: [])
        })
        controller.load(items, reference: reference)
        controller.startPreview()
        await controller.waitForCompletion()
        #expect(controller.preview == nil && !controller.isRunning)
        #expect(controller.phase != .running)
    }

    @Test func resetDuringEvaluationClearsSamplesAndRejectsLateCompletion() async throws {
        let gate = PreviewGate()
        let controller = RulesController(operation: { await gate.run($0) })
        controller.load(items, reference: reference)
        controller.startPreview()
        await gate.waitForStart()
        controller.reset()
        #expect(controller.items.isEmpty && controller.reference == nil && controller.drafts.isEmpty)
        try await gate.finish()
        await controller.waitForCompletion()
        #expect(controller.preview == nil && !controller.isRunning && !controller.canPreview)
    }

    @Test func ageAndSupersessionDraftsPreserveExplicitParameters() throws {
        var draft = RuleDraft(source: "sample")
        draft.kind = .ageLimit
        draft.ageHours = "0.5"
        let age = try draft.compiled()
        if case .ageLimit(let seconds) = age.kind { #expect(seconds == 1800) }
        else { Issue.record("Wrong rule kind") }
        draft.kind = .supersession
        draft.olderKind = "completed"
        draft.newerKind = "status"
        let supersession = try draft.compiled()
        if case .supersession(let older, let newer) = supersession.kind {
            #expect(older == "completed" && newer == "status")
        } else { Issue.record("Wrong rule kind") }
    }

}
