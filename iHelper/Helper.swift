//
//  Helper.swift
//  iHelper
//
//  Created by Ilanchezhian Kuppusamy on 20/12/26.
//

import Foundation
import IOKit
import os

private let detailsLogger = Logger(
    subsystem: "com.igaaa.iServiceManageAgent.helper",
    category: "SystemDetails"
)

final class Helper: NSObject, HelperProtocol {
    @objc func requestSystemDetails(with reply: @escaping (Data?, String?) -> Void) {
        detailsLogger.debug("Received system details request")
        do {
            let attributes = try FileManager.default.attributesOfFileSystem(forPath: "/")
            guard let total = attributes[.systemSize] as? NSNumber,
                  let free = attributes[.systemFreeSize] as? NSNumber else {
                detailsLogger.error("Startup volume capacity is unavailable")
                reply(nil, "Unable to read startup volume capacity.")
                return
            }

            let totalBytes = total.uint64Value
            let availableBytes = min(free.uint64Value, totalBytes)
            let details = SystemDetails(
                totalBytes: totalBytes,
                usedBytes: totalBytes - availableBytes,
                availableBytes: availableBytes,
                hardwareUUID: hardwareUUID(),
                topCPUApplication: topCPUApplication()
            )
            reply(try JSONEncoder().encode(details), nil)
        } catch {
            detailsLogger.error("System details request failed: \(error.localizedDescription, privacy: .private)")
            reply(nil, error.localizedDescription)
        }
    }

    private func hardwareUUID() -> String? {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice")
        )
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        return IORegistryEntryCreateCFProperty(
            service, "IOPlatformUUID" as CFString, kCFAllocatorDefault, 0
        )?.takeRetainedValue() as? String
    }

    private func topCPUApplication() -> CPUApplication? {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-A", "-o", "%cpu=,comm="]
        process.environment = ["LC_ALL": "C"]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            detailsLogger.error("Unable to launch ps: \(error.localizedDescription, privacy: .private)")
            return nil
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0,
              let listing = String(data: data, encoding: .utf8) else { return nil }

        // Group executable paths under the outermost app bundle, including its helpers.
        var usage: [String: Double] = [:]
        for line in listing.split(separator: "\n") {
            let fields = line.split(maxSplits: 1, whereSeparator: { $0.isWhitespace })
            guard fields.count == 2, let percent = Double(fields[0]) else { continue }
            let path = String(fields[1])
            guard let bundleEnd = path.range(of: ".app/")?.upperBound else { continue }
            let bundlePath = String(path[..<bundleEnd].dropLast())
            usage[bundlePath, default: 0] += percent
        }
        guard let busiest = usage.max(by: { $0.value < $1.value }) else { return nil }
        let name = URL(fileURLWithPath: busiest.key).deletingPathExtension().lastPathComponent
        return CPUApplication(name: name, cpuPercent: busiest.value)
    }
}
