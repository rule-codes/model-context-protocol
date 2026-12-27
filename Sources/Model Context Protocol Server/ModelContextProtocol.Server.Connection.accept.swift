import Async_Promise
import IETF_RFC_8259
import JSON
import JSON_RPC
package import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server.Connection {
    package func accept(
        _ line: String,
        in revision: ModelContextProtocol.Version? = nil,
        to related: @escaping @Sendable (String) -> Void
    ) -> ModelContextProtocol.Server.Arrival {
        let message: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) {
            message = try JSON.Decode.parse(line)
        } catch {
            return Self.refused(JSON_RPC::JSONRPC.Error(code: .parseError, message: "Parse error"))
        }
        guard message.array != nil else { return accept(message, in: revision, to: related) }

        let batch: ModelContextProtocol.Batch
        do throws(JSON_RPC::JSONRPC.Error) {
            batch = try ModelContextProtocol.Batch(message, in: agreed(revision))
        } catch {
            return Self.refused(error)
        }
        var calls: [ModelContextProtocol.Server.Call] = []
        var refused: [JSON_RPC::JSONRPC.Response] = []
        calls.reserveCapacity(batch.messages.count)
        refused.reserveCapacity(batch.messages.count)
        for message in batch.messages {
            if message["method"]?.string == ModelContextProtocol.Method.initialize.rawValue {
                refused.append(
                    JSON_RPC::JSONRPC.Response(
                        id: message["id"].flatMap(JSON_RPC::JSONRPC.ID.init) ?? .null,
                        result: .failure(JSON_RPC::JSONRPC.Error(code: .invalidRequest, message: "Invalid Request"))
                    )
                )
                continue
            }
            switch accept(message, in: revision, to: related) {
            case .nothing, .batch: break
            case .refused(let response), .answered(let response): refused.append(response)
            case .called(let call): calls.append(call)
            }
        }
        return calls.isEmpty && refused.isEmpty ? .nothing : .batch(calls, refused: refused)
    }

    private func accept(
        _ message: IETF.RFC.`8259`.Value,
        in revision: ModelContextProtocol.Version?,
        to related: @escaping @Sendable (String) -> Void
    ) -> ModelContextProtocol.Server.Arrival {
        if message.object != nil, message["method"] == nil {
            settle(message)
            return .nothing
        }
        let request: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            request = try JSON_RPC::JSONRPC.Request(message)
        } catch {
            return Self.refused(error)
        }
        guard let id = request.id else {
            hear(request)
            return .nothing
        }
        do throws(JSON_RPC::JSONRPC.Error) {
            let isSelfContained = Self.version(named: request) != nil
            if ModelContextProtocol.Method(rawValue: request.method) == .initialize, !isSelfContained {
                return .answered(JSON_RPC::JSONRPC.Response(id: id, result: .success(try initialize(request))))
            }
            return .called(try call(request, id, in: revision, to: related))
        } catch {
            return .refused(JSON_RPC::JSONRPC.Response(id: id, result: .failure(error)))
        }
    }

    private static func refused(_ error: JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Server.Arrival {
        .refused(JSON_RPC::JSONRPC.Response(id: .null, result: .failure(error)))
    }
}

extension ModelContextProtocol.Server.Connection {
    private func settle(_ message: IETF.RFC.`8259`.Value) {
        do throws(JSON_RPC::JSONRPC.Error) {
            let response = try JSON_RPC::JSONRPC.Response(message)
            state.withLock { $0.asked[response.id] }?.fulfill(response.result)
        } catch {}
    }

    private func hear(_ request: JSON_RPC::JSONRPC.Request) {
        guard ModelContextProtocol.Method(rawValue: request.method) == .cancelled,
            let id = request.params?.value["requestId"].flatMap(JSON_RPC::JSONRPC.ID.init)
        else { return }
        state.withLock { $0.running[id] }?.cancel()
    }

    private func agreed(_ revision: ModelContextProtocol.Version?) -> ModelContextProtocol.Version {
        state.withLock { $0.version } ?? revision ?? .`2025-11-25`
    }

    private static func version(named request: JSON_RPC::JSONRPC.Request) -> ModelContextProtocol.Version? {
        request.params?.value["_meta"]?[ModelContextProtocol.Meta.Key.protocolVersion]?.string
            .map(ModelContextProtocol.Version.init(rawValue:))
    }

    private func initialize(
        _ request: JSON_RPC::JSONRPC.Request
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let parameters = request.params?.value ?? .object(IETF.RFC.`8259`.Object())
        let asked = try ModelContextProtocol.Initialize(parameters, in: .`2025-11-25`)
        let server = instance.server
        guard !server.versions.isEmpty else {
            throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "Server supports no protocol version")
        }
        let offered = server.versions.filter(\.initializes)
        guard let newest = offered.max() else {
            throw try .unsupported(asked.protocolVersion, by: server.versions)
        }
        let version = offered.contains(asked.protocolVersion) ? asked.protocolVersion : newest
        let offer = instance.offer
        state.withLock { state in
            state.version = version
            state.client = asked.clientInfo
            state.capabilities = asked.capabilities
            state.declared = isLive ? offer : nil
        }
        return try ModelContextProtocol.Initialize.Result(
            protocolVersion: version,
            capabilities: offer.capabilities(isLive: isLive, in: version),
            serverInfo: server.info,
            instructions: server.instructions
        ).value(in: version)
    }

    private func call(
        _ request: JSON_RPC::JSONRPC.Request,
        _ id: JSON_RPC::JSONRPC.ID,
        in revision: ModelContextProtocol.Version?,
        to related: @escaping @Sendable (String) -> Void
    ) throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Server.Call {
        let server = instance.server
        let versions = server.versions
        let given = request.params?.value["_meta"]
        let named = Self.version(named: request)
        if let named, named.initializes || !versions.contains(named) { throw try .unsupported(named, by: versions) }
        let version = named ?? agreed(revision)
        guard named != nil || (version.initializes && versions.contains(where: \.initializes)) else {
            throw .invalid("missing \(ModelContextProtocol.Meta.Key.protocolVersion)")
        }
        let meta = try given.map { value throws(JSON_RPC::JSONRPC.Error) in
            try ModelContextProtocol.Meta(value, in: version)
        }
        guard version.initializes || meta?.clientCapabilities != nil else {
            throw .invalid("missing \(ModelContextProtocol.Meta.Key.clientCapabilities)")
        }
        let exchange = ModelContextProtocol.Server.Exchange(
            version: version,
            memory: try ModelContextProtocol.Server.Memory(request, in: version, sealed: server.seal),
            level: meta?.logLevel,
            connection: self,
            send: related
        )
        let refusal = state.withLock { state -> JSON_RPC::JSONRPC.Error? in
            guard !state.isClosed else { return .cancelled }
            guard state.running[id] == nil else {
                return JSON_RPC::JSONRPC.Error(code: .invalidRequest, message: "A request with this id is still running")
            }
            state.running[id] = exchange
            return nil
        }
        if let refusal { throw refusal }
        return ModelContextProtocol.Server.Call(id: id, request: request, meta: meta, exchange: exchange)
    }
}
