import Foundation
import SwiftUI

enum ChangelogContent: Equatable {
    case available(String)
    case unavailable

    static func load(from url: URL?) -> Self {
        guard let url, url.isFileURL,
              let text = try? String(contentsOf: url, encoding: .utf8) else { return .unavailable }
        return .available(text)
    }

    var text: String {
        switch self {
        case .available(let text): return text
        case .unavailable: return "Release notes are unavailable in this build. You can continue using the app."
        }
    }
}

struct ChangelogView: View {
    // https://developer.apple.com/documentation/foundation/bundle/url(forresource:withextension:)
    private let content = ChangelogContent.load(from: Bundle.main.url(forResource: "CHANGELOG", withExtension: "md"))

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bundled release notes · available offline")
                .foregroundStyle(.secondary)
            // Render literal selectable text, with no web view, remote links or Markdown dependency.
            Text(verbatim: content.text)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
