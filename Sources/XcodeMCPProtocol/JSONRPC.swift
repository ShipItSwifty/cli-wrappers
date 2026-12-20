#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// A JSON-RPC 2.0 request id: a number or a string.
///
/// The caller allocates ids and correlates responses with requests; this module keeps no state.
public enum JSONRPCID: Sendable, Hashable, Codable {
    /// A numeric id.
    case int(Int)
    /// A string id.
    case string(String)

    /// Decodes a numeric or string id.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "A JSON-RPC id is a number or a string.")
        }
    }

    /// Encodes the id as a JSON number or string.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        }
    }
}

extension JSONRPCID {
    var jsonValue: MCPJSONValue {
        switch self {
        case .int(let value): .int(value)
        case .string(let value): .string(value)
        }
    }
}

extension JSONRPCID: ExpressibleByIntegerLiteral {
    /// Creates an ``int(_:)`` id.
    public init(integerLiteral value: Int) {
        self = .int(value)
    }
}

extension JSONRPCID: ExpressibleByStringLiteral {
    /// Creates a ``string(_:)`` id.
    public init(stringLiteral value: String) {
        self = .string(value)
    }
}

/// A JSON-RPC 2.0 request: a call that expects a response with the same ``id``.
public struct JSONRPCRequest: Sendable, Hashable, Codable {
    /// The id the response echoes.
    public var id: JSONRPCID
    /// The method to call, for example `tools/call`.
    public var method: String
    /// The method's parameters; omitted from the JSON when `nil`.
    public var params: MCPJSONValue?

    /// Creates a request.
    public init(id: JSONRPCID, method: String, params: MCPJSONValue? = nil) {
        self.id = id
        self.method = method
        self.params = params
    }

    private enum CodingKeys: String, CodingKey {
        case jsonrpc, id, method, params
    }

    /// Decodes a request. A missing `jsonrpc` member is accepted.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(JSONRPCID.self, forKey: .id)
        self.method = try container.decode(String.self, forKey: .method)
        self.params = try container.decodeIfPresent(MCPJSONValue.self, forKey: .params)
    }

    /// Encodes the request with `"jsonrpc": "2.0"`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(JSONRPCMessage.version, forKey: .jsonrpc)
        try container.encode(id, forKey: .id)
        try container.encode(method, forKey: .method)
        try container.encodeIfPresent(params, forKey: .params)
    }
}

/// A JSON-RPC 2.0 notification: a message with a method and no id, which gets no response.
public struct JSONRPCNotification: Sendable, Hashable, Codable {
    /// The notification's method, for example `notifications/initialized`.
    public var method: String
    /// The notification's parameters; omitted from the JSON when `nil`.
    public var params: MCPJSONValue?

    /// Creates a notification.
    public init(method: String, params: MCPJSONValue? = nil) {
        self.method = method
        self.params = params
    }

    private enum CodingKeys: String, CodingKey {
        case jsonrpc, method, params
    }

    /// Decodes a notification. A missing `jsonrpc` member is accepted.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.method = try container.decode(String.self, forKey: .method)
        self.params = try container.decodeIfPresent(MCPJSONValue.self, forKey: .params)
    }

    /// Encodes the notification with `"jsonrpc": "2.0"`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(JSONRPCMessage.version, forKey: .jsonrpc)
        try container.encode(method, forKey: .method)
        try container.encodeIfPresent(params, forKey: .params)
    }
}

/// The `error` member of a JSON-RPC 2.0 error response.
public struct JSONRPCError: Error, Sendable, Hashable, Codable {
    /// The error code; see the static codes JSON-RPC 2.0 reserves.
    public var code: Int
    /// A short description of the error.
    public var message: String
    /// Additional information the server attached.
    public var data: MCPJSONValue?

    /// Creates an error.
    public init(code: Int, message: String, data: MCPJSONValue? = nil) {
        self.code = code
        self.message = message
        self.data = data
    }

