import Foundation
import Testing
@testable import NotificationManager

@Suite("Rule preview semantics")
struct RuleEngineTests {
    let now = Date(timeIntervalSince1970: 10_000)

    func enabledRule(id: RuleToken, source: RuleToken, kind: RetentionKind,
                     enabled: Bool = true) -> RetentionRule {
        RetentionRule(id: id, source: source, kind: kind, enabled: enabled)
    }

    func item(_ id: RuleToken, age: Double?, source: RuleToken = "sample") -> RuleItem {
        RuleItem(source: source, id: id, timestamp: age.map { now.addingTimeInterval(-$0) })
    }

    func preview(_ items: [RuleItem], _ rules: [RetentionRule]) throws -> RulePreview {
        try RuleEngine.evaluate(RuleRequest(items: items, rules: rules, reference: now, generation: 7))
    }

    @Test func retainsNewestTwoRatherThanNominatingThemForCleanup() throws {
        let items = [item("oldest", age: 400), item("old", age: 300),
                     item("recent", age: 100), item("newest", age: 0)]
        let result = try preview(items, [enabledRule(id: "keep", source: "sample", kind: .keepNewest(2))])
        #expect(result.items.filter { $0.verdict == .cleanupCandidate }.map(\.identity.id) == ["old", "oldest"])
        #expect(result.items.filter { $0.verdict == .kept }.map(\.identity.id) == ["newest", "recent"])
        #expect(result.generation == 7)
    }

