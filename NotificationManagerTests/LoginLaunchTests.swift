import ServiceManagement
import Testing
@testable import NotificationManager

@MainActor
private final class FakeLoginService: LoginLaunchService {
    var status: LoginLaunchStatus = .disabled
    var requests: [Bool] = []
    var shouldFail = false
    var block = false
    private var started: CheckedContinuation<Void, Never>?
    private var completion: CheckedContinuation<Void, Never>?

    func setEnabled(_ enabled: Bool) async throws {
        requests.append(enabled)
        started?.resume()
        started = nil
        if block { await withCheckedContinuation { completion = $0 } }
        if shouldFail { throw LoginChangeFailure.registrationFailed }
        status = enabled ? .requiresApproval : .disabled
    }
    func waitForRequest() async {
        if !requests.isEmpty { return }
        await withCheckedContinuation { started = $0 }
    }
    func finish() { completion?.resume(); completion = nil }
}

@MainActor
struct LoginLaunchTests {
    @Test(arguments: [LoginLaunchStatus.disabled, .enabled, .requiresApproval, .notFound, .unknown])
    func refreshesActualStateWithoutRegistering(status: LoginLaunchStatus) {
        let service = FakeLoginService()
        let controller = LoginLaunchController(service: service)
        service.status = status
        controller.refresh()
        #expect(controller.status == status)
        #expect(service.requests.isEmpty)
        #expect(controller.isRegistered == (status == .enabled || status == .requiresApproval))
    }

    @Test func successReflectsPendingApprovalInsteadOfAssumingEnabled() async {
        let service = FakeLoginService()
        let controller = LoginLaunchController(service: service)
        await controller.setEnabled(true)
        #expect(controller.status == .requiresApproval)
        #expect(!controller.isUpdating)
        #expect(controller.lastChangeFailure == nil)
        await controller.setEnabled(false)
        #expect(controller.status == .disabled)
        #expect(service.requests == [true, false])
    }

    @Test(arguments: [true, false])
    func failedChangesRefreshActualState(enabled: Bool) async {
        let service = FakeLoginService()
        service.status = enabled ? .disabled : .enabled
        service.shouldFail = true
        let controller = LoginLaunchController(service: service)
        await controller.setEnabled(enabled)
        #expect(controller.status == (enabled ? .disabled : .enabled))
        #expect(controller.lastChangeFailure == (enabled ? .registrationFailed : .unregistrationFailed))
        #expect(!controller.isUpdating)
    }

    @Test func notFoundServiceAllowsExplicitRegistrationAttempt() async {
        let service = FakeLoginService()
        service.status = .notFound
        let controller = LoginLaunchController(service: service)
        await controller.setEnabled(true)
        #expect(service.requests == [true])
        #expect(controller.status == .requiresApproval)
        #expect(controller.lastChangeFailure == nil)
    }

    @Test func unknownStatusStillFailsClosed() async {
        let service = FakeLoginService()
        service.status = .unknown
        let controller = LoginLaunchController(service: service)
        await controller.setEnabled(true)
        #expect(service.requests.isEmpty)
        #expect(controller.lastChangeFailure == .unavailable)
    }

    @Test func rejectsConcurrentChanges() async {
        let service = FakeLoginService()
        service.block = true
        let controller = LoginLaunchController(service: service)
        let first = Task { await controller.setEnabled(true) }
        await service.waitForRequest()
        #expect(controller.isUpdating)
        await controller.setEnabled(false)
        #expect(service.requests == [true])
        service.finish()
        await first.value
        #expect(!controller.isUpdating)
    }

    @Test func mapsSystemStatusWithoutGuessing() {
        #expect(SystemLoginLaunchService.map(.notRegistered) == .disabled)
        #expect(SystemLoginLaunchService.map(.enabled) == .enabled)
        #expect(SystemLoginLaunchService.map(.requiresApproval) == .requiresApproval)
        #expect(SystemLoginLaunchService.map(.notFound) == .notFound)
    }
}
