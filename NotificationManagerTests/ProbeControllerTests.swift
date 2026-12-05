import Testing
@testable import NotificationManager

private actor ProbeGate {
    private var result: CheckedContinuation<ProbeReport, Never>?
    private var started = false
    private var observers: [CheckedContinuation<Void, Never>] = []

    func run() async -> ProbeReport {
        await withCheckedContinuation { continuation in
            result = continuation
            started = true
            observers.forEach { $0.resume() }
            observers.removeAll()
        }
    }
    func waitForStart() async {
        if started { return }
        await withCheckedContinuation { observers.append($0) }
    }
    func finish() {
        result?.resume(returning: ProbeReport(visitedCount: 42))
        result = nil
    }
}

@MainActor
struct ProbeControllerTests {
    @Test func permissionIsExplicitAndDoesNotRun() async {
        var requests = 0
        let controller = ProbeController(isGranted: { false }, request: { requests += 1 }, run: { _ in
            Issue.record("No runner call expected without Run and permission")
            return ProbeReport()
        })
        #expect(requests == 0)
        controller.recheckPermission()
        #expect(requests == 0)
        controller.start()
        #expect(controller.phase == .permissionRequired)
        controller.requestPermission()
        #expect(requests == 1)
        #expect(controller.report == nil)
    }

    @Test func canAttemptRunAfterPermissionChangesWithoutManualRecheck() async {
        var granted = false
        let controller = ProbeController(isGranted: { granted }, request: {}, run: { _ in ProbeReport(visitedCount: 1) })
        #expect(controller.canRun)
        granted = true
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.permissionGranted)
        #expect(controller.report?.visitedCount == 1)
    }

    @Test func activationRefreshDoesNotStartInspection() {
        var granted = false
        let controller = ProbeController(isGranted: { granted }, request: {}, run: { _ in
            Issue.record("Refreshing access must not inspect")
            return ProbeReport()
        })
        granted = true
        controller.recheckPermission()
        #expect(controller.permissionGranted)
        #expect(!controller.isRunning)
        #expect(controller.report == nil)
    }

    @Test func closeDiscardsLateResultsAndKeepsGateClosed() async {
        let gate = ProbeGate()
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _ in await gate.run() })
        controller.start()
        await gate.waitForStart()
        controller.clearAndCancel()
        #expect(controller.isRunning)
        #expect(controller.report == nil)
        controller.start()
        await gate.finish()
        await controller.waitForCompletion()
        #expect(!controller.isRunning)
        #expect(controller.report == nil)
        #expect(controller.phase == .idle)
    }

    @Test func pauseCancelsWithoutAcceptingLateResults() async {
        let gate = ProbeGate()
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _ in await gate.run() })
        controller.start()
        await gate.waitForStart()
        controller.isPaused = true
        #expect(!controller.canRun)
        await gate.finish()
        await controller.waitForCompletion()
        #expect(controller.report == nil)
        #expect(controller.phase == .cancelled)
        controller.isPaused = false
        #expect(controller.report == nil)
        #expect(!controller.isRunning)
    }

    @Test func completesOnlyExplicitRun() async {
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _ in ProbeReport(visitedCount: 3) })
        #expect(controller.report == nil)
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.report?.visitedCount == 3)
        #expect(controller.phase == .finished)
    }
}
