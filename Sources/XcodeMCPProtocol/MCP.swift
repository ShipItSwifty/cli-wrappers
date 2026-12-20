#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// An MCP protocol version, sent in `initialize` and echoed by the server.
///
/// The set is open; the members below are the versions Xcode 27.3's `mcpbridge` names.
public struct MCPProtocolVersion: Sendable, Hashable, Codable {
    /// The version string, for example `2025-06-18`.
    public let rawValue: String

    /// Creates a version the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `2024-11-05`.
    public static let v20241105 = Self("2024-11-05")
    /// `2025-03-26`.
    public static let v20250326 = Self("2025-03-26")
    /// `2025-06-18`.
    public static let v20250618 = Self("2025-06-18")

    /// Decodes the version from a JSON string.
    public init(from decoder: any Decoder) throws {
        self.rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    /// Encodes the version as a JSON string.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

/// The name and version of an MCP client or server (`clientInfo`, `serverInfo`).
public struct MCPImplementation: Sendable, Hashable, Codable {
    /// The program's identifier.
    public var name: String
    /// The program's version.
    public var version: String
    /// A human-readable name.
    public var title: String?

    /// Creates an implementation description.
    public init(name: String, version: String, title: String? = nil) {
        self.name = name
        self.version = version
        self.title = title
    }

    var jsonValue: MCPJSONValue {
        var members: [String: MCPJSONValue] = ["name": .string(name), "version": .string(version)]
        if let title {
            members["title"] = .string(title)
        }
        return .object(members)
    }
}

/// The result of `initialize`.
public struct MCPInitializeResult: Sendable, Hashable, Codable {
    /// The protocol version the server chose.
    public var protocolVersion: MCPProtocolVersion
    /// The server's capabilities, as sent.
    public var capabilities: MCPJSONValue
    /// The server's name and version.
    public var serverInfo: MCPImplementation
    /// Usage instructions the server offers to the client's model.
    public var instructions: String?

    /// Creates an `initialize` result.
    public init(
        protocolVersion: MCPProtocolVersion,
        capabilities: MCPJSONValue = [:],
        serverInfo: MCPImplementation,
        instructions: String? = nil
    ) {
        self.protocolVersion = protocolVersion
        self.capabilities = capabilities
        self.serverInfo = serverInfo
        self.instructions = instructions
    }
}

/// One tool in a `tools/list` result.
public struct MCPTool: Sendable, Hashable, Codable {
    /// The name to pass to `tools/call`.
    public var name: String
    /// A human-readable name.
    public var title: String?
    /// What the tool does.
    public var description: String?
    /// The JSON Schema of the tool's arguments.
    public var inputSchema: MCPJSONValue
    /// The JSON Schema of the tool's `structuredContent`.
    public var outputSchema: MCPJSONValue?
    /// Hints about the tool's behavior.
    public var annotations: MCPJSONValue?
    /// The tool's `_meta` member. Xcode sets `anthropic/alwaysLoad` on some tools.
    public var meta: [String: MCPJSONValue]?

    /// Creates a tool description.
    public init(
        name: String,
        title: String? = nil,
        description: String? = nil,
        inputSchema: MCPJSONValue,
        outputSchema: MCPJSONValue? = nil,
        annotations: MCPJSONValue? = nil,
        meta: [String: MCPJSONValue]? = nil
    ) {
        self.name = name
        self.title = title
        self.description = description
        self.inputSchema = inputSchema
        self.outputSchema = outputSchema
        self.annotations = annotations
        self.meta = meta
    }

    private enum CodingKeys: String, CodingKey {
        case name, title, description, inputSchema, outputSchema, annotations
        case meta = "_meta"
    }
}

/// The result of `tools/list`.
public struct MCPListToolsResult: Sendable, Hashable, Codable {
    /// The tools on this page.
    public var tools: [MCPTool]
    /// The cursor for the next page; `nil` on the last page.
    public var nextCursor: String?

    /// Creates a `tools/list` result.
    public init(tools: [MCPTool], nextCursor: String? = nil) {
        self.tools = tools
        self.nextCursor = nextCursor
    }
}

/// One item of a tool result's `content`.
///
/// Types other than `text` and `image` (audio, resource links, embedded resources) decode as
/// ``other(_:)`` with the whole item. Annotations on `text` and `image` items are not kept.
public enum MCPContent: Sendable, Hashable, Codable {
    /// `{"type": "text", "text": …}`.
    case text(String)
    /// `{"type": "image", "data": …, "mimeType": …}` with base64-encoded data.
    case image(base64: String, mimeType: String)
    /// Any other item, as sent.
    case other(MCPJSONValue)

    /// Decodes a content item; an unknown or malformed item becomes ``other(_:)``.
    public init(from decoder: any Decoder) throws {
        let value = try MCPJSONValue(from: decoder)
        switch (value["type"], value["text"], value["data"], value["mimeType"]) {
        case (.string("text"), .string(let text), _, _):
            self = .text(text)
        case (.string("image"), _, .string(let data), .string(let mimeType)):
            self = .image(base64: data, mimeType: mimeType)
        default:
            self = .other(value)
        }
    }

    /// Encodes the item in its MCP form; ``other(_:)`` encodes its value unchanged.
    public func encode(to encoder: any Encoder) throws {
        let value: MCPJSONValue
        switch self {
        case .text(let text):
            value = ["type": "text", "text": .string(text)]
        case .image(let data, let mimeType):
            value = ["type": "image", "data": .string(data), "mimeType": .string(mimeType)]
        case .other(let other):
            value = other
        }
        try value.encode(to: encoder)
    }
}

/// The result of `tools/call`.
public struct MCPCallToolResult: Sendable, Hashable, Codable {
    /// The unstructured result; empty when the server sent none.
    public var content: [MCPContent]
    /// The structured result, matching the tool's `outputSchema`.
    public var structuredContent: MCPJSONValue?
    /// Whether the tool reported a failure. Absent means `false`.
    public var isError: Bool

    /// Creates a `tools/call` result.
    public init(content: [MCPContent] = [], structuredContent: MCPJSONValue? = nil, isError: Bool = false) {
        self.content = content
        self.structuredContent = structuredContent
        self.isError = isError
    }

    private enum CodingKeys: String, CodingKey {
        case content, structuredContent, isError
    }

    /// Decodes a result; a missing `content` is empty and a missing `isError` is `false`.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.content = try container.decodeIfPresent([MCPContent].self, forKey: .content) ?? []
        self.structuredContent = try container.decodeIfPresent(MCPJSONValue.self, forKey: .structuredContent)
        self.isError = try container.decodeIfPresent(Bool.self, forKey: .isError) ?? false
    }

    /// The text of every ``MCPContent/text(_:)`` item, in order.
    public var texts: [String] {
        content.compactMap {
            guard case .text(let text) = $0 else {
                return nil
            }
            return text
        }
    }

    /// Decodes the structured result as `type`.
    ///
    /// Uses ``structuredContent`` when present; otherwise parses the first text item as JSON. The
    /// fallback is an assumption about servers that put JSON in text and is not documented by Xcode.
    ///
    /// - Throws: ``MCPToolExecutionError`` when ``isError`` is `true`; `DecodingError` when there is
    ///   nothing to decode or it does not match `type`.
    public func structured<T: Decodable>(_ type: T.Type) throws -> T {
        if isError {
            throw MCPToolExecutionError(result: self)
        }
        if let structuredContent {
            return try structuredContent.decode(type)
        }
        guard let text = texts.first else {
            throw DecodingError.valueNotFound(
                type,
                DecodingError.Context(codingPath: [], debugDescription: "The tool result has no structuredContent and no text content."))
        }
        return try JSONDecoder().decode(type, from: Data(text.utf8))
    }
}

/// A tool call that the server ran and that failed: a `tools/call` result with `isError: true`.
///
/// This is not a protocol error; those arrive as ``JSONRPCError``.
public struct MCPToolExecutionError: Error, Sendable, Hashable {
    /// The failed call's result.
    public var result: MCPCallToolResult

