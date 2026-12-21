import ServiceManagement
import Foundation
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

private nonisolated final class TestHelper: NSObject, HelperProtocol {
    func requestSystemDetails(with reply: @escaping (SystemDetails?, String?) -> Void) {
        reply(SystemDetails(
            totalBytes: 100, usedBytes: 60, availableBytes: 40,
            hardwareUUID: "test-uuid",
            topCPUApplication: CPUApplication(name: "Test App", cpuPercent: 12.5)
        ), nil)
    }
}

private nonisolated final class TestListenerDelegate: NSObject, NSXPCListenerDelegate {
    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.exportedInterface = NSXPCInterface(with: HelperProtocol.self)
        connection.exportedObject = TestHelper()
        connection.resume()
        return true
    }
}

@MainActor
struct SystemMonitorViewModelTests {
    @Test func secureCodingPreservesDetails() throws {
        let original = SystemDetails(
            totalBytes: .max, usedBytes: 60, availableBytes: 40,
            hardwareUUID: nil,
            topCPUApplication: CPUApplication(name: "Test App", cpuPercent: 12.5)
        )
        let data = try NSKeyedArchiver.archivedData(withRootObject: original, requiringSecureCoding: true)
        let unarchived = try NSKeyedUnarchiver.unarchivedObject(ofClass: SystemDetails.self, from: data)
        let decoded = try #require(unarchived)
        #expect(decoded.totalBytes == original.totalBytes)
        #expect(decoded.usedBytes == original.usedBytes)
        #expect(decoded.availableBytes == original.availableBytes)
        #expect(decoded.hardwareUUID == nil)
        #expect(decoded.topCPUApplication?.name == "Test App")
        #expect(decoded.topCPUApplication?.cpuPercent == 12.5)
    }

    @Test func typedXPCReply() async throws {
        let delegate = TestListenerDelegate()
        let listener = NSXPCListener.anonymous()
        listener.delegate = delegate
        listener.resume()
        defer { listener.invalidate() }

        let connection = NSXPCConnection(listenerEndpoint: listener.endpoint)
        connection.remoteObjectInterface = NSXPCInterface(with: HelperProtocol.self)
        connection.resume()
        defer { connection.invalidate() }

        let details: SystemDetails = try await withCheckedThrowingContinuation { continuation in
            let proxy = connection.remoteObjectProxyWithErrorHandler { error in
                continuation.resume(throwing: error)
            }
            guard let helper = proxy as? HelperProtocol else {
                continuation.resume(throwing: HelperXPCError.invalidProxy)
                return
            }
            helper.requestSystemDetails { details, error in
                if let details {
                    continuation.resume(returning: details)
                } else {
                    continuation.resume(throwing: error.map(HelperXPCError.helper) ?? .emptyReply)
                }
            }
        }
        #expect(details.totalBytes == 100)
        #expect(details.hardwareUUID == "test-uuid")
        #expect(details.topCPUApplication?.name == "Test App")
        #expect(details.topCPUApplication?.cpuPercent == 12.5)
        withExtendedLifetime(delegate) {}
    }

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
