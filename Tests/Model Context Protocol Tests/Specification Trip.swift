import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol
import Testing

extension Specification {
    typealias Trip = @Sendable (Value, MCP.Version) throws -> Value

    static func node<T: MCP.Representable>(_: T.Type) -> Trip {
        { try T($0, in: $1).value(in: $1) }
    }

    static func request<T: MCP.Request>(_: T.Type) -> Trip {
        { value, version in
            let request = try JSONRPC.Request(value)
            let id = try #require(request.id)
            return try T(request, in: version).request(id: id, in: version).value
        }
    }

    static func notification<T: MCP.Notification>(_: T.Type) -> Trip {
        { value, version in
            try T(JSONRPC.Request(value), in: version).notification(in: version).value
        }
    }

    static func response<T: MCP.Request>(_: T.Type) -> Trip {
        { value, version in
            let response = try JSONRPC.Response(value)
            let answer = try T.answer(of: response, in: version)
            return try T.response(answer, id: response.id, in: version).value
        }
    }

    static func each<T: MCP.Representable>(_: T.Type) -> Trip {
        { value, version in
            var members: [(key: String, value: Value)] = []
            for member in try #require(value.object) {
                members.append((member.key, try T(member.value, in: version).value(in: version)))
            }
            return .object(IETF.RFC.`8259`.Object(members))
        }
    }

    static let error: Trip = { value, _ in try #require(JSONRPC.Error(value)).value }

    static let requests: [String: (request: Trip, response: Trip, definition: String, answer: String)] = [
        "initialize": pair(MCP.Initialize.self, "InitializeRequest", "InitializeResult"),
        "ping": pair(MCP.Ping.self, "PingRequest", "EmptyResult"),
        "server/discover": pair(MCP.Discover.self, "DiscoverRequest", "DiscoverResult"),
        "tools/list": pair(MCP.Tool.List.self, "ListToolsRequest", "ListToolsResult"),
        "tools/call": pair(MCP.Tool.Call.self, "CallToolRequest", "CallToolResult"),
        "resources/list": pair(MCP.Resource.List.self, "ListResourcesRequest", "ListResourcesResult"),
        "resources/templates/list": pair(
            MCP.Resource.Template.List.self,
            "ListResourceTemplatesRequest",
            "ListResourceTemplatesResult"
        ),
        "resources/read": pair(MCP.Resource.Read.self, "ReadResourceRequest", "ReadResourceResult"),
        "resources/subscribe": pair(MCP.Resource.Subscribe.self, "SubscribeRequest", "EmptyResult"),
        "resources/unsubscribe": pair(MCP.Resource.Unsubscribe.self, "UnsubscribeRequest", "EmptyResult"),
        "subscriptions/listen": pair(MCP.Subscription.Listen.self, "SubscriptionsListenRequest", "EmptyResult"),
        "prompts/list": pair(MCP.Prompt.List.self, "ListPromptsRequest", "ListPromptsResult"),
        "prompts/get": pair(MCP.Prompt.Get.self, "GetPromptRequest", "GetPromptResult"),
        "completion/complete": pair(MCP.Completion.self, "CompleteRequest", "CompleteResult"),
        "logging/setLevel": pair(MCP.Logging.SetLevel.self, "SetLevelRequest", "EmptyResult"),
        "sampling/createMessage": pair(MCP.Sampling.CreateMessage.self, "CreateMessageRequest", "CreateMessageResult"),
        "elicitation/create": pair(MCP.Elicitation.Create.self, "ElicitRequest", "ElicitResult"),
        "roots/list": pair(MCP.Root.List.self, "ListRootsRequest", "ListRootsResult"),
        "tasks/get": pair(MCP.Task.Get.self, "GetTaskRequest", "GetTaskResult"),
        "tasks/result": pair(MCP.Task.Payload.self, "GetTaskPayloadRequest", "GetTaskPayloadResult"),
        "tasks/cancel": pair(MCP.Task.Cancel.self, "CancelTaskRequest", "CancelTaskResult"),
        "tasks/list": pair(MCP.Task.List.self, "ListTasksRequest", "ListTasksResult"),
    ]

    static func pair<T: MCP.Request>(
        _ type: T.Type,
        _ definition: String,
        _ answer: String
    ) -> (request: Trip, response: Trip, definition: String, answer: String) {
        (request(type), response(type), definition, answer)
    }

    static let notifications: [String: (trip: Trip, definition: String)] = [
        "notifications/initialized": (notification(MCP.Initialized.self), "InitializedNotification"),
        "notifications/cancelled": (notification(MCP.Cancellation.self), "CancelledNotification"),
        "notifications/progress": (notification(MCP.Progress.self), "ProgressNotification"),
        "notifications/message": (notification(MCP.Logging.Message.self), "LoggingMessageNotification"),
        "notifications/tools/list_changed": (notification(MCP.Tool.ListChanged.self), "ToolListChangedNotification"),
        "notifications/prompts/list_changed": (
            notification(MCP.Prompt.ListChanged.self), "PromptListChangedNotification"
        ),
        "notifications/resources/list_changed": (
            notification(MCP.Resource.ListChanged.self), "ResourceListChangedNotification"
        ),
        "notifications/resources/updated": (
            notification(MCP.Resource.Updated.self), "ResourceUpdatedNotification"
        ),
        "notifications/subscriptions/acknowledged": (
            notification(MCP.Subscription.Acknowledged.self), "SubscriptionsAcknowledgedNotification"
        ),
        "notifications/roots/list_changed": (notification(MCP.Root.ListChanged.self), "RootsListChangedNotification"),
        "notifications/elicitation/complete": (
            notification(MCP.Elicitation.Complete.self), "ElicitationCompleteNotification"
        ),
        "notifications/tasks/status": (notification(MCP.Task.Changed.self), "TaskStatusNotification"),
    ]

    static let definitionsTrips: [String: Trip] = [
        "AudioContent": node(MCP.Content.self),
        "BlobResourceContents": node(MCP.Resource.Contents.self),
        "BooleanSchema": node(MCP.Elicitation.Property.self),
        "CallToolRequest": request(MCP.Tool.Call.self),
        "CallToolRequestParams": node(MCP.Tool.Call.self),
        "CallToolResult": node(MCP.Tool.Call.Result.self),
        "CallToolResultResponse": response(MCP.Tool.Call.self),
        "CancelledNotification": notification(MCP.Cancellation.self),
        "CancelledNotificationParams": node(MCP.Cancellation.self),
        "ClientCapabilities": node(MCP.Capabilities.Client.self),
        "CompleteRequest": request(MCP.Completion.self),
        "CompleteRequestParams": node(MCP.Completion.self),
        "CompleteResult": node(MCP.Completion.Result.self),
        "CompleteResultResponse": response(MCP.Completion.self),
        "CreateMessageRequest": node(MCP.Input.Request.self),
        "CreateMessageRequestParams": node(MCP.Sampling.CreateMessage.self),
        "CreateMessageResult": node(MCP.Input.Response.self),
        "DiscoverRequest": request(MCP.Discover.self),
        "DiscoverResult": node(MCP.Discover.Result.self),
        "DiscoverResultResponse": response(MCP.Discover.self),
        "ElicitRequest": node(MCP.Input.Request.self),
        "ElicitRequestFormParams": node(MCP.Elicitation.Create.self),
        "ElicitRequestURLParams": node(MCP.Elicitation.Create.self),
        "ElicitResult": node(MCP.Input.Response.self),
        "EmbeddedResource": node(MCP.Content.self),
        "GetPromptRequest": request(MCP.Prompt.Get.self),
        "GetPromptRequestParams": node(MCP.Prompt.Get.self),
        "GetPromptResult": node(MCP.Prompt.Get.Result.self),
        "GetPromptResultResponse": response(MCP.Prompt.Get.self),
        "HeaderMismatchError": node(MCP.Failure.self),
        "ImageContent": node(MCP.Content.self),
        "InputRequests": each(MCP.Input.Request.self),
        "InputRequiredResult": node(MCP.Input.Required.self),
        "InputResponses": each(MCP.Input.Response.self),
        "InternalError": error,
        "InvalidParamsError": error,
        "ListPromptsRequest": request(MCP.Prompt.List.self),
        "ListPromptsResult": node(MCP.Prompt.List.Result.self),
        "ListPromptsResultResponse": response(MCP.Prompt.List.self),
        "ListResourceTemplatesRequest": request(MCP.Resource.Template.List.self),
        "ListResourceTemplatesResult": node(MCP.Resource.Template.List.Result.self),
        "ListResourceTemplatesResultResponse": response(MCP.Resource.Template.List.self),
        "ListResourcesRequest": request(MCP.Resource.List.self),
        "ListResourcesResult": node(MCP.Resource.List.Result.self),
        "ListResourcesResultResponse": response(MCP.Resource.List.self),
        "ListRootsRequest": node(MCP.Input.Request.self),
        "ListRootsResult": node(MCP.Input.Response.self),
        "ListToolsRequest": request(MCP.Tool.List.self),
        "ListToolsResult": node(MCP.Tool.List.Result.self),
        "ListToolsResultResponse": response(MCP.Tool.List.self),
        "LoggingMessageNotification": notification(MCP.Logging.Message.self),
        "LoggingMessageNotificationParams": node(MCP.Logging.Message.self),
        "MethodNotFoundError": error,
        "MissingRequiredClientCapabilityError": node(MCP.Failure.self),
        "ModelPreferences": node(MCP.Sampling.Preferences.self),
        "NumberSchema": node(MCP.Elicitation.Property.self),
        "PaginatedRequestParams": node(MCP.Tool.List.self),
        "ParseError": error,
        "ProgressNotification": notification(MCP.Progress.self),
        "ProgressNotificationParams": node(MCP.Progress.self),
        "PromptListChangedNotification": notification(MCP.Prompt.ListChanged.self),
        "ReadResourceRequest": request(MCP.Resource.Read.self),
        "ReadResourceResult": node(MCP.Resource.Read.Result.self),
        "ReadResourceResultResponse": response(MCP.Resource.Read.self),
        "Resource": node(MCP.Resource.self),
        "ResourceLink": node(MCP.Content.self),
        "ResourceListChangedNotification": notification(MCP.Resource.ListChanged.self),
        "ResourceUpdatedNotification": notification(MCP.Resource.Updated.self),
        "ResourceUpdatedNotificationParams": node(MCP.Resource.Updated.self),
        "Root": node(MCP.Root.self),
        "SamplingMessage": node(MCP.Sampling.Message.self),
        "ServerCapabilities": node(MCP.Capabilities.Server.self),
        "StringSchema": node(MCP.Elicitation.Property.self),
        "SubscriptionsAcknowledgedNotification": notification(MCP.Subscription.Acknowledged.self),
        "SubscriptionsListenRequest": request(MCP.Subscription.Listen.self),
        "SubscriptionsListenResult": node(MCP.Empty.self),
        "SubscriptionsListenResultResponse": response(MCP.Subscription.Listen.self),
        "TextContent": node(MCP.Content.self),
        "TextResourceContents": node(MCP.Resource.Contents.self),
        "TitledMultiSelectEnumSchema": node(MCP.Elicitation.Property.self),
        "TitledSingleSelectEnumSchema": node(MCP.Elicitation.Property.self),
        "Tool": node(MCP.Tool.self),
        "ToolListChangedNotification": notification(MCP.Tool.ListChanged.self),
        "ToolResultContent": node(MCP.Sampling.Block.self),
        "ToolUseContent": node(MCP.Sampling.Block.self),
        "UnsupportedProtocolVersionError": node(MCP.Failure.self),
        "UntitledMultiSelectEnumSchema": node(MCP.Elicitation.Property.self),
        "UntitledSingleSelectEnumSchema": node(MCP.Elicitation.Property.self),
    ]
}
