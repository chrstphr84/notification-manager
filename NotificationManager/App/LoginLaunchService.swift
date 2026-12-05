import Observation
import ServiceManagement

enum LoginLaunchStatus: Sendable { case disabled, enabled, requiresApproval, notFound, unknown }
enum LoginChangeFailure: Error { case registrationFailed, unregistrationFailed, unavailable }

@MainActor
protocol LoginLaunchService {
    var status: LoginLaunchStatus { get }
    func setEnabled(_ enabled: Bool) async throws
}

@MainActor
struct SystemLoginLaunchService: LoginLaunchService {
    var status: LoginLaunchStatus { Self.map(SMAppService.mainApp.status) }

    static func map(_ status: SMAppService.Status) -> LoginLaunchStatus {
        switch status {
        case .notRegistered: return .disabled
        case .enabled: return .enabled
        case .requiresApproval: return .requiresApproval
        case .notFound: return .notFound
        @unknown default: return .unknown
        }
    }

    func setEnabled(_ enabled: Bool) async throws {
        // No helper/launch agent: this registers only the signed main application.
        // https://developer.apple.com/documentation/servicemanagement/smappservice
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                SMAppService.mainApp.unregister { error in
                    if let error { continuation.resume(throwing: error) }
                    else { continuation.resume() }
                }
            }
        }
    }
}

@MainActor
@Observable
final class LoginLaunchController {
    private(set) var status: LoginLaunchStatus
    private(set) var isUpdating = false
    private(set) var lastChangeFailure: LoginChangeFailure?
    @ObservationIgnored private let service: any LoginLaunchService

    init(service: any LoginLaunchService = SystemLoginLaunchService()) {
        self.service = service
        status = service.status
    }

    var isRegistered: Bool { status == .enabled || status == .requiresApproval }
    var canChangeRegistration: Bool { status != .unknown }

    var statusText: String {
        switch status {
        case .disabled: return "Open at Login is off."
        case .enabled: return "Open at Login is enabled by macOS."
        case .requiresApproval: return "Registered, but needs your approval in Login Items before it can launch."
        case .notFound: return "macOS has not resolved this login service. Turn on Open at Login to try registering the app; the system result will be shown here."
        case .unknown: return "macOS reported an unrecognized login status. No automatic change was attempted."
        }
    }

    var failureText: String? {
        switch lastChangeFailure {
        case .registrationFailed: return "The last attempt to enable Open at Login failed. Current macOS status is shown above. Check Login Items and try again."
        case .unregistrationFailed: return "The last attempt to disable Open at Login failed. Current macOS status is shown above. Check Login Items and try again."
        case .unavailable: return "macOS reported an unsupported login state, so no change was attempted."
        case nil: return nil
        }
    }

    func refresh() { status = service.status }

    func setEnabled(_ enabled: Bool) async {
        guard !isUpdating else { return }
        refresh()
        lastChangeFailure = nil
        guard canChangeRegistration else { lastChangeFailure = .unavailable; return }
        guard enabled != isRegistered else { return }
        isUpdating = true
        defer { refresh(); isUpdating = false }
        do { try await service.setEnabled(enabled) }
        catch { lastChangeFailure = enabled ? .registrationFailed : .unregistrationFailed }
    }

    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}
