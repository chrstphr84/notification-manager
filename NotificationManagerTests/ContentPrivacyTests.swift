import Foundation
import Testing
@testable import NotificationManager

struct ContentPrivacyTests {
    @Test func structuralModeRetainsNothing() {
        var buffer = EphemeralContentBuffer(enabled: false)
        buffer.append(element: 1, attribute: .title, value: "PRIVATE-SENTINEL")
        #expect(buffer.entries.isEmpty)
        #expect(!buffer.wasTruncated)
    }

    @Test func optInContentHasHardBounds() {
        var buffer = EphemeralContentBuffer(enabled: true)
        for index in 0..<70 {
            buffer.append(element: index, attribute: .description, value: String(repeating: "x", count: 5_000))
        }
        #expect(buffer.entries.count == 64)
        #expect(buffer.entries.allSatisfy { $0.text.unicodeScalars.count == 4_096 && $0.isTruncated })
        #expect(buffer.wasTruncated)
    }
    @Test @MainActor func consentIsPerRunAndStructuralRunsRejectContent() async {
        let controller = ProbeController(isGranted: { true }, request: {}, run: { _, _ in
            ProbeRunResult(report: ProbeReport(), content: [EphemeralContent(element: 1, attribute: .title, text: "PRIVATE-SENTINEL", isTruncated: false)])
        })
        controller.inspectContent = true
        controller.start()
        #expect(!controller.inspectContent)
        await controller.waitForCompletion()
        #expect(controller.content.count == 1)
        controller.start()
        await controller.waitForCompletion()
        #expect(controller.content.isEmpty)
        controller.inspectContent = true
        controller.clearAndCancel()
        #expect(!controller.inspectContent)
        #expect(controller.content.isEmpty)
    }

}
