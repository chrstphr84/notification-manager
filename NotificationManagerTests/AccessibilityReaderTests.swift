import ApplicationServices
import Foundation
import Darwin
import Testing
@testable import NotificationManager

struct AccessibilityReaderTests {
    @Test func rejectsUnverifiedTargets() throws {
        var info = proc_bsdinfo()
        info.pbi_pid = 1
        info.pbi_start_tvsec = 100
        let generation = try ProcessGeneration(pid: 1, info: info, byteCount: Int32(MemoryLayout<proc_bsdinfo>.size))
        let target = NotificationCenterTarget(pid: 1, bundleIdentifier: "other", bundle: "/tmp/other", executable: "/tmp/other", generation: generation)
        #expect(throws: ProbeFailure.targetIdentityMismatch) { try NotificationCenterTarget.select([target]) }
        #expect(throws: ProbeFailure.targetUnavailable) { try NotificationCenterTarget.select([]) }
        let valid = NotificationCenterTarget(pid: 1, bundleIdentifier: NotificationCenterTarget.bundleID,
            bundle: NotificationCenterTarget.bundlePath, executable: NotificationCenterTarget.executablePath, generation: generation)
        #expect(try NotificationCenterTarget.select([valid]) == valid)
        #expect(throws: ProbeFailure.ambiguousTarget) { try NotificationCenterTarget.select([valid, valid]) }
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

struct ProcessGenerationTests {
    @Test func validatesKernelResponseBeforeUsingIdentity() throws {
        var info = proc_bsdinfo()
        info.pbi_pid = 123
        info.pbi_start_tvsec = 100
        info.pbi_start_tvusec = 200
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        let identity = try ProcessGeneration(pid: 123, info: info, byteCount: size)
        #expect(identity.seconds == 100)
        #expect(identity.microseconds == 200)
        #expect(throws: ProbeFailure.targetIdentityUnavailable) {
            try ProcessGeneration(pid: 123, info: info, byteCount: 0)
        }
        #expect(throws: ProbeFailure.targetIdentityUnavailable) {
            try ProcessGeneration(pid: 124, info: info, byteCount: size)
        }
        info.pbi_start_tvsec = 0
        #expect(throws: ProbeFailure.targetIdentityUnavailable) {
            try ProcessGeneration(pid: 123, info: info, byteCount: size)
        }
    }
}
