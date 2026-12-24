import IETF_RFC_8259
import Model_Context_Protocol

extension ModelContextProtocol.Client.Connection {
    struct Waiting {
        let answer: AsyncStream<Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error>>.Continuation
        let progress: (@Sendable (ModelContextProtocol.Progress) -> Void)?
    }
}
