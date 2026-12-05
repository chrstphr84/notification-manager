import Foundation

/// Export only this explicit structural allowlist. Never encode a run result or content buffer.
enum ReportExport {
    struct Preview: Identifiable {
        let id = UUID()
        let data: Data
    }

    private struct Observations: Encodable {
        let identifierAttributes: Int
        let textAttributes: Int
        let recognizedActions: Int
        let possibleDismissActions: Int
        let metadataTruncated: Bool
        let contentTruncated: Bool
    }

    private struct Payload: Encodable {
        let schemaVersion = 1
        let osVersion: String
        let appVersion: String
        let status: String
        let visitedCount: Int
        let limitsReached: [String]
        let failures: [String]
        let targetVerified: Bool
        let observations: Observations
        let identityAssessment = "unverified; exposed attributes/actions do not establish stable identity or safe dismissal"
    }

    static func preview(_ report: ProbeReport) throws -> Preview {
        let verified = report.evidence.target.map { (try? NotificationCenterTarget.select([$0])) != nil } ?? false
        let payload = Payload(osVersion: report.osVersion, appVersion: report.appVersion,
            status: String(describing: report.status), visitedCount: report.visitedCount,
            limitsReached: report.limitsReached.map { String(describing: $0) }.sorted(),
            failures: report.failures.map { String(describing: $0) }.sorted(), targetVerified: verified,
            observations: Observations(identifierAttributes: report.evidence.elementsWithIdentifiers,
                textAttributes: report.evidence.elementsWithTextAttributes,
                recognizedActions: report.evidence.elementsWithActions,
                possibleDismissActions: report.evidence.possibleDismissActions,
                metadataTruncated: report.evidence.metadataTruncated,
                contentTruncated: report.evidence.contentTruncated))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return Preview(data: try encoder.encode(payload))
    }

    @discardableResult
    static func save(_ preview: Preview, to destination: URL?) throws -> Bool {
        guard let destination else { return false }
        guard destination.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        try preview.data.write(to: destination, options: .atomic)
        return true
    }
}
