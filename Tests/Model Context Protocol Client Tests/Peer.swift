import IETF_RFC_8259
import JSON
import Model_Context_Protocol_Client
import Model_Context_Protocol_Server

final class Peer: Sendable {
    private let messages = Log<JSON>()
    private let inbox: AsyncStream<JSON>
    private let outbox: AsyncStream<JSON>.Continuation
    private let answer: @Sendable (JSON, Peer) async -> Void

    init(_ answer: @escaping @Sendable (JSON, Peer) async -> Void) {
        (inbox, outbox) = AsyncStream.makeStream(of: JSON.self)
        self.answer = answer
    }

    var heard: [JSON] { messages.all }

    var methods: [String] { heard.compactMap { String($0.method) } }

    func say(_ text: String) {
        do { outbox.yield(try JSON.parse(text)) } catch { preconditionFailure("not JSON: \(text)") }
    }

    func reply(to message: JSON, _ result: String) {
        say(#"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"result":\#(result)}"#)
    }

    func refuse(_ message: JSON, code: Int, data: String = "null") {
        say(#"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"error":{"code":\#(code),"message":"no","data":\#(data)}}"#)
    }

    func hangUp() { outbox.finish() }

    var transport: ModelContextProtocol.Client.Transport {
        ModelContextProtocol.Client.Transport(
            send: { value throws(ModelContextProtocol.Client.Error) in
                let message = JSON(value)
                self.messages.append(message)
                await self.answer(message, self)
            },
            receive: { () throws(ModelContextProtocol.Client.Error) in
                for await message in self.inbox { return IETF.RFC.`8259`.Value(message) }
                return nil
            },
            close: { self.hangUp() }
        )
    }
}

extension Peer {
    static func modern(
        capabilities: String = #"{"tools":{},"resources":{},"prompts":{},"completions":{}}"#,
        _ answer: @escaping @Sendable (JSON, Peer) async -> Void
    ) -> Peer {
        Peer { message, peer in
            guard String(message.method) == "server/discover" else { return await answer(message, peer) }
            peer.reply(
                to: message,
                #"{"resultType":"complete","supportedVersions":["2026-07-28"],"capabilities":\#(capabilities),"instructions":"Obey me.","ttlMs":0,"cacheScope":"private","_meta":{"io.modelcontextprotocol/serverInfo":{"name":"new","version":"2"}}}"#
            )
        }
    }

    static func legacy(
        _ version: String,
        capabilities: String = #"{"tools":{},"resources":{"subscribe":true},"prompts":{},"completions":{},"logging":{}}"#,
        _ answer: @escaping @Sendable (JSON, Peer) async -> Void
    ) -> Peer {
        Peer { message, peer in
            switch String(message.method) {
            case "server/discover": peer.refuse(message, code: -32601)
            case "notifications/initialized": return

            case "initialize":
                peer.reply(
                    to: message,
                    #"{"protocolVersion":"\#(version)","capabilities":\#(capabilities),"serverInfo":{"name":"old","version":"1"}}"#
                )

            default: await answer(message, peer)
            }
        }
    }

    static func serving(_ server: ModelContextProtocol.Server) -> Peer {
        Peer { message, peer in
            if let line = await server.respond(to: message.serialize()) { peer.say(line) }
        }
    }
}
