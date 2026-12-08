import Foundation

enum RuleEngine {
    private struct DatedItem {
        let item: RuleItem
        let timestamp: Date
    }
    // No clock, actors, AX references or side effects: the caller supplies one immutable snapshot.
    static func evaluate(_ request: RuleRequest) throws -> RulePreview {
        try Task.checkCancellation()
        try validate(request)
        let items = request.items.sorted { $0.identity < $1.identity }
        let rules = request.rules.filter(\.enabled).sorted { $0.id < $1.id }
        var outcomes: [RuleIdentity: [RuleOutcome]] = [:]
        for rule in rules {
            try Task.checkCancellation()
            let eligible = items.compactMap { item -> DatedItem? in
                guard item.source == rule.source, usableTime(item, at: request.reference),
                      let timestamp = item.timestamp else { return nil }
                return DatedItem(item: item, timestamp: timestamp)
            }.sorted {
                $0.timestamp == $1.timestamp ? $0.item.id < $1.item.id : $0.timestamp > $1.timestamp
            }
            let ranks = Dictionary(uniqueKeysWithValues: eligible.enumerated().map {
                ($0.element.item.identity, $0.offset + 1)
            })
            var successors: [RuleToken: RuleItem] = [:]
            if case .supersession(_, let newer) = rule.kind {
                // Eligible items are newest-first: keep only the newest successor per key.
                for dated in eligible {
                    try Task.checkCancellation()
                    let item = dated.item
                    if item.kind == newer, let key = item.correlationKey, successors[key] == nil {
                        successors[key] = item
                    }
                }
            }
            for item in items {
                try Task.checkCancellation()
                let outcome: RuleOutcome
                if item.source != rule.source {
                    outcome = RuleOutcome(ruleID: rule.id, match: .notApplicable, reason: .differentSource)
                } else {
                    outcome = evaluate(item, rule: rule, reference: request.reference, ranks: ranks, successors: successors)
                }
                outcomes[item.identity, default: []].append(outcome)
            }
        }
        try Task.checkCancellation()
        let previews = items.map { item in
            let matches = outcomes[item.identity, default: []]
            let verdict: RuleVerdict = matches.contains { $0.match == .matching } ? .cleanupCandidate
                : matches.contains { $0.match == .insufficientMetadata } ? .ineligible : .kept
            return RuleItemPreview(identity: item.identity, verdict: verdict, outcomes: matches)
        }
        return RulePreview(generation: request.generation, items: previews)
    }

    private static func validate(_ request: RuleRequest) throws {
        guard request.items.count <= 1_000 else { throw RuleValidationError.tooManyItems }
        guard request.rules.count <= 20 else { throw RuleValidationError.tooManyRules }
        guard request.reference.timeIntervalSince1970.isFinite else { throw RuleValidationError.invalidReference }
        var identities: Set<RuleIdentity> = []
        for item in request.items {
            try Task.checkCancellation()
            guard item.source.isValid, item.id.isValid,
                  item.kind?.isValid != false, item.correlationKey?.isValid != false else {
                throw RuleValidationError.invalidToken
            }
            guard identities.insert(item.identity).inserted else { throw RuleValidationError.duplicateItem(item.identity) }
        }
        var ruleIDs: Set<RuleToken> = []
        for rule in request.rules {
            try Task.checkCancellation()
            guard rule.id.isValid, rule.source.isValid else { throw RuleValidationError.invalidToken }
            guard ruleIDs.insert(rule.id).inserted else { throw RuleValidationError.duplicateRule(rule.id) }
            switch rule.kind {
            case .keepNewest(let count):
                guard (1...1_000).contains(count) else { throw RuleValidationError.invalidKeepCount(rule.id) }
            case .ageLimit(let seconds):
                guard seconds.isFinite, (60...31_536_000).contains(seconds),
                      request.reference.addingTimeInterval(-seconds).timeIntervalSince1970.isFinite else {
                    throw RuleValidationError.invalidDuration(rule.id)
                }
            case .supersession(let older, let newer):
                guard older.isValid, newer.isValid else { throw RuleValidationError.invalidToken }
            }
        }
    }

    private static func usableTime(_ item: RuleItem, at reference: Date) -> Bool {
        guard let date = item.timestamp else { return false }
        return date.timeIntervalSince1970.isFinite && date <= reference
    }

    private static func evaluate(_ item: RuleItem, rule: RetentionRule, reference: Date,
                                 ranks: [RuleIdentity: Int], successors: [RuleToken: RuleItem]) -> RuleOutcome {
        if case .supersession(let older, _) = rule.kind {
            if let kind = item.kind, kind != older {
                return RuleOutcome(ruleID: rule.id, match: .notApplicable, reason: .differentKind)
            }
            var missing: [RuleMissingField] = []
            if item.kind == nil { missing.append(.kind) }
            if item.correlationKey == nil { missing.append(.correlationKey) }
            if !usableTime(item, at: reference) { missing.append(.timestamp) }
            if !missing.isEmpty {
                return RuleOutcome(ruleID: rule.id, match: .insufficientMetadata,
                                   reason: .insufficientMetadata(missing))
            }
        }
        guard usableTime(item, at: reference), let timestamp = item.timestamp else {
            return RuleOutcome(ruleID: rule.id, match: .insufficientMetadata,
                               reason: .insufficientMetadata([.timestamp]))
        }
        switch rule.kind {
        case .keepNewest(let count):
            guard let rank = ranks[item.identity] else {
                return RuleOutcome(ruleID: rule.id, match: .insufficientMetadata,
                                   reason: .insufficientMetadata([.timestamp]))
            }
            return RuleOutcome(ruleID: rule.id, match: rank > count ? .matching : .notMatching,
                               reason: .rank(position: rank, retainedCount: count))
        case .ageLimit(let seconds):
            let cutoff = reference.addingTimeInterval(-seconds)
            return RuleOutcome(ruleID: rule.id, match: timestamp < cutoff ? .matching : .notMatching,
                               reason: .age(cutoff: cutoff))
        case .supersession:
            if let key = item.correlationKey, let successor = successors[key],
               let successorTime = successor.timestamp, successor.identity != item.identity,
               successorTime > timestamp {
                return RuleOutcome(ruleID: rule.id, match: .matching, reason: .supersededBy(successor.identity))
            }
            return RuleOutcome(ruleID: rule.id, match: .notMatching, reason: .noSuccessor)
        }
    }
}
