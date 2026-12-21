//
//  HelperProtocol.swift
//  iHelper
//
//  Created by Ilanchezhian Kuppusamy on 20/12/26.
//

import Foundation

/// A snapshot of the startup volume and the busiest application reported by the daemon.
@objc(ISMSystemDetails)
nonisolated final class SystemDetails: NSObject, NSSecureCoding, @unchecked Sendable {
    static var supportsSecureCoding: Bool { true }

    let totalBytes: UInt64
    let usedBytes: UInt64
    let availableBytes: UInt64
    let hardwareUUID: String?
    let topCPUApplication: CPUApplication?

    init(totalBytes: UInt64, usedBytes: UInt64, availableBytes: UInt64,
         hardwareUUID: String?, topCPUApplication: CPUApplication?) {
        self.totalBytes = totalBytes
        self.usedBytes = usedBytes
        self.availableBytes = availableBytes
        self.hardwareUUID = hardwareUUID
        self.topCPUApplication = topCPUApplication
    }

    required init?(coder: NSCoder) {
        guard coder.containsValue(forKey: "totalBytes"),
              coder.containsValue(forKey: "usedBytes"),
              coder.containsValue(forKey: "availableBytes") else { return nil }
        totalBytes = UInt64(bitPattern: coder.decodeInt64(forKey: "totalBytes"))
        usedBytes = UInt64(bitPattern: coder.decodeInt64(forKey: "usedBytes"))
        availableBytes = UInt64(bitPattern: coder.decodeInt64(forKey: "availableBytes"))
        hardwareUUID = coder.decodeObject(of: NSString.self, forKey: "hardwareUUID") as String?
        topCPUApplication = coder.decodeObject(of: CPUApplication.self, forKey: "topCPUApplication")
    }

    func encode(with coder: NSCoder) {
        coder.encode(Int64(bitPattern: totalBytes), forKey: "totalBytes")
        coder.encode(Int64(bitPattern: usedBytes), forKey: "usedBytes")
        coder.encode(Int64(bitPattern: availableBytes), forKey: "availableBytes")
        coder.encode(hardwareUUID as NSString?, forKey: "hardwareUUID")
        coder.encode(topCPUApplication, forKey: "topCPUApplication")
    }
}

@objc(ISMCPUApplication)
nonisolated final class CPUApplication: NSObject, NSSecureCoding, @unchecked Sendable {
    static var supportsSecureCoding: Bool { true }

    let name: String
    let cpuPercent: Double

    init(name: String, cpuPercent: Double) {
        self.name = name
        self.cpuPercent = cpuPercent
    }

    required init?(coder: NSCoder) {
        guard let name = coder.decodeObject(of: NSString.self, forKey: "name") as String?,
              coder.containsValue(forKey: "cpuPercent") else { return nil }
        self.name = name
        cpuPercent = coder.decodeDouble(forKey: "cpuPercent")
    }

    func encode(with coder: NSCoder) {
        coder.encode(name as NSString, forKey: "name")
        coder.encode(cpuPercent, forKey: "cpuPercent")
    }
}

@objc nonisolated protocol HelperProtocol {
    /// The second value describes a failure if the snapshot is unavailable.
    func requestSystemDetails(with reply: @escaping (SystemDetails?, String?) -> Void)
}
