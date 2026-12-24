import IETF_RFC_8259
import JSON
import Model_Context_Protocol_Server

final class Client: Sendable {
    let connection: ModelContextProtocol.Server.Connection
    let version: ModelContextProtocol.Version
    let capabilities: String
    let level: String?
    private let lines: AsyncStream<String>

    init(
        _ shared: ModelContextProtocol.Server.Instance,
        _ version: ModelContextProtocol.Version,
        capabilities: String = "{}",
        level: String? = nil
    ) async throws {
        let (lines, feed) = AsyncStream<String>.makeStream()
        self.lines = lines
        self.version = version
        self.capabilities = capabilities
        self.level = level
        connection = ModelContextProtocol.Server.Connection(to: shared) { feed.yield($0) }
        guard version.initializes else { return }
        connection.receive(
            #"{"jsonrpc":"2.0","id":"hello","method":"initialize","params":{"protocolVersion":"\#(version)","capabilities":\#(capabilities),"clientInfo":{"name":"values","version":"1"}}}"#
        )
        _ = try await next()
        connection.receive(#"{"jsonrpc":"2.0","method":"notifications/initialized"}"#)
    }

    convenience init(
        _ server: ModelContextProtocol.Server,
        _ version: ModelContextProtocol.Version,
        capabilities: String = "{}",
        level: String? = nil
    ) async throws {
        try await self.init(ModelContextProtocol.Server.Instance(server), version, capabilities: capabilities, level: level)
    }

    func ask(_ id: Int, _ method: String, _ members: String = "", meta: String = "") {
        var marks = meta.isEmpty ? [] : [meta]
        if !version.initializes {
            marks.append(#""io.modelcontextprotocol/protocolVersion":"\#(version)""#)
            marks.append(#""io.modelcontextprotocol/clientCapabilities":\#(capabilities)"#)
            if let level { marks.append(#""io.modelcontextprotocol/logLevel":"\#(level)""#) }
        }
        var parts = members.isEmpty ? [] : [members]
        if !marks.isEmpty { parts.append(#""_meta":{\#(marks.joined(separator: ","))}"#) }
        connection.receive(#"{"jsonrpc":"2.0","id":\#(id),"method":"\#(method)","params":{\#(parts.joined(separator: ","))}}"#)
    }

    func call(_ id: Int, _ method: String, _ members: String = "", meta: String = "") async throws -> JSON {
        ask(id, method, members, meta: meta)
        return try await next()
    }

    func next() async throws -> JSON {
        var iterator = lines.makeAsyncIterator()
        guard let line = await iterator.next() else { throw CancellationError() }
        return try JSON.parse(line)
    }

    func answer(_ question: JSON, _ result: String) {
        connection.receive(#"{"jsonrpc":"2.0","id":\#(question.id.serialize()),"result":\#(result)}"#)
    }
}

extension ModelContextProtocol.Version {
    static let handshakes = all.filter(\.initializes)
}
