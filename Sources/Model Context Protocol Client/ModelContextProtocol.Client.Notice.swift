import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a server will tell more as the protocol grows.
    public enum Notice: Hashable, Sendable {
        case tools
        case prompts
        case resources
        case resource(ModelContextProtocol.Resource.Updated)
        case message(ModelContextProtocol.Logging.Message)
        case elicitation(ModelContextProtocol.Elicitation.Complete)
        case task(ModelContextProtocol.Task.Changed)
        case listening(ModelContextProtocol.Subscription.Acknowledged)
    }
}

extension ModelContextProtocol.Client.Notice {
    init?(_ request: JSON_RPC::JSONRPC.Request, in version: ModelContextProtocol.Version) {
        do throws(JSON_RPC::JSONRPC.Error) {
            switch ModelContextProtocol.Method(rawValue: request.method) {
            case .toolsListChanged: self = .tools
            case .promptsListChanged: self = .prompts
            case .resourcesListChanged: self = .resources
            case .resourcesUpdated: self = .resource(try ModelContextProtocol.Resource.Updated(request, in: version))
            case .loggingMessage: self = .message(try ModelContextProtocol.Logging.Message(request, in: version))
            case .elicitationComplete: self = .elicitation(try ModelContextProtocol.Elicitation.Complete(request, in: version))
            case .tasksStatus: self = .task(try ModelContextProtocol.Task.Changed(request, in: version))
            case .subscriptionsAcknowledged: self = .listening(try ModelContextProtocol.Subscription.Acknowledged(request, in: version))
            default: return nil
            }
        } catch {
            return nil
        }
    }
}
