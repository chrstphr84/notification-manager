import ApplicationServices

struct AccessibilityTrust {
    static func isGranted() -> Bool { AXIsProcessTrusted() }

    /// Call only from the user's permission button; prompting is asynchronous.
    @MainActor
    static func request() {
        // Literal matches the SDK constant, verified locally; avoids importing its mutable
        // C global into Swift concurrency. This is only the system prompt option key.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }
}
