//
//  HelperXPCService.swift
//  iServiceManageAgent
//
//  Created by Ilanchezhian Kuppusamy on 21/12/26.
//

import Foundation

protocol SystemDetailsProviding {
    func requestSystemDetails() async throws -> SystemDetails
}

enum HelperXPCError: LocalizedError {
    case invalidProxy
    case emptyReply
    case helper(String)

    var errorDescription: String? {
        switch self {
        case .invalidProxy: return "Unable to create a helper connection."
        case .emptyReply: return "The helper returned no details."
        case .helper(let message): return message
        }
    }
}

final class HelperXPCService: SystemDetailsProviding {
    private let machServiceName: String

    init(machServiceName: String) {
        self.machServiceName = machServiceName
    }

    func requestSystemDetails() async throws -> SystemDetails {
        let data = try await Self.requestData(machServiceName: machServiceName)
        return try JSONDecoder().decode(SystemDetails.self, from: data)
    }

    private nonisolated static func requestData(machServiceName: String) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            let connection = NSXPCConnection(machServiceName: machServiceName, options: .privileged)
            connection.remoteObjectInterface = NSXPCInterface(with: HelperProtocol.self)
            let completion = XPCCompletion(connection: connection, continuation: continuation)

            let proxy = connection.remoteObjectProxyWithErrorHandler { error in
                completion.finish(.failure(error))
            }
            guard let helper = proxy as? HelperProtocol else {
                completion.finish(.failure(HelperXPCError.invalidProxy))
                return
            }

            connection.resume()
            helper.requestSystemDetails { data, error in
                if let data {
                    completion.finish(.success(data))
                } else {
                    completion.finish(.failure(error.map(HelperXPCError.helper) ?? .emptyReply))
                }
            }
        }
    }
}

/// XPC errors and replies can arrive on different queues. Resume the continuation once.
private nonisolated final class XPCCompletion: @unchecked Sendable {
    private let lock = NSLock()
    private let connection: NSXPCConnection
    private var continuation: CheckedContinuation<Data, Error>?

    init(connection: NSXPCConnection, continuation: CheckedContinuation<Data, Error>) {
        self.connection = connection
        self.continuation = continuation
    }

    func finish(_ result: Result<Data, Error>) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        guard let pending else { return }
        connection.invalidate()
        pending.resume(with: result)
    }
}
