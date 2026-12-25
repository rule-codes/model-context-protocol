public import IETF_RFC_3986
import Model_Context_Protocol

extension ModelContextProtocol.Server {
    enum Change: Hashable {
        case tools
        case prompts
        case resources
        case resource(IETF.RFC.`3986`.URI)
    }
}

extension ModelContextProtocol.Server.Change {
    static func all(from old: ModelContextProtocol.Server, to new: ModelContextProtocol.Server) -> [Self] {
        var changes: [Self] = []
        changes.reserveCapacity(3)
        if old.tools.map(\.definition) != new.tools.map(\.definition) { changes.append(.tools) }
        if old.prompts.map(\.definition) != new.prompts.map(\.definition) { changes.append(.prompts) }
        if old.resources.map(\.definition) != new.resources.map(\.definition)
            || old.templates.map(\.definition) != new.templates.map(\.definition)
        {
            changes.append(.resources)
        }
        return changes
    }

    func line(
        in version: ModelContextProtocol.Version,
        meta: ModelContextProtocol.Meta? = nil
    ) -> String? {
        switch self {
        case .tools:
            ModelContextProtocol.Server.Connection.line(ModelContextProtocol.Tool.ListChanged(meta: meta), in: version)

        case .prompts:
            ModelContextProtocol.Server.Connection.line(ModelContextProtocol.Prompt.ListChanged(meta: meta), in: version)

        case .resources:
            ModelContextProtocol.Server.Connection.line(ModelContextProtocol.Resource.ListChanged(meta: meta), in: version)

        case .resource(let uri):
            ModelContextProtocol.Server.Connection.line(ModelContextProtocol.Resource.Updated(uri: uri, meta: meta), in: version)
        }
    }
}
