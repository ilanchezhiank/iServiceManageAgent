//
//  SystemMonitorViewModel.swift
//  iServiceManageAgent
//
//  Created by Ilanchezhian Kuppusamy on 21/12/26.
//

import Combine
import ServiceManagement

@MainActor
final class SystemMonitorViewModel: ObservableObject {
    @Published private(set) var helperRegistered = false
    @Published private(set) var helperApproved = false
    @Published private(set) var details: SystemDetails?
    @Published private(set) var errorMessage: String?
    @Published private(set) var requesting = false

    private let daemon: HelperDaemonManaging
    private let detailsService: SystemDetailsProviding

    init(daemon: HelperDaemonManaging, detailsService: SystemDetailsProviding) {
        self.daemon = daemon
        self.detailsService = detailsService
    }

    convenience init() {
        self.init(
            daemon: HelperDaemonService(),
            detailsService: HelperXPCService(machServiceName: HelperDaemonService.machServiceName)
        )
    }

    func checkHelperStatus() {
        let status = daemon.status
        helperRegistered = status == .enabled || status == .requiresApproval
        helperApproved = status == .enabled
    }

    func updateRegistration(register: Bool) {
        guard !requesting else { return }
        do {
            if register {
                try daemon.register()
            } else {
                try daemon.unregister()
                details = nil
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        checkHelperStatus()
    }

    func openSettings() {
        daemon.openSettings()
    }

    func requestDetails() async {
        guard helperApproved, !requesting else { return }
        requesting = true
        errorMessage = nil
        defer { requesting = false }
        do {
            details = try await detailsService.requestSystemDetails()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
