import AppKit
import ApplicationServices

/// Public AX reads only. All CF objects are confined to the worker that creates this reader.
/// API contracts: ApplicationServices AXUIElement.h in the selected macOS SDK.
final class AccessibilityReader: ProbeReader {
    typealias Element = AXUIElement
    private let target: NotificationCenterTarget
    private let cancellation: ProbeCancellation
    private let deadline = ProcessInfo.processInfo.systemUptime + 10
    private var summary = ProbeEvidence()
    private var content: EphemeralContentBuffer
    private var elementNumber = 0

    init(cancellation: ProbeCancellation, inspectContent: Bool = false) throws {
        guard AccessibilityTrust.isGranted() else { throw ProbeFailure.permissionRequired }
        target = try NotificationCenterTarget.discover()
        self.cancellation = cancellation
        content = EphemeralContentBuffer(enabled: inspectContent)
        summary.target = target
    }

    func contentSnapshot() -> [EphemeralContent] { content.entries }
    func evidence() -> ProbeEvidence {
        var evidence = summary
        evidence.contentTruncated = content.wasTruncated
        return evidence
    }

    private func beforeRead(_ element: AXUIElement? = nil) throws {
        guard !cancellation.isCancelled else { throw CancellationError() }
        guard ProcessInfo.processInfo.systemUptime < deadline else { throw ProbeFailure.timeout }
        guard AccessibilityTrust.isGranted() else { throw ProbeFailure.permissionRevoked }
        try target.validate()
        if let element {
            var pid: pid_t = 0
            try check(AXUIElementGetPid(element, &pid))
            guard pid == target.pid else { throw ProbeFailure.unsupported }
        }
    }

    func root() throws -> AXUIElement {
        try beforeRead()
        let root = AXUIElementCreateApplication(target.pid)
        try check(AXUIElementSetMessagingTimeout(root, 1))
        return root
    }

    func role(of element: AXUIElement) throws -> ProbeRole {
        try beforeRead(element)
        try check(AXUIElementSetMessagingTimeout(element, 1))
        let names = try inspectNames(element)
        try beforeRead(element)
        var value: CFTypeRef?
        try check(AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &value))
        guard let value, CFGetTypeID(value) == CFStringGetTypeID(), let role = value as? String else {
            throw ProbeFailure.wrongType
        }
        elementNumber += 1
        if content.enabled { try inspectContent(element, names: names) }
        switch role {
        case "AXApplication": return .application
        case "AXGroup": return .group
        case "AXButton", "AXStaticText", "AXRow": return .item
        default: return .other
        }
    }

    func childCount(of element: AXUIElement) throws -> Int {
        try beforeRead(element)
        var count = 0
        try check(AXUIElementGetAttributeValueCount(element, kAXChildrenAttribute as CFString, &count))
        return count
    }

    func children(of element: AXUIElement, range: Range<Int>) throws -> [AXUIElement] {
        guard range.lowerBound >= 0, range.count <= 100 else { throw ProbeFailure.invalidResponse }
        try beforeRead(element)
        var values: CFArray?
        try check(AXUIElementCopyAttributeValues(element, kAXChildrenAttribute as CFString,
                                               range.lowerBound, range.count, &values))
        guard let values, CFArrayGetCount(values) <= range.count else { throw ProbeFailure.wrongType }
        return try (values as [AnyObject]).map { try Self.checkedElement($0) }
    }

    static func checkedElement(_ value: CFTypeRef) throws -> AXUIElement {
        guard CFGetTypeID(value) == AXUIElementGetTypeID() else { throw ProbeFailure.wrongType }
        // CF's opaque reference bridge requires a cast. Exact CF type is verified first;
        // ARC retains the returned reference and no borrowed pointers leave this function.
        return unsafeDowncast(value, to: AXUIElement.self)
    }

    private func inspectNames(_ element: AXUIElement) throws -> Set<String> {
        var exposed: Set<String> = []
        try beforeRead(element)
        var attributes: CFArray?
        let attributeError = AXUIElementCopyAttributeNames(element, &attributes)
        if attributeError == .success, let attributes {
            let names = boundedNames(attributes)
            exposed = names
            if names.contains("AXIdentifier") { summary.elementsWithIdentifiers += 1 }
            if !names.isDisjoint(with: ["AXTitle", "AXDescription", "AXValue"]) {
                summary.elementsWithTextAttributes += 1
            }
        } else { try recordMetadataFailure(attributeError) }
        try beforeRead(element)
        var actions: CFArray?
        let actionError = AXUIElementCopyActionNames(element, &actions)
        if actionError == .success, let actions {
            let names = boundedNames(actions)
            if !names.isEmpty { summary.elementsWithActions += 1 }
            summary.possibleDismissActions += names.intersection(["AXClose", "AXDismiss", "AXCancel"]).count
        } else { try recordMetadataFailure(actionError) }
        return exposed
    }

    private func inspectContent(_ element: AXUIElement, names: Set<String>) throws {
        for attribute in EphemeralContent.Attribute.allCases where names.contains(attribute.rawValue) {
            guard !content.isFull else { content.markTruncated(); return }
            try beforeRead(element)
            var value: CFTypeRef?
            let error = AXUIElementCopyAttributeValue(element, attribute.rawValue as CFString, &value)
            guard error == .success, let value else {
                try recordMetadataFailure(error)
                continue
            }
            let text: String?
            if CFGetTypeID(value) == CFStringGetTypeID() { text = value as? String }
            else if CFGetTypeID(value) == CFURLGetTypeID(), let url = value as? URL { text = url.absoluteString }
            else { text = nil }
            if let text { content.append(element: elementNumber, attribute: attribute, value: text) }
            // Other legitimate AXValue types are not converted or retained.
        }
    }

    private func boundedNames(_ values: CFArray) -> Set<String> {
        let count = CFArrayGetCount(values)
        if count > 100 { summary.metadataTruncated = true }
        // These APIs expose whole name arrays, with no ranged variant. Inspect at most 100.
        // Preserve only known constants, never free-form names or descriptions.
        let known: Set<String> = ["AXIdentifier", "AXTitle", "AXDescription", "AXValue", "AXURL", "AXClose", "AXDismiss", "AXCancel", "AXPress"]
        var names: Set<String> = []
        for index in 0..<min(count, 100) {
            let value = CFArrayGetValueAtIndex(values, index)
            guard let value else { continue }
            let object = Unmanaged<AnyObject>.fromOpaque(value).takeUnretainedValue()
            guard CFGetTypeID(object) == CFStringGetTypeID(), let name = object as? String else {
                summary.metadataFailures.insert(.wrongType)
                continue
            }
            guard name.utf8.prefix(4_097).count <= 4_096 else {
                summary.metadataTruncated = true
                continue
            }
            if known.contains(name) { names.insert(name) }
        }
        return names
    }

    private func recordMetadataFailure(_ error: AXError) throws {
        let failure = Self.failure(for: error)
        summary.metadataFailures.insert(failure)
        if failure.stopsTraversal { throw failure }
    }

    private func check(_ error: AXError) throws {
        guard error == .success else { throw Self.failure(for: error) }
    }

    static func failure(for error: AXError) -> ProbeFailure {
        switch error {
        case .attributeUnsupported, .noValue, .notImplemented: return .unavailable
        case .invalidUIElement: return .staleElement
        case .cannotComplete: return .timeout
        case .apiDisabled: return .permissionRevoked
        default: return .unknown
        }
    }
}
