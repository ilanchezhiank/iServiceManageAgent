import ServiceManagement
import Testing
@testable import iServiceManageAgent

@MainActor
private final class FakeDaemon: HelperDaemonManaging {
    var status: SMAppService.Status = .notRegistered

    func register() throws { status = .enabled }
    func unregister() throws { status = .notRegistered }
    func openSettings() {}
}

@MainActor
private struct FakeDetailsService: SystemDetailsProviding {
    var result: Result<SystemDetails, Error>

    func requestSystemDetails() async throws -> SystemDetails {
        try result.get()
    }
}

@MainActor
struct SystemMonitorViewModelTests {
    @Test func registrationAndDetails() async {
        let daemon = FakeDaemon()
        let snapshot = SystemDetails(
            totalBytes: 100, usedBytes: 60, availableBytes: 40,
            hardwareUUID: nil, topCPUApplication: nil
        )
        let model = SystemMonitorViewModel(
            daemon: daemon, detailsService: FakeDetailsService(result: .success(snapshot))
        )
        model.checkHelperStatus()
        #expect(!model.helperApproved)
        await model.requestDetails()
        #expect(model.details == nil)

        model.updateRegistration(register: true)
        #expect(model.helperRegistered && model.helperApproved)
        await model.requestDetails()
        #expect(model.details?.totalBytes == 100)
        #expect(!model.requesting)

        model.updateRegistration(register: false)
        #expect(!model.helperRegistered)
        #expect(model.details == nil)
    }

    @Test func requestFailureIsDisplayed() async {
        let daemon = FakeDaemon()
        daemon.status = .enabled
        let model = SystemMonitorViewModel(
            daemon: daemon,
            detailsService: FakeDetailsService(result: .failure(HelperXPCError.emptyReply))
        )
        model.checkHelperStatus()
        await model.requestDetails()
        #expect(model.errorMessage == HelperXPCError.emptyReply.localizedDescription)
        #expect(!model.requesting)
    }
}
