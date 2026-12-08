import Foundation

enum RuleEditorKind: String, CaseIterable, Identifiable {
    case keepNewest = "Keep newest N"
    case ageLimit = "Age limit"
    case supersession = "Supersession"
    var id: Self { self }
}

struct RuleDraft: Identifiable {
    let id = UUID()
    var source: RuleToken
    var enabled = false
    var kind: RuleEditorKind = .keepNewest
    var keepCount = "10"
    var ageHours = "24"
    var olderKind: RuleToken = "started"
    var newerKind: RuleToken = "completed"

    func compiled() throws -> RetentionRule {
        let token = RuleToken(id.uuidString)
        let value: RetentionKind
        switch kind {
        case .keepNewest:
            guard keepCount.utf8.prefix(33).count <= 32, let count = Int(keepCount) else { throw RuleValidationError.invalidKeepCount(token) }
            value = .keepNewest(count)
        case .ageLimit:
            guard ageHours.utf8.prefix(33).count <= 32, let hours = Double(ageHours), hours.isFinite else {
                throw RuleValidationError.invalidDuration(token)
            }
            value = .ageLimit(hours * 3_600)
        case .supersession:
            value = .supersession(older: olderKind, newer: newerKind)
        }
        return RetentionRule(id: token, source: source, kind: value, enabled: enabled)
    }
}