    /// Creates the error from a failed result.
    public init(result: MCPCallToolResult) {
        self.result = result
    }

    /// The result's text items joined with newlines.
    public var message: String {
        result.texts.joined(separator: "\n")
    }
}

/// The parameters of a `notifications/progress` notification.
public struct MCPProgress: Sendable, Hashable, Codable {
    /// The token the request passed in `_meta.progressToken`.
    public var progressToken: JSONRPCID
    /// The progress so far; it increases with each notification.
    public var progress: Double
    /// The total, when known.
    public var total: Double?
    /// A human-readable status.
    public var message: String?

    /// Creates progress parameters.
    public init(progressToken: JSONRPCID, progress: Double, total: Double? = nil, message: String? = nil) {
        self.progressToken = progressToken
        self.progress = progress
        self.total = total
        self.message = message
    }
}

/// Builders for the MCP messages a client sends, and a decoder for the responses.
///
/// Every builder is pure and takes its id from the caller. None picks a protocol version or any
/// other default for you.
///
/// ```swift
/// let initialize = MCPMessages.initialize(
///     id: 1,
///     protocolVersion: .v20250618,
///     clientInfo: MCPImplementation(name: "ExampleClient", version: "1.0.0")
/// )
/// let call = MCPMessages.callTool(id: 2, name: "XcodeListWindows", arguments: [:])
/// ```
public enum MCPMessages {
    /// `initialize`: the first request of a session.
    public static func initialize(
        id: JSONRPCID,
        protocolVersion: MCPProtocolVersion,
        clientInfo: MCPImplementation,
        capabilities: MCPJSONValue = [:]
    ) -> JSONRPCRequest {
        JSONRPCRequest(
            id: id,
            method: "initialize",
            params: [
                "protocolVersion": .string(protocolVersion.rawValue),
                "capabilities": capabilities,
                "clientInfo": clientInfo.jsonValue,
            ]
        )
    }

