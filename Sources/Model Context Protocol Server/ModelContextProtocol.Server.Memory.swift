import IETF_RFC_8259
import JSON
import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server {
    struct Memory: Sendable {
        let request: String
        private(set) var answers: [String: ModelContextProtocol.Input.Response] = [:]
    }
}

extension ModelContextProtocol.Server.Memory {
    init(
        _ request: JSON_RPC::JSONRPC.Request,
        in version: ModelContextProtocol.Version,
        sealed seal: ModelContextProtocol.Server.Seal?
    ) throws(JSON_RPC::JSONRPC.Error) {
        let parameters = request.params?.value
        let target = parameters?["name"]?.string ?? parameters?["uri"]?.string ?? ""
        self.request = "\(request.method) \(target)"
        guard !version.initializes else { return }
        if let state = parameters?["requestState"] {
            let text = state.string.flatMap { seal == nil ? $0 : seal?.open($0) }
            guard let earlier = Self.read(text), earlier["request"]?.string == self.request else {
                throw .invalid("invalid requestState")
            }
            try add(earlier["answers"], in: version)
        }
        if let responses = parameters?["inputResponses"] { try add(responses, in: version) }
    }

    func state(
        in version: ModelContextProtocol.Version,
        sealed seal: ModelContextProtocol.Server.Seal?
    ) throws(JSON_RPC::JSONRPC.Error) -> String {
        var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        members.reserveCapacity(answers.count)
        for (key, answer) in answers.sorted(by: { $0.key < $1.key }) {
            members.append((key, try answer.value(in: version)))
        }
        let text = JSON(
            .object(["request": .string(request), "answers": .object(IETF.RFC.`8259`.Object(members))])
        ).serialize()
        return seal?.close(text) ?? text
    }
}

extension ModelContextProtocol.Server.Memory {
    private static func read(_ text: String?) -> IETF.RFC.`8259`.Value? {
        guard let text else { return nil }
        do throws(IETF.RFC.`8259`.Error) { return try JSON.Decode.parse(text) } catch { return nil }
    }

    private mutating func add(
        _ responses: IETF.RFC.`8259`.Value?,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let members = responses?.object else { throw .invalid("invalid inputResponses") }
        for member in members {
            answers[member.key] = try ModelContextProtocol.Input.Response(member.value, in: version)
        }
    }
}
