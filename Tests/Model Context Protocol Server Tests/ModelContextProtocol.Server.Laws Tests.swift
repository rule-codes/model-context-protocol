import JSON
import Model_Context_Protocol_Server
import Model_Context_Protocol_Server_Test_Support
import Testing

@Suite
struct `ModelContextProtocol.Server.Laws Tests` {

    @Test
    func `the parameters of a tool input have distinct names`() {
        #expect(ModelContextProtocol.Server.Laws.names(of: `ModelContextProtocol.Server.Input Tests`.Echo.Input.self))
    }
}
