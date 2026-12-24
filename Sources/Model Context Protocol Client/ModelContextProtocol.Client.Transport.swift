public import IETF_RFC_8259
public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a transport is a set of capabilities, and more will be added.
    public struct Transport: Sendable {
        let send: @Sendable (IETF.RFC.`8259`.Value) async throws(ModelContextProtocol.Client.Error) -> Void
        let receive: @Sendable () async throws(ModelContextProtocol.Client.Error) -> IETF.RFC.`8259`.Value?
        let close: @Sendable () async -> Void

        public init(
            send: @escaping @Sendable (IETF.RFC.`8259`.Value) async throws(ModelContextProtocol.Client.Error) -> Void,
            receive: @escaping @Sendable () async throws(ModelContextProtocol.Client.Error) -> IETF.RFC.`8259`.Value?,
            close: @escaping @Sendable () async -> Void
        ) {
            self.send = send
            self.receive = receive
            self.close = close
        }
    }
}
