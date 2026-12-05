import Foundation

/// Deliberately not Codable. Exposed strings belong only to the temporary inspection view.
struct EphemeralContent: Sendable {
    enum Attribute: String, CaseIterable, Sendable {
        case title = "AXTitle"
        case description = "AXDescription"
        case value = "AXValue"
        case identifier = "AXIdentifier"
        case url = "AXURL"
    }
    let element: Int
    let attribute: Attribute
    let text: String
    let isTruncated: Bool
}

struct EphemeralContentBuffer {
    let enabled: Bool
    private(set) var entries: [EphemeralContent] = []
    private(set) var wasTruncated = false
    var isFull: Bool { entries.count >= 64 }

    mutating func append(element: Int, attribute: EphemeralContent.Attribute, value: String) {
        guard enabled else { return }
        guard !isFull else { wasTruncated = true; return }
        let summary = ProbeStringSummary(value)
        wasTruncated = wasTruncated || summary.isTruncated
        let bounded = String(String.UnicodeScalarView(value.unicodeScalars.prefix(4_096)))
        entries.append(EphemeralContent(element: element, attribute: attribute, text: bounded, isTruncated: summary.isTruncated))
    }

    mutating func markTruncated() { wasTruncated = true }
}

struct ProbeRunResult: Sendable {
    let report: ProbeReport
    var content: [EphemeralContent] = []
}
