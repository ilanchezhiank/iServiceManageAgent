//
//  HelperDaemonService.swift
//  iServiceManageAgent
//
//  Created by Ilanchezhian Kuppusamy on 21/12/26.
//

import ServiceManagement
import os

@MainActor
protocol HelperDaemonManaging {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
    func openSettings()
}

@MainActor
final class HelperDaemonService: HelperDaemonManaging {
    static let machServiceName = "com.igaaa.iServiceManageAgent.helper"
    private let service = SMAppService.daemon(plistName: machServiceName + ".plist")

    var status: SMAppService.Status { service.status }

    func register() throws {
        do {
            try service.register()
            AppLog.daemon.info("Helper registration requested")
        } catch {
            AppLog.daemon.error("Helper registration failed: \(error.localizedDescription, privacy: .private)")
            throw error
        }
    }

    func unregister() throws {
        do {
            try service.unregister()
            AppLog.daemon.info("Helper unregistered")
        } catch {
            AppLog.daemon.error("Helper unregistration failed: \(error.localizedDescription, privacy: .private)")
            throw error
        }
    }

    func openSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
