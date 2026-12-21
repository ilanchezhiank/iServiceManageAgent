//
//  HelperProtocol.swift
//  iHelper
//
//  Created by Ilanchezhian Kuppusamy on 20/12/26.
//

import Foundation

/// A snapshot of the startup volume and the busiest application reported by the daemon.
struct SystemDetails: Codable {
    let totalBytes: UInt64
    let usedBytes: UInt64
    let availableBytes: UInt64
    let hardwareUUID: String?
    let topCPUApplication: CPUApplication?
}

struct CPUApplication: Codable {
    let name: String
    let cpuPercent: Double
}

@objc nonisolated protocol HelperProtocol {
    /// XPC carries the Codable snapshot as JSON data. The second value describes a failure.
    func requestSystemDetails(with reply: @escaping (Data?, String?) -> Void)
}
