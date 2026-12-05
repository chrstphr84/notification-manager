import Foundation
import Darwin
import Testing
@testable import NotificationManager

struct ReportExportTests {
    @Test func explicitSchemaExcludesContentAndRawProcessFields() throws {
        var info = proc_bsdinfo()
        info.pbi_pid = 1
        info.pbi_start_tvsec = 100
        let generation = try ProcessGeneration(pid: 1, info: info, byteCount: Int32(MemoryLayout<proc_bsdinfo>.size))
        var report = ProbeReport(visitedCount: 5)
        report.evidence.target = NotificationCenterTarget(pid: 1, bundleIdentifier: "PRIVATE-SENTINEL", bundle: "https://private.invalid/secret", executable: "PRIVATE-SENTINEL", generation: generation)
        let result = ProbeRunResult(report: report, content: [EphemeralContent(element: 1, attribute: .identifier, text: "PRIVATE-CONTENT-SENTINEL", isTruncated: false)])
        let preview = try ReportExport.preview(result.report)
        let json = String(decoding: preview.data, as: UTF8.self)
        #expect(!json.contains("PRIVATE"))
        #expect(!json.contains("private.invalid"))
        let object = try #require(JSONSerialization.jsonObject(with: preview.data) as? [String: Any])
        #expect(Set(object.keys) == ["schemaVersion", "osVersion", "appVersion", "status", "visitedCount", "limitsReached", "failures", "targetVerified", "observations", "identityAssessment"])
        #expect(object["targetVerified"] as? Bool == false)
    }

    @Test func savesExactlyPreviewedBytesAndCancelWritesNothing() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let destination = directory.appendingPathComponent("probe.json")
        let preview = try ReportExport.preview(ProbeReport(visitedCount: 2))
        #expect(try ReportExport.save(preview, to: nil) == false)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
        #expect(try ReportExport.save(preview, to: destination))
        #expect(try Data(contentsOf: destination) == preview.data)
    }

    @Test func refusesNonFileDestinations() throws {
        let preview = try ReportExport.preview(ProbeReport())
        let destination = try #require(URL(string: "https://example.invalid/probe.json"))
        #expect(throws: (any Error).self) { try ReportExport.save(preview, to: destination) }
    }

    @Test func reportsWriteFailure() throws {
        let preview = try ReportExport.preview(ProbeReport())
        let unavailable = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("probe.json")
        #expect(throws: (any Error).self) { try ReportExport.save(preview, to: unavailable) }
    }
}
