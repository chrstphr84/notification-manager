import Foundation
import Testing

@Suite("Application bundle contract")
struct BootstrapTests {
    @Test func launchesAsMenuBarUtility() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
        #expect(Bundle.main.bundleIdentifier == "com.chrstphr84.notification-manager")
    }

    @Test func identifiesDevelopmentBuilds() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "NMBuildLabel") as? String == "development")
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == "0.1.0")
    }
}
