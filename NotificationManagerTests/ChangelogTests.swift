import Foundation
import Testing
@testable import NotificationManager

struct ChangelogTests {
    @Test func bundledChangelogMatchesCanonicalFile() throws {
        let resource = try #require(Bundle.main.url(forResource: "CHANGELOG", withExtension: "md"))
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("CHANGELOG.md")
        #expect(try Data(contentsOf: resource) == Data(contentsOf: source))
        #expect(ChangelogContent.load(from: resource) == .available(try String(contentsOf: resource, encoding: .utf8)))
    }

    @Test func missingResourceHasClearFallback() {
        #expect(ChangelogContent.load(from: nil) == .unavailable)
        #expect(ChangelogContent.unavailable.text.contains("unavailable"))
    }

    @Test func invalidUTF8AndNonFileURLsAreNotLoaded() throws {
        let destination = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: destination) }
        try Data([0xff, 0xfe, 0xff]).write(to: destination)
        #expect(ChangelogContent.load(from: destination) == .unavailable)
        #expect(ChangelogContent.load(from: URL(string: "https://example.invalid/changelog")) == .unavailable)
    }
}
