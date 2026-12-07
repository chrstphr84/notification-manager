import Foundation
import Testing
@testable import NotificationManager

private struct TreeReader: ProbeReader {
    var tree: [Int: [Int]] = [0: [1, 2], 1: [], 2: []]
    var failure: ProbeFailure?
    func root() throws -> Int { 0 }
    func role(of element: Int) throws -> ProbeRole {
        if let failure { throw failure }
        return .group
    }
    func childCount(of element: Int) throws -> Int { tree[element, default: []].count }
    func children(of element: Int, range: Range<Int>) throws -> [Int] {
        Array(tree[element, default: []][range])
    }
}

struct ProbeTraversalTests {
    @Test func completesSyntheticTree() {
        let report = ProbeTraversal.run(reader: TreeReader())
        #expect(report.status == .completed)
        #expect(report.visitedCount == 3)
    }

    @Test func boundsNodesDepthAndChildren() {
        #expect(ProbeTraversal.run(reader: TreeReader(), limits: ProbeLimits(maxNodes: 1)).limitsReached == [.nodes])
        #expect(ProbeTraversal.run(reader: TreeReader(), limits: ProbeLimits(maxDepth: 0)).limitsReached == [.depth])
        #expect(ProbeTraversal.run(reader: TreeReader(), limits: ProbeLimits(maxChildren: 1)).limitsReached == [.children])
    }

    @Test func detectsCycles() {
        let report = ProbeTraversal.run(reader: TreeReader(tree: [0: [0]]))
        #expect(report.status == .partial)
        #expect(report.visitedCount == 1)
        #expect(report.failures == [.repeatedElement])
    }

    @Test(arguments: [ProbeFailure.unavailable, .wrongType, .timeout, .staleElement, .targetExited, .permissionRevoked])
    func recordsTypedFailures(failure: ProbeFailure) {
        let report = ProbeTraversal.run(reader: TreeReader(failure: failure))
        #expect(report.failures.contains(failure))
        #expect(report.status == .partial)
    }

    @Test(arguments: [ProbeFailure.permissionRequired, .permissionRevoked, .targetExited, .targetUnavailable,
                      .targetIdentityUnavailable, .targetIdentityMismatch, .ambiguousTarget, .unsupported])
    func fatalIdentityAndPermissionFailuresStopTraversal(failure: ProbeFailure) {
        let report = ProbeTraversal.run(reader: TreeReader(failure: failure))
        #expect(report.visitedCount == 1)
        #expect(report.failures == [failure])
        #expect(report.status == .partial)
    }

    @Test func respectsCancellationAndDeadlineBeforeReading() {
        let cancellation = ProbeCancellation()
        cancellation.cancel()
        #expect(ProbeTraversal.run(reader: TreeReader(), cancellation: cancellation).status == .cancelled)
        #expect(ProbeTraversal.run(reader: TreeReader(), limits: ProbeLimits(seconds: 0)).limitsReached == [.deadline])
    }

    @Test func deadlineAdvancesBetweenCalls() {
        var ticks = 0.0
        let report = ProbeTraversal.run(reader: TreeReader(), limits: ProbeLimits(seconds: 1), now: {
            defer { ticks += 0.25 }
            return ticks
        })
        #expect(report.status == .partial)
        #expect(report.limitsReached.contains(.deadline))
    }

    @Test func boundsStringSummaryWithoutRetainingContent() {
        let summary = ProbeStringSummary("SENSITIVE-SENTINEL", limit: 4)
        #expect(summary.scalarCount == 4)
        #expect(summary.isTruncated)
        #expect(!String(describing: summary).contains("SENSITIVE"))
    }
}

private final class ReaderGate: Sendable {
    let started = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)

    func waitForStart() async -> Bool {
        await withCheckedContinuation { continuation in
            DispatchQueue.global().async {
                continuation.resume(returning: self.started.wait(timeout: .now() + 5) == .success)
            }
        }
    }
}

private struct WaitingReader: ProbeReader {
    let gate: ReaderGate
    func root() throws -> Int {
        gate.started.signal()
        guard gate.release.wait(timeout: .now() + 5) == .success else { throw ProbeFailure.timeout }
        return 0
    }
    func role(of element: Int) throws -> ProbeRole { .application }
    func childCount(of element: Int) throws -> Int { 0 }
    func children(of element: Int, range: Range<Int>) throws -> [Int] { [] }
}

struct ProbeWorkerTests {
    @Test func rejectsOverlapAndCancelsAfterInflightCall() async throws {
        let gate = ReaderGate()
        let worker = ProbeWorker()
        let first = Task { try await worker.run { WaitingReader(gate: gate) } }
        defer { gate.release.signal() }
        #expect(await gate.waitForStart())
        do {
            _ = try await worker.run { TreeReader() }
            Issue.record("An overlapping run must be rejected")
        } catch {
            #expect(error as? ProbeStartError == .alreadyRunning)
        }
        first.cancel()
        gate.release.signal()
        let report = try await first.value
        #expect(report.status == .cancelled)
        #expect(report.visitedCount == 0)
        let next = try await worker.run { TreeReader() }
        #expect(next.status == .completed)
    }

    @Test(arguments: [ProbeFailure.targetIdentityUnavailable, .targetIdentityMismatch, .ambiguousTarget])
    func preservesSpecificTargetFailures(failure: ProbeFailure) async throws {
        let worker = ProbeWorker()
        let report = try await worker.run(makeReader: { () throws -> TreeReader in throw failure })
        #expect(report.status == .unsupported)
        #expect(report.visitedCount == 0)
        #expect(report.failures == [failure])
    }

    @Test func neverConstructsReaderForPrecancelledRun() async throws {
        let cancellation = ProbeCancellation()
        cancellation.cancel()
        let worker = ProbeWorker()
        let report = try await worker.run(cancellation: cancellation) {
            Issue.record("Reader must not be constructed when already cancelled")
            return TreeReader()
        }
        #expect(report.status == .cancelled)
    }
}
