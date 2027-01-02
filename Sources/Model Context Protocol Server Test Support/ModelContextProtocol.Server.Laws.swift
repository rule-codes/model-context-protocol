public import Model_Context_Protocol
public import Model_Context_Protocol_Server

extension ModelContextProtocol.Server {
    public enum Laws {}
}

extension ModelContextProtocol.Server.Laws {
    public static func names<Input: ModelContextProtocol.Server.Input>(of _: Input.Type) -> Bool {
        let names = Input.parameters.map(\.name)
        return Set(names).count == names.count
    }
}