    /// `-32700`: the server could not parse the JSON it received.
    public static let parseError = -32_700
    /// `-32600`: the JSON is not a valid request.
    public static let invalidRequest = -32_600
    /// `-32601`: the method does not exist.
    public static let methodNotFound = -32_601
    /// `-32602`: the parameters are invalid.
    public static let invalidParams = -32_602
    /// `-32603`: an internal error.
    public static let internalError = -32_603
}

/// One JSON-RPC 2.0 message, classified by its members.
///
/// Framing stops at one message: ``decode(line:)`` reads one line and ``encodedLine()`` writes one.
/// Reading the stream, splitting it into lines, allocating ids, correlating responses, timeouts, and
/// cancellation are the caller's. Batches (JSON arrays) are not supported.
///
/// ```swift
/// let line = try JSONRPCMessage.request(MCPMessages.ping(id: 1)).encodedLine()
/// // {"id":1,"jsonrpc":"2.0","method":"ping"}\n
///
/// switch try JSONRPCMessage.decode(line: received) {
/// case .result(let id, let value): print(id, value)
/// case .error(let id, let error): print(id as Any, error)
/// case .request, .notification: break
/// }
/// ```
public enum JSONRPCMessage: Sendable, Hashable, Codable {
    /// A request: the message has an `id` and a `method`.
    case request(JSONRPCRequest)
    /// A notification: the message has a `method` and no `id`.
    case notification(JSONRPCNotification)
    /// A successful response: the message has a `result`.
    case result(id: JSONRPCID, MCPJSONValue)
    /// An error response: the message has an `error`. The id is `nil` when the server could not read
    /// the request's id.
    case error(id: JSONRPCID?, JSONRPCError)

    /// `"2.0"`, the value of every message's `jsonrpc` member.
    public static let version = "2.0"

    /// Decodes one message from one line of JSON (a trailing newline is accepted).
    ///
    /// An `id` and a `method` make a request; a `method` alone a notification; a `result` or an
    /// `error` a response.
    ///
    /// - Throws: `DecodingError` when the line is not JSON, or when it has neither a `method` nor a
    ///   `result` or `error`.
    public static func decode(line: Data) throws -> JSONRPCMessage {
        try JSONDecoder().decode(JSONRPCMessage.self, from: line)
    }

    /// Encodes the message as compact JSON with `"jsonrpc": "2.0"` and exactly one trailing `\n`.
    ///
    /// Keys are sorted. `JSONEncoder` escapes newlines inside strings, so the line has no other
    /// newline.
    public func encodedLine() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var data = try encoder.encode(self)
        data.append(0x0A)
        return data
    }

    private enum CodingKeys: String, CodingKey {
        case jsonrpc, id, method, params, result, error
    }

    /// Decodes and classifies a message.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(JSONRPCID.self, forKey: .id)
        if let method = try container.decodeIfPresent(String.self, forKey: .method) {
            let params = try container.decodeIfPresent(MCPJSONValue.self, forKey: .params)
            if let id {
                self = .request(JSONRPCRequest(id: id, method: method, params: params))
            } else {
                self = .notification(JSONRPCNotification(method: method, params: params))
            }
        } else if container.contains(.result) {
            guard let id else {
                throw DecodingError.dataCorruptedError(
                    forKey: .id, in: container, debugDescription: "A JSON-RPC result must have an id.")
            }
            self = .result(id: id, try container.decode(MCPJSONValue.self, forKey: .result))
        } else if container.contains(.error) {
            self = .error(id: id, try container.decode(JSONRPCError.self, forKey: .error))
        } else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "A JSON-RPC message has a method, a result, or an error."))
        }
    }

    /// Encodes the message with `"jsonrpc": "2.0"`. An error response without an id encodes
    /// `"id": null`.
    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .request(let request):
            try request.encode(to: encoder)
        case .notification(let notification):
            try notification.encode(to: encoder)
        case .result(let id, let value):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(Self.version, forKey: .jsonrpc)
            try container.encode(id, forKey: .id)
            try container.encode(value, forKey: .result)
        case .error(let id, let error):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(Self.version, forKey: .jsonrpc)
            if let id {
                try container.encode(id, forKey: .id)
            } else {
                try container.encodeNil(forKey: .id)
            }
            try container.encode(error, forKey: .error)
        }
    }
}
