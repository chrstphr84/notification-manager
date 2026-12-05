import Testing
@testable import NotificationManager

private actor ProbeGate {
    private var result: CheckedContinuation<ProbeRunResult, Never>?
    private var started = false
    private var observers: [CheckedContinuation<Void, Never>] = []

    func run() async -> ProbeRunResult {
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
        result?.resume(returning: ProbeRunResult(report: ProbeReport(visitedCount: 42), content: [EphemeralContent(element: 1, attribute: .title, text: "LATE-PRIVATE-SENTINEL", isTruncated: false)]))
        result = nil
    }
}

@MainActor
private final class PermissionState {
    var granted = false
    var requests = 0
}

@MainActor
struct ProbeControllerTests {
    @Test func permissionIsExplicitAndDoesNotRun() async {
        let permission = PermissionState()
        let controller = ProbeController(isGranted: { false }, request: { permission.requests += 1 }, run: { _, _ in
            Issue.record("No runner call expected without Run and permission")
            return ProbeRunResult(report: ProbeReport())
        })
        #expect(permission.requests == 0)
        controller.recheckPermission()
        #expect(permission.requests == 0)
        controller.start()
        #expect(controller.phase == .permissionRequired)
        controller.requestPermission()
        #expect(permission.requests == 1)
        #expect(controller.report == nil)
    }

    @Test func canAttemptRunAfterPermissionChangesWithoutManualRecheck() async {
        let permission = PermissionState()
        let controller = ProbeController(isGranted: { permission.granted }, request: {}, run: { _, _ in ProbeRunResult(report: ProbeReport(visitedCount: 1)) })
        #expect(controller.canRun)
        permission.granted = true
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.permissionGranted)
        #expect(controller.report?.visitedCount == 1)
    }

    @Test func activationRefreshDoesNotStartInspection() {
        let permission = PermissionState()
        let controller = ProbeController(isGranted: { permission.granted }, request: {}, run: { _, _ in
            Issue.record("Refreshing access must not inspect")
            return ProbeRunResult(report: ProbeReport())
        })
        permission.granted = true
        controller.recheckPermission()
        #expect(controller.permissionGranted)
        #expect(!controller.isRunning)
        #expect(controller.report == nil)
    }

    @Test func closeDiscardsLateResultsAndKeepsGateClosed() async {
        let gate = ProbeGate()
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _, _ in await gate.run() })
        controller.inspectContent = true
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
        #expect(controller.content.isEmpty)
        #expect(!controller.inspectContent)
    }

    @Test func pauseCancelsWithoutAcceptingLateResults() async {
        let gate = ProbeGate()
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _, _ in await gate.run() })
        controller.inspectContent = true
        controller.start()
        await gate.waitForStart()
        controller.isPaused = true
        #expect(!controller.canRun)
        await gate.finish()
        await controller.waitForCompletion()
        #expect(controller.report == nil)
        #expect(controller.phase == .cancelled)
        #expect(controller.content.isEmpty)
        controller.isPaused = false
        #expect(controller.report == nil)
        #expect(!controller.isRunning)
    }

    @Test func completesOnlyExplicitRun() async {
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _, _ in ProbeRunResult(report: ProbeReport(visitedCount: 3)) })
        #expect(controller.report == nil)
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.report?.visitedCount == 3)
        #expect(controller.phase == .finished)
    }
    @Test func repeatedRunsHaveDistinctVisibleSequenceNumbers() async {
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _, _ in ProbeRunResult(report: ProbeReport(status: .unsupported)) })
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.runNumber == 1)
        #expect(controller.completedAt != nil)
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.runNumber == 2)
        controller.clearAndCancel()
        #expect(controller.completedAt == nil)
    }

}
