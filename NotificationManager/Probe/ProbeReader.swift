import os

/// Created and used exclusively on the serial worker. Elements never cross isolation boundaries.
protocol ProbeReader: SendableMetatype {
    associatedtype Element: Hashable
    func contentSnapshot() -> [EphemeralContent]
    func evidence() -> ProbeEvidence
    func root() throws -> Element
    func role(of element: Element) throws -> ProbeRole
    func childCount(of element: Element) throws -> Int
    func children(of element: Element, range: Range<Int>) throws -> [Element]
}

/// Short lock scopes protect only cancellation; no calls or continuations run under this lock.
/// https://developer.apple.com/documentation/os/osallocatedunfairlock
final class ProbeCancellation: Sendable {
    private let state = OSAllocatedUnfairLock(initialState: false)
    var isCancelled: Bool { state.withLock { $0 } }
    func cancel() { state.withLock { $0 = true } }
}

extension ProbeReader {
    func contentSnapshot() -> [EphemeralContent] { [] }
    func evidence() -> ProbeEvidence { ProbeEvidence() }
}