    @Test func ageBoundaryIsStrictAndUnknownAndFutureAreNotOld() throws {
        let result = try preview([item("before", age: 61), item("boundary", age: 60),
                                  item("unknown", age: nil), item("future", age: -1)],
                                 [enabledRule(id: "age", source: "sample", kind: .ageLimit(60))])
        #expect(result.items.map(\.verdict) == [.cleanupCandidate, .kept, .ineligible, .ineligible])
    }
    @Test func rejectsInvalidRequestsIncludingDisabledRules() throws {
        let valid = enabledRule(id: "keep", source: "sample", kind: .keepNewest(2))
        #expect(throws: RuleValidationError.duplicateItem(item("a", age: 0).identity)) {
            try preview([item("a", age: 0), item("a", age: 1)], [valid])
        }
        #expect(throws: RuleValidationError.invalidKeepCount("bad")) {
            try preview([], [enabledRule(id: "bad", source: "sample", kind: .keepNewest(0), enabled: false)])
        }
        #expect(throws: RuleValidationError.invalidDuration("age")) {
            try preview([], [enabledRule(id: "age", source: "sample", kind: .ageLimit(.nan))])
        }
        #expect(throws: RuleValidationError.invalidToken) { try preview([item("", age: 0)], []) }
        #expect(throws: RuleValidationError.tooManyItems) {
            try preview((0...1000).map { item(RuleToken(String($0)), age: 0) }, [])
        }
        #expect(throws: RuleValidationError.tooManyRules) { try preview([], Array(repeating: valid, count: 21)) }
    }

    @Test func sourceIsolationTiesAndInputOrderAreDeterministic() throws {
        let items = [item("b", age: 0), item("a", age: 0), item("x", age: 999, source: "other")]
        let rule = enabledRule(id: "keep", source: "sample", kind: .keepNewest(1))
        let a = try preview(items, [rule])
        #expect(a == (try preview(Array(items.reversed()), [rule])))
        #expect(a.items.map(\.verdict) == [.kept, .kept, .cleanupCandidate])
        #expect(try preview(items, []).items.allSatisfy { $0.verdict == .kept && $0.outcomes.isEmpty })
    }

    @Test func unicodeIdentifiersRemainByteExact() throws {
        let composed = RuleToken("é")
        let decomposed = RuleToken("e\u{301}")
        #expect(composed != decomposed)
        #expect(Set([composed, decomposed]).count == 2)
        #expect(try preview([item(composed, age: 0), item(decomposed, age: 0)], []).items.count == 2)
    }

    func status(_ id: RuleToken, age: Double?, kind: RuleToken?, key: RuleToken? = "job",
                source: RuleToken = "sample") -> RuleItem {
        var value = item(id, age: age, source: source)
        value.kind = kind
        value.correlationKey = key
        return value
    }

    @Test func supersessionUsesNewestSuccessorFromOriginalSnapshot() throws {
        let items = [status("start", age: 300, kind: "started"),
                     status("done-old", age: 200, kind: "done"), status("done", age: 100, kind: "done")]
        let rules = [enabledRule(id: "sup", source: "sample", kind: .supersession(older: "started", newer: "done")),
                     enabledRule(id: "age", source: "sample", kind: .ageLimit(60))]
        let result = try preview(items, rules)
        let start = try #require(result.items.first { $0.identity.id == "start" })
        #expect(start.verdict == .cleanupCandidate)
        #expect(start.outcomes.map(\.ruleID) == ["age", "sup"])
        #expect(start.outcomes.last?.reason == .supersededBy(RuleIdentity(source: "sample", id: "done")))
        #expect(result == (try preview(Array(items.reversed()), Array(rules.reversed()))))
    }

    @Test func supersessionDoesNotGuessSourceKeyOrTime() throws {
        let rule = enabledRule(id: "sup", source: "sample", kind: .supersession(older: "started", newer: "done"))
        let start = status("start", age: 100, kind: "started")
        let invalidSuccessors = [status("equal", age: 100, kind: "done"),
                                 status("wrong-key", age: 0, kind: "done", key: "elsewhere"),
                                 status("wrong-source", age: 0, kind: "done", source: "other"),
                                 status("future", age: -1, kind: "done"),
                                 status("unknown", age: nil, kind: "done")]
        let result = try preview([start] + invalidSuccessors, [rule])
        #expect(result.items.first { $0.identity.id == "start" }?.verdict == .kept)
        // A known unrelated kind is not applicable even if its timestamp is absent.
        let unrelated = try preview([status("x", age: nil, kind: "unrelated")], [rule])
        #expect(unrelated.items.first?.outcomes.first?.match == .notApplicable)
    }

    @Test func supersessionExplainsMissingFieldsAndSupportsEqualConfiguredKinds() throws {
        let rule = enabledRule(id: "sup", source: "sample", kind: .supersession(older: "status", newer: "status"))
        let result = try preview([status("old", age: 100, kind: "status"),
                                  status("new", age: 0, kind: "status"),
                                  status("missing", age: nil, kind: nil, key: nil)], [rule])
        #expect(result.items.first { $0.identity.id == "old" }?.verdict == .cleanupCandidate)
        #expect(result.items.first { $0.identity.id == "new" }?.verdict == .kept)
        #expect(result.items.first { $0.identity.id == "missing" }?.outcomes.first?.reason ==
                .insufficientMetadata([.kind, .correlationKey, .timestamp]))
    }

    @Test func maximumSnapshotRemainsBoundedAndComplete() throws {
        let items = (0..<1000).map { item(RuleToken(String($0)), age: Double($0)) }
        let rules = (0..<20).map { enabledRule(id: RuleToken(String($0)), source: "sample", kind: .keepNewest(10)) }
        let result = try preview(items, rules)
        #expect(result.items.count == 1000)
        #expect(result.items.allSatisfy { $0.outcomes.count == 20 })
        #expect(result.items.filter { $0.verdict == .kept }.count == 10)
    }

    @Test func cancellationNeverReturnsACompletedPreview() async {
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try RuleEngine.evaluate(RuleRequest(items: [], rules: [], reference: now, generation: 0))
        }
        do {
            _ = try await task.value
            Issue.record("Cancelled evaluation returned a preview")
        } catch is CancellationError {
            // Expected: no timing-based coordination is needed.
        } catch {
            Issue.record("Unexpected cancellation error: \(error)")
        }
    }

    @Test func newRulesAreDisabledAndNeverRunImplicitly() throws {
        let rule = RetentionRule(id: "keep", source: "sample", kind: .keepNewest(1))
        #expect(!rule.enabled)
        #expect(try preview([item("a", age: 100), item("b", age: 0)], [rule]).items.allSatisfy {
            $0.verdict == .kept && $0.outcomes.isEmpty
        })
    }

    @Test func validatesTokenBytesRuleIDsAndReferenceInstant() throws {
        let longID = RuleToken(String(repeating: "é", count: 65))
        #expect(throws: RuleValidationError.invalidToken) { try preview([item(longID, age: 0)], []) }
        let rule = enabledRule(id: "same", source: "sample", kind: .keepNewest(1))
        #expect(throws: RuleValidationError.duplicateRule("same")) { try preview([], [rule, rule]) }
        #expect(throws: RuleValidationError.invalidReference) {
            try RuleEngine.evaluate(RuleRequest(items: [], rules: [], reference: Date(timeIntervalSince1970: .infinity), generation: 0))
        }
        let validID = RuleToken(String(repeating: "é", count: 64))
        #expect(try preview([item(validID, age: 0)], []).items.count == 1)
    }

    @Test func nonfiniteItemTimeCannotBecomeCleanupCandidate() throws {
        let items = [item("nan", age: .nan), item("infinite", age: .infinity)]
        let rules = [enabledRule(id: "age", source: "sample", kind: .ageLimit(60))]
        #expect(try preview(items, rules).items.allSatisfy { $0.verdict == .ineligible })
    }

    @Test func retainedByOneRuleCanStillMatchAnotherWithoutLosingReasons() throws {
        let rules = [enabledRule(id: "keep", source: "sample", kind: .keepNewest(10)),
                     enabledRule(id: "age", source: "sample", kind: .ageLimit(60)),
                     enabledRule(id: "sup", source: "sample", kind: .supersession(older: "start", newer: "done"))]
        let result = try preview([item("old", age: 100), item("young", age: 30)], rules)
        let old = try #require(result.items.first { $0.identity.id == "old" })
        #expect(old.verdict == .cleanupCandidate)
        #expect(old.outcomes.map(\.match) == [.matching, .notMatching, .insufficientMetadata])
        #expect(result.items.first { $0.identity.id == "young" }?.verdict == .ineligible)
    }

    @Test func successorTiesUseExactItemIDAndInvalidOptionalTokensRejectRequest() throws {
        let rule = enabledRule(id: "sup", source: "sample", kind: .supersession(older: "start", newer: "done"))
        let result = try preview([status("old", age: 100, kind: "start"),
                                  status("b", age: 0, kind: "done"), status("a", age: 0, kind: "done")], [rule])
        #expect(result.items.first { $0.identity.id == "old" }?.outcomes.first?.reason ==
                .supersededBy(RuleIdentity(source: "sample", id: "a")))
        #expect(throws: RuleValidationError.invalidToken) {
            try preview([status("x", age: 0, kind: "done", key: "")], [rule])
        }
    }

    @Test func numericParameterBoundsAreInclusiveAndRejectOutOfRange() throws {
        for count in [-1, 0, 1001] {
            #expect(throws: RuleValidationError.invalidKeepCount("keep")) {
                try preview([], [enabledRule(id: "keep", source: "sample", kind: .keepNewest(count))])
            }
        }
        for duration in [59.0, 31_536_001, .infinity] {
            #expect(throws: RuleValidationError.invalidDuration("age")) {
                try preview([], [enabledRule(id: "age", source: "sample", kind: .ageLimit(duration))])
            }
        }
        #expect(try preview([], [enabledRule(id: "age", source: "sample", kind: .ageLimit(31_536_000)),
                                enabledRule(id: "keep", source: "sample", kind: .keepNewest(1000))]).items.isEmpty)
    }

}
