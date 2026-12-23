import IETF_RFC_8259
public import JSON
public import Model_Context_Protocol

extension ModelContextProtocol.Tool.Call.Result {
    public init(value: JSON, outcome: ModelContextProtocol.Server.Tool.Outcome = .succeeded, layout: JSON.Layout = .compacted) {
        let structured = IETF.RFC.`8259`.Value(value)
        self.init(
            content: [.text(ModelContextProtocol.Content.Text(value.serialize(layout: layout)))],
            structuredContent: structured.object == nil ? nil : structured,
            isError: outcome == .failed
        )
    }

    public static func failure(_ message: String) -> ModelContextProtocol.Tool.Call.Result {
        ModelContextProtocol.Tool.Call.Result(value: .object([("error", .string(message))]), outcome: .failed)
    }
}
