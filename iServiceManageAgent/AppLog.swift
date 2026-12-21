//
//  AppLog.swift
//  iServiceManageAgent
//
//  Created by Ilanchezhian Kuppusamy on 21/12/26.
//

import os

nonisolated enum AppLog {
    private static let subsystem = "com.igaaa.iServiceManageAgent"
    static let daemon = Logger(subsystem: subsystem, category: "Daemon")
    static let xpc = Logger(subsystem: subsystem, category: "XPC")
}