    /// `notifications/initialized`: sent after the `initialize` response, before other requests.
    public static func initialized() -> JSONRPCNotification {
        JSONRPCNotification(method: "notifications/initialized")
    }

    /// `ping`.
    public static func ping(id: JSONRPCID) -> JSONRPCRequest {
        JSONRPCRequest(id: id, method: "ping")
    }

    /// `tools/list`, optionally from a page's `nextCursor`.
    public static func listTools(id: JSONRPCID, cursor: String? = nil) -> JSONRPCRequest {
        JSONRPCRequest(id: id, method: "tools/list", params: cursor.map { ["cursor": .string($0)] })
    }

    /// `tools/call` for any tool by name.
    ///
    /// - Parameters:
    ///   - id: The request id.
    ///   - name: The tool's name.
    ///   - arguments: The tool's arguments.
    ///   - progressToken: Sent as `_meta.progressToken` to ask for `notifications/progress`.
    public static func callTool(
        id: JSONRPCID,
        name: String,
        arguments: [String: MCPJSONValue],
        progressToken: JSONRPCID? = nil
    ) -> JSONRPCRequest {
        var params: [String: MCPJSONValue] = ["name": .string(name), "arguments": .object(arguments)]
        if let progressToken {
            params["_meta"] = ["progressToken": progressToken.jsonValue]
        }
        return JSONRPCRequest(id: id, method: "tools/call", params: .object(params))
    }

    /// `tools/call` for a typed Xcode tool.
    ///
    /// - Throws: `EncodingError` when `call` does not encode to a JSON object.
    public static func callTool<Call: XcodeMCPToolCall>(
        id: JSONRPCID,
        _ call: Call,
        progressToken: JSONRPCID? = nil
    ) throws -> JSONRPCRequest {
        callTool(id: id, name: Call.name.rawValue, arguments: try call.arguments(), progressToken: progressToken)
    }

    /// `notifications/cancelled`: asks the server to stop working on a request.
    public static func cancelled(requestID: JSONRPCID, reason: String? = nil) -> JSONRPCNotification {
        var params: [String: MCPJSONValue] = ["requestId": requestID.jsonValue]
        if let reason {
            params["reason"] = .string(reason)
        }
        return JSONRPCNotification(method: "notifications/cancelled", params: .object(params))
    }

    /// Decodes a response's result as `type`.
    ///
    /// - Throws: The ``JSONRPCError`` of an error response; `DecodingError` when `message` is not a
    ///   response or its result does not match `type`.
    public static func decodeResult<T: Decodable>(_ type: T.Type, from message: JSONRPCMessage) throws -> T {
        switch message {
        case .result(_, let value):
            return try value.decode(type)
        case .error(_, let error):
            throw error
        case .request, .notification:
            throw DecodingError.typeMismatch(
                type,
                DecodingError.Context(codingPath: [], debugDescription: "The message is a request or a notification, not a response."))
        }
    }
}
