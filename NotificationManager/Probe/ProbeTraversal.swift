import Foundation

struct ProbeTraversal {
    static func run<R: ProbeReader>(
        reader: R,
        limits: ProbeLimits = ProbeLimits(),
        cancellation: ProbeCancellation = ProbeCancellation(),
        now: () -> Double = { ProcessInfo.processInfo.systemUptime }
    ) -> ProbeReport {
        var report = ProbeReport()
        var visited: Set<R.Element> = []
        let started = now()
        var stopped = false

        func check() -> Bool {
            if cancellation.isCancelled {
                report.status = .cancelled
                stopped = true
            } else if now() - started >= limits.seconds {
                report.limitsReached.insert(.deadline)
                stopped = true
            }
            return !stopped
        }

        func record(_ error: Error) {
            let failure = error as? ProbeFailure ?? .unknown
            report.failures.insert(failure)
            if failure == .permissionRevoked || failure == .targetExited { stopped = true }
        }

        func visit(_ element: R.Element, depth: Int) {
            guard check() else { return }
            guard report.visitedCount < limits.maxNodes else {
                report.limitsReached.insert(.nodes)
                return
            }
            guard visited.insert(element).inserted else {
                report.failures.insert(.repeatedElement)
                return
            }
            report.visitedCount += 1
            do {
                guard check() else { return }
                _ = try reader.role(of: element)
            } catch { record(error) }
            guard check() else { return }
            do {
                let count = try reader.childCount(of: element)
                guard count >= 0 else { throw ProbeFailure.invalidResponse }
                guard count > 0 else { return }
                guard depth < limits.maxDepth else {
                    report.limitsReached.insert(.depth)
                    return
                }
                guard report.visitedCount < limits.maxNodes else {
                    report.limitsReached.insert(.nodes)
                    return
                }
                let requested = min(count, limits.maxChildren)
                if requested < count { report.limitsReached.insert(.children) }
                guard requested > 0, check() else { return }
                let children = try reader.children(of: element, range: 0..<requested)
                guard children.count <= requested else { throw ProbeFailure.invalidResponse }
                if children.count < requested { report.failures.insert(.staleElement) }
                guard check() else { return }
                for child in children {
                    guard check() else { break }
                    visit(child, depth: depth + 1)
                    if report.visitedCount >= limits.maxNodes {
                        // Remaining siblings are not visited once the budget is exhausted.
                        break
                    }
                }
                if children.count > 0, report.visitedCount >= limits.maxNodes {
                    // Mark a limit only when there are unvisited children in this batch.
                    if children.contains(where: { !visited.contains($0) }) { report.limitsReached.insert(.nodes) }
                }
            } catch { record(error) }
        }

        if check() {
            do {
                let root = try reader.root()
                if check() { visit(root, depth: 0) }
            } catch {
                record(error)
                report.status = .failed
            }
        }
        report.evidence = reader.evidence()
        report.failures.formUnion(report.evidence.metadataFailures)
        if report.evidence.contentTruncated { report.limitsReached.insert(.content) }
        if report.evidence.metadataTruncated { report.limitsReached.insert(.metadata) }
        if cancellation.isCancelled { report.status = .cancelled }
        if report.status == .completed, !report.limitsReached.isEmpty || !report.failures.isEmpty {
            report.status = .partial
        }
        return report
    }
}
