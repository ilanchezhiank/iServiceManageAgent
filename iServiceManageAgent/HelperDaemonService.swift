//
//  HelperDaemonService.swift
//  iServiceManageAgent
//
//  Created by Ilanchezhian Kuppusamy on 21/12/26.
//

import ServiceManagement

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
        try service.register()
    }

    func unregister() throws {
        try service.unregister()
    }

    func openSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
