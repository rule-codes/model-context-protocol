import IETF_RFC_8259
import Model_Context_Protocol

extension ModelContextProtocol.Server {
    struct Offer: Hashable {
        var tools: Bool
        var resources: Bool
        var prompts: Bool
        var completions: Bool
        var logs: Bool
        var tasks: Bool
    }
}

extension ModelContextProtocol.Server.Offer {
    init(_ server: ModelContextProtocol.Server) {
        resources = !server.resources.isEmpty || !server.templates.isEmpty
        prompts = !server.prompts.isEmpty
        tools = !server.tools.isEmpty || !(resources || prompts)
        completions = !server.completions.isEmpty
        logs = server.logs
        tasks = server.tasks != nil
    }

    func union(_ other: Self) -> Self {
        Self(
            tools: tools || other.tools,
            resources: resources || other.resources,
            prompts: prompts || other.prompts,
            completions: completions || other.completions,
            logs: logs || other.logs,
            tasks: tasks || other.tasks
        )
    }

    func capabilities(
        isLive: Bool,
        in version: ModelContextProtocol.Version
    ) -> ModelContextProtocol.Capabilities.Server {
        let empty = IETF.RFC.`8259`.Object()
        let isTasked = tasks && isLive && version == .`2025-11-25`
        return ModelContextProtocol.Capabilities.Server(
            logging: logs ? empty : nil,
            completions: completions ? empty : nil,
            prompts: prompts ? ModelContextProtocol.Capabilities.Prompts(listChanged: isLive) : nil,
            resources: resources
                ? ModelContextProtocol.Capabilities.Resources(subscribe: isLive, listChanged: isLive) : nil,
            tools: tools ? ModelContextProtocol.Capabilities.Tools(listChanged: isLive) : nil,
            tasks: isTasked
                ? [
                    "list": .object(empty),
                    "cancel": .object(empty),
                    "requests": .object(["tools": .object(["call": .object(empty)])]),
                ] : nil
        )
    }
}
