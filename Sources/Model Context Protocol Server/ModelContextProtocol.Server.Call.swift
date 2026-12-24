import IETF_RFC_8259
package import JSON_RPC
package import Model_Context_Protocol

extension ModelContextProtocol.Server {
    package struct Call: Sendable {
        let id: JSON_RPC::JSONRPC.ID
        let request: JSON_RPC::JSONRPC.Request
        let meta: ModelContextProtocol.Meta?
        package let exchange: ModelContextProtocol.Server.Exchange
    }
}

extension ModelContextProtocol.Server.Call {
    package var version: ModelContextProtocol.Version { exchange.version }

    package var mayTalk: Bool {
        switch ModelContextProtocol.Method(rawValue: request.method) {
        case .toolsCall, .resourcesRead, .promptsGet, .tasksResult: true
        default: false
        }
    }

    package func answer() async -> JSON_RPC::JSONRPC.Response? {
        defer { exchange.connection.forget(id) }
        return await outcome()
    }

    private func outcome() async -> JSON_RPC::JSONRPC.Response? {
        let result: Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>
        do throws(JSON_RPC::JSONRPC.Error) {
            result = .success(try await exchange.connection.result(of: self))
        } catch {
            result = .failure(error)
        }
        guard exchange.finish() else { return nil }
        return JSON_RPC::JSONRPC.Response(id: id, result: result)
    }

    package func start(_ done: @escaping @Sendable (JSON_RPC::JSONRPC.Response?) -> Void) {
        exchange.hold(
            _Concurrency::Task {
                done(await outcome())
                exchange.connection.forget(id)
            }
        )
    }
}
