import ApplicationServices
import Foundation
import Testing
@testable import NotificationManager

struct AccessibilityReaderTests {
    @Test func rejectsUnverifiedTargets() throws {
        let target = NotificationCenterTarget(pid: 1, bundleIdentifier: "other", bundle: "/tmp/other", executable: "/tmp/other", launched: Date())
        #expect(throws: ProbeFailure.unsupported) { try NotificationCenterTarget.select([target]) }
        #expect(throws: ProbeFailure.targetUnavailable) { try NotificationCenterTarget.select([]) }
        let valid = NotificationCenterTarget(pid: 1, bundleIdentifier: NotificationCenterTarget.bundleID,
            bundle: NotificationCenterTarget.bundlePath, executable: NotificationCenterTarget.executablePath, launched: Date())
        #expect(try NotificationCenterTarget.select([valid]) == valid)
        #expect(throws: ProbeFailure.unsupported) { try NotificationCenterTarget.select([valid, valid]) }
    }

    @Test func checksCFTypesBeforeElementBridge() {
        #expect(throws: ProbeFailure.wrongType) { try AccessibilityReader.checkedElement("not an element" as CFString) }
        let element = AXUIElementCreateApplication(1)
        #expect(throws: Never.self) { try AccessibilityReader.checkedElement(element) }
    }

    @Test func mapsErrorsWithoutLeakingStrings() {
        #expect(AccessibilityReader.failure(for: .attributeUnsupported) == .unavailable)
        #expect(AccessibilityReader.failure(for: .cannotComplete) == .timeout)
        #expect(AccessibilityReader.failure(for: .apiDisabled) == .permissionRevoked)
        #expect(AccessibilityReader.failure(for: .invalidUIElement) == .staleElement)
    }
}
