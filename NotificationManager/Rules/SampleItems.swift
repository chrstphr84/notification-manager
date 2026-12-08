import Foundation

/// Original synthetic metadata; never populated from the probe or real notifications.
enum SampleItems {
    static let reference = Date(timeIntervalSince1970: 1_796_731_200)
    static let kinds: [RuleToken] = ["started", "completed", "status"]
    static var items: [RuleItem] {
        [item("sample.build", "build-start", age: 7_200, kind: "started", key: "build-42"),
         item("sample.build", "build-finish", age: 3_600, kind: "completed", key: "build-42"),
         item("sample.build", "build-latest", age: 0, kind: "started", key: "build-43"),
         item("sample.build", "build-old", age: 172_800, kind: "completed", key: "build-41"),
         item("sample.download", "download-status", age: 1_800, kind: "status", key: "file-1"),
         item("sample.download", "download-new", age: 300, kind: "status", key: "file-1"),
         item("sample.download", "unknown-time", age: nil, kind: "status", key: "file-2")]
    }

    private static func item(_ source: RuleToken, _ id: RuleToken, age: TimeInterval?,
                             kind: RuleToken, key: RuleToken) -> RuleItem {
        RuleItem(source: source, id: id, timestamp: age.map { reference.addingTimeInterval(-$0) },
                 kind: kind, correlationKey: key)
    }
}
