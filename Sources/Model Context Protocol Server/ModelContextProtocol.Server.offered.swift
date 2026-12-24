import Cardinal
import IETF_RFC_3986
import IETF_RFC_6570
import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server {
    func page<Item>(
        _ items: [Item],
        from cursor: String?
    ) throws(JSON_RPC::JSONRPC.Error) -> (items: [Item], next: String?) {
        let start = cursor.map { Int($0) ?? -1 } ?? 0
        guard start == 0 || items.indices.contains(start) else { throw .invalid("Invalid cursor") }
        guard let page = page.map({ Int(clamping: $0) }), page > 0, items.count - start > page else { return (Swift.Array(items[start...]), nil) }
        return (Swift.Array(items[start..<(start + page)]), String(start + page))
    }

    func read(
        _ asked: String,
        _ context: Context
    ) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Resource.Read.Result? {
        if let resource = resources.first(where: { $0.definition.uri == asked }) { return try await resource.read(context) }
        for (template, values) in matches(asked) {
            if let result = try await template.read(asked, values, context) { return result }
        }
        return nil
    }

    func holds(_ asked: String) -> Bool {
        resources.contains { $0.definition.uri == asked } || !matches(asked).isEmpty
    }

    private func matches(_ text: String) -> [(template: Resource.Template, values: [String: String])] {
        let uri: IETF.RFC.`3986`.URI
        do throws(IETF.RFC.`3986`.Error) { uri = try IETF.RFC.`3986`.URI(text) } catch { return [] }
        return templates.compactMap { template in template.matcher.match(uri).map { (template, $0) } }
    }

    func prompt(
        _ request: ModelContextProtocol.Prompt.Get,
        _ context: Context
    ) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Prompt.Get.Result {
        guard let prompt = prompts.first(where: { $0.definition.name == request.name }) else {
            throw .invalid("Unknown prompt: \(request.name)")
        }
        let arguments = try Self.texts(request.arguments)
        for argument in prompt.definition.arguments ?? [] where argument.isRequired == true && arguments[argument.name] == nil {
            throw .invalid("Missing required argument: \(argument.name)")
        }
        return try await prompt.get(arguments, context)
    }

    func complete(
        _ request: ModelContextProtocol.Completion,
        _ context: Context
    ) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Completion.Result {
        switch request.reference {
        case .prompt(let name, _):
            guard prompts.contains(where: { $0.definition.name == name }) else { throw .invalid("Unknown prompt: \(name)") }

        case .resource(let uri):
            guard templates.contains(where: { $0.definition.uriTemplate == uri }) || resources.contains(where: { $0.definition.uri == uri })
            else { throw .missing(resource: uri, in: context.version) }
        }
        let completion = completions.first { $0.argument == request.argument.name && $0.completes(request.reference) }
        let chosen = try Self.texts(request.context?.arguments)
        let values = try await completion?.complete(request.argument.value, chosen, context) ?? []
        return ModelContextProtocol.Completion.Result(
            completion: ModelContextProtocol.Completion.Values(
                values: Swift.Array(values.prefix(100)),
                total: values.count,
                hasMore: values.count > 100
            )
        )
    }

    private static func texts(
        _ object: IETF.RFC.`8259`.Object?
    ) throws(JSON_RPC::JSONRPC.Error) -> [String: String] {
        var texts: [String: String] = [:]
        for member in object ?? IETF.RFC.`8259`.Object() {
            guard let text = member.value.string else { throw .invalid("The argument \(member.key) is not a string") }
            texts[member.key] = text
        }
        return texts
    }
}
