import Foundation

/// Opaque tokens compare UTF-8 bytes, without Swift String's canonical equivalence.
struct RuleToken: Sendable, Hashable, Comparable, ExpressibleByStringLiteral {
    let value: String
    init(_ value: String) { self.value = value }
    init(stringLiteral value: String) { self.init(value) }
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.value.utf8.elementsEqual(rhs.value.utf8) }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.value.utf8.lexicographicallyPrecedes(rhs.value.utf8) }
    func hash(into hasher: inout Hasher) {
        hasher.combine(value.utf8.count)
        for byte in value.utf8 { hasher.combine(byte) }
    }
    var isValid: Bool { !value.isEmpty && value.utf8.prefix(129).count <= 128 }
}

struct RuleIdentity: Sendable, Hashable, Comparable {
    let source: RuleToken
    let id: RuleToken
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.source == rhs.source ? lhs.id < rhs.id : lhs.source < rhs.source
    }
}

struct RuleItem: Sendable {
    let source: RuleToken
    let id: RuleToken
    let timestamp: Date?
    var kind: RuleToken? = nil
    var correlationKey: RuleToken? = nil
    var identity: RuleIdentity { RuleIdentity(source: source, id: id) }
}

enum RetentionKind: Sendable {
    case keepNewest(Int)
    case ageLimit(TimeInterval)
    case supersession(older: RuleToken, newer: RuleToken)
}

struct RetentionRule: Sendable {
    let id: RuleToken
    let source: RuleToken
    let kind: RetentionKind
    var enabled = false
}

struct RuleRequest: Sendable {
    let items: [RuleItem]
    let rules: [RetentionRule]
    let reference: Date
    let generation: UInt64
}

enum RuleValidationError: Error, Equatable {
    case tooManyItems, tooManyRules, invalidReference, invalidToken
    case duplicateItem(RuleIdentity), duplicateRule(RuleToken)
    case invalidKeepCount(RuleToken), invalidDuration(RuleToken)
}

enum RuleVerdict: Sendable { case kept, cleanupCandidate, ineligible }
enum RuleMissingField: Sendable, Equatable { case timestamp, kind, correlationKey }

enum RuleReason: Sendable, Equatable {
    case rank(position: Int, retainedCount: Int)
    case age(cutoff: Date)
    case supersededBy(RuleIdentity)
    case noSuccessor
    case insufficientMetadata([RuleMissingField])
    case differentSource, differentKind
}

enum RuleMatch: Sendable { case matching, notMatching, notApplicable, insufficientMetadata }
struct RuleOutcome: Sendable, Equatable {
    let ruleID: RuleToken
    let match: RuleMatch
    let reason: RuleReason
}
struct RuleItemPreview: Sendable, Equatable {
    let identity: RuleIdentity
    let verdict: RuleVerdict
    /// Empty means no enabled rules; all not-applicable outcomes mean no applicable rule.
    let outcomes: [RuleOutcome]
}
struct RulePreview: Sendable, Equatable {
    let generation: UInt64
    let items: [RuleItemPreview]
}
