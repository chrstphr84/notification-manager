import SwiftUI

enum RulesPresentation {
    static func ordered(_ items: [RuleItem], reference: Date) -> [RuleItem] {
        func validTime(_ item: RuleItem) -> Date? {
            guard let time = item.timestamp, time.timeIntervalSince1970.isFinite, time <= reference else { return nil }
            return time
        }
        return items.sorted { lhs, rhs in
            if lhs.source != rhs.source { return lhs.source < rhs.source }
            switch (validTime(lhs), validTime(rhs)) {
            case (let left?, let right?): return left == right ? lhs.id < rhs.id : left > right
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return lhs.id < rhs.id
            }
        }
    }

    static func label(_ verdict: RuleVerdict) -> String {
        switch verdict {
        case .kept: "Kept"
        case .cleanupCandidate: "Cleanup candidate"
        case .ineligible: "Insufficient metadata"
        }
    }

    static func reason(_ reason: RuleReason) -> String {
        switch reason {
        case .rank(let position, let retainedCount):
            "Rank \(position) by time; retain the newest \(retainedCount)."
        case .age(let cutoff): "Compare timestamp with \(cutoff.formatted(.iso8601)); the exact cutoff is kept."
        case .supersededBy(let identity): "Newer successor: \(identity.source.value) / \(identity.id.value)."
        case .noSuccessor: "No qualifying newer successor."
        case .insufficientMetadata(let fields):
            "Missing or unconfirmed: " + fields.map {
                switch $0 {
                case .timestamp: "timestamp"
                case .kind: "kind"
                case .correlationKey: "correlation key"
                }
            }.joined(separator: ", ") + "."
        case .differentSource: "Different source; rule does not apply."
        case .differentKind: "Different kind; rule does not apply."
        }
    }

    static func matchLabel(_ match: RuleMatch) -> String {
        switch match {
        case .matching: "Cleanup match"
        case .notMatching: "No cleanup match"
        case .notApplicable: "Not applicable"
        case .insufficientMetadata: "Insufficient metadata"
        }
    }
}

struct RuleResultsView: View {
    let controller: RulesController

    var body: some View {
        if let reference = controller.reference {
            let previews = Dictionary(uniqueKeysWithValues: (controller.preview?.items ?? []).map { ($0.identity, $0) })
            VStack(alignment: .leading, spacing: 12) {
                Text("Sample items — newest first per source").font(.headline)
                if let preview = controller.preview {
                    Text("Cleanup candidates: \(preview.items.filter { $0.verdict == .cleanupCandidate }.count) · Kept: \(preview.items.filter { $0.verdict == .kept }.count) · Insufficient metadata: \(preview.items.filter { $0.verdict == .ineligible }.count)")
                }
                ForEach(RulesPresentation.ordered(controller.items, reference: reference), id: \.identity) { item in
                    GroupBox {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(item.source.value) / \(item.id.value)").font(.headline)
                            if let time = item.timestamp, time.timeIntervalSince1970.isFinite {
                                Text("Timestamp: \(time.formatted(.iso8601))")
                            } else { Text("Timestamp: unknown or invalid") }
                            Text("Kind: \(item.kind?.value ?? "unknown") · Key: \(item.correlationKey?.value ?? "unknown")")
                            if let result = previews[item.identity] {
                                Text(RulesPresentation.label(result.verdict)).bold()
                                if result.outcomes.isEmpty { Text("No enabled rules; kept.") }
                                ForEach(result.outcomes, id: \.ruleID) { outcome in
                                    let number = controller.drafts.firstIndex { RuleToken($0.id.uuidString) == outcome.ruleID }.map { $0 + 1 } ?? 0
                                    Text("Rule \(number): \(RulesPresentation.matchLabel(outcome.match)). \(RulesPresentation.reason(outcome.reason))")
                                }
                            } else { Text("Not previewed").foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .textSelection(.enabled)
        }
    }
}
