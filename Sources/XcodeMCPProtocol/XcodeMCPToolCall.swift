#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The workspace a target-scoped Xcode tool acts on. It encodes exactly one key.
public enum XcodeMCPScope: Sendable, Hashable, Encodable {
    /// `tabIdentifier`: a window tab from ``XcodeMCPTools/XcodeListWindows`` (probably Xcode with UI only).
    ///
    /// **Unverified:** the Xcode 27.3 `tools/list` capture came from a headless Xcode and lists no
    /// `tabIdentifier`. Prefer ``workspace(_:)``.
    case tab(String)
    /// `workspaceIdentifier`: a workspace from ``XcodeMCPTools/XcodeOpenWorkspace`` (headless Xcode).
    case workspace(String)

    /// The argument key this scope sets.
    public var key: String {
        switch self {
        case .tab: "tabIdentifier"
        case .workspace: "workspaceIdentifier"
        }
    }

    /// The identifier this scope passes.
    public var identifier: String {
        switch self {
        case .tab(let identifier), .workspace(let identifier): identifier
        }
    }

    /// Encodes `{"tabIdentifier": …}` or `{"workspaceIdentifier": …}`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: ScopeCodingKeys.self)
        try encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
    }

    /// Encodes the scope's one key into a tool's own keyed container.
    func encode<Key: CodingKey>(to container: inout KeyedEncodingContainer<Key>, tab: Key, workspace: Key) throws {
        switch self {
        case .tab(let identifier): try container.encode(identifier, forKey: tab)
        case .workspace(let identifier): try container.encode(identifier, forKey: workspace)
        }
    }

    private enum ScopeCodingKeys: String, CodingKey {
        case tabIdentifier, workspaceIdentifier
    }
}

/// A typed call to one of Xcode's MCP tools: its arguments, its name, and the shape of its result.
///
/// Build the request with ``MCPMessages/callTool(id:_:progressToken:)`` and decode the response with
/// ``decodeOutput(from:)``:
///
/// ```swift
/// let call = XcodeMCPTools.XcodeListSchemes(scope: .workspace("workspace-1"))
/// let request = try MCPMessages.callTool(id: 7, call)
/// // … send `request`, receive `response` …
/// let result = try MCPMessages.decodeResult(MCPCallToolResult.self, from: response)
/// let schemes = try XcodeMCPTools.XcodeListSchemes.decodeOutput(from: result)
/// ```
public protocol XcodeMCPToolCall: Encodable, Sendable {
    /// The decoded `structuredContent` of a successful call.
    associatedtype Output: Decodable & Sendable

    /// The tool's name.
    static var name: XcodeMCPToolName { get }
}

extension XcodeMCPToolCall {
    /// Decodes a `tools/call` result into ``Output``.
    ///
    /// - Throws: ``MCPToolExecutionError`` when the tool reported a failure; `DecodingError` when the
    ///   result does not match ``Output``.
    public static func decodeOutput(from result: MCPCallToolResult) throws -> Output {
        try result.structured(Output.self)
    }

    /// The call's arguments as a JSON object.
    ///
    /// - Throws: `EncodingError` when the call does not encode to a JSON object.
    public func arguments() throws -> [String: MCPJSONValue] {
        guard case .object(let members) = try MCPJSONValue(encoding: self) else {
            throw EncodingError.invalidValue(
                self, EncodingError.Context(codingPath: [], debugDescription: "Tool arguments must encode to a JSON object."))
        }
        return members
    }
}

/// The typed Xcode MCP tools, in a namespace so their names never collide with a consumer's types.
///
/// 51 of the 62 tools' fields mirror the Xcode 27.3 `tools/list` schema key for key; the other 11 are
/// unverified (see below).
///
/// **Verified** against a saved Xcode 27.3 `tools/list` capture, taken from a headless Xcode: 51 tools,
/// including the four headless-only ones (`XcodeNewProject`, `XcodeListWorkspaces`, `XcodeOpenWorkspace`,
/// `XcodeCloseWorkspace`). For those, the encoded argument keys are a subset of `inputSchema.properties`,
/// every `inputSchema.required` key can be set, and instances synthesized from `outputSchema` decode into
/// `Output`. A capture holds schemas only: it records no defaults, units, or the values a `String` field
/// accepts beyond what `inputSchema` states. Because the capture came from a headless Xcode, it lists
/// `workspaceIdentifier` and never `tabIdentifier`: ``XcodeMCPScope/tab(_:)`` is unverified.
///
/// **Unverified:** these 11 tools were absent from that capture, so they are probably offered only by Xcode
/// with UI. Their schemas come from earlier captures that were not re-checked: `XcodeGetCurrentFile`,
/// `XcodeGlob`, `XcodeGrep`, `XcodeLS`, `XcodeListNavigatorIssues`, `XcodeListWindows`, `XcodeMV`,
/// `XcodeMakeDir`, `XcodeRead`, `XcodeUpdate`, and `XcodeWrite`.
///
/// To re-check, save a `tools/list` result, point `XCODE_MCP_TOOLS_LIST` at it, and run
/// `swift test --filter XcodeMCPSchema`. The check skips tools absent from the file and prints their names.
/// Any tool, typed here or not, can be called with ``MCPMessages/callTool(id:name:arguments:progressToken:)``.
public enum XcodeMCPTools {}

/// An empty set of coding keys, for tools that take no arguments.
enum NoArgumentKeys: CodingKey {}
