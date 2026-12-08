import Foundation
import Testing
@testable import NotificationManager

@Suite("Sample rule presentation")
struct RulesPresentationTests {
    @Test func fixtureIsRepeatableAndKeepsSourcesDistinct() {
        let first = SampleItems.items
        let second = SampleItems.items
        #expect(first.map(\.identity) == second.map(\.identity))
        #expect(first.map(\.timestamp) == second.map(\.timestamp))
        #expect(Set(first.map(\.source)).count == 2)
        #expect(Set(first.map(\.identity)).count == first.count)
    }

    @Test func displayOrderIsNewestFirstWithUnusableTimesLast() {
        let now = Date(timeIntervalSince1970: 1000)
        let items = [RuleItem(source: "a", id: "old", timestamp: now.addingTimeInterval(-100)),
                     RuleItem(source: "a", id: "new", timestamp: now),
                     RuleItem(source: "a", id: "unknown", timestamp: nil),
                     RuleItem(source: "a", id: "future", timestamp: now.addingTimeInterval(100)),
                     RuleItem(source: "b", id: "other", timestamp: now)]
        #expect(RulesPresentation.ordered(items, reference: now).map(\.id) == ["new", "old", "future", "unknown", "other"])
    }

    @Test func labelsDistinguishCleanupFromKeepingAndExplainRuleReasons() {
        #expect(RulesPresentation.label(.cleanupCandidate) == "Cleanup candidate")
        #expect(RulesPresentation.label(.kept) == "Kept")
        #expect(RulesPresentation.label(.ineligible) == "Insufficient metadata")
        let text = RulesPresentation.reason(.rank(position: 3, retainedCount: 2))
        #expect(text.contains("newest 2") && text.contains("3"))
        #expect(RulesPresentation.reason(.insufficientMetadata([.timestamp])).contains("timestamp"))
    }
}
