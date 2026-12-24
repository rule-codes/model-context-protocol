import IETF_RFC_8259
import Model_Context_Protocol

extension ModelContextProtocol.Client.Connection {
    enum Event {
        case sent
        case settled(Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error>)
    }
}
