import IETF_RFC_3986
import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server.Connection {
    static func named(
        _ parameters: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let text = parameters["uri"]?.string else { return }
        do throws(IETF.RFC.`3986`.Error) {
            _ = try IETF.RFC.`3986`.URI(text)
        } catch {
            throw .missing(resource: text, in: version)
        }
    }
}
