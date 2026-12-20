#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `XcodeMessageSend`: sends a named message to Xcode and returns its JSON response.
    ///
    /// Offered by headless Xcode; whether Xcode with UI also offers it is unverified. **Verified**
    /// against the Xcode 27.3 `tools/list` capture, which came from a headless Xcode. The message
    /// `messages.list` lists the available messages; some route Xcode actions that change state.
    public struct XcodeMessageSend: XcodeMCPToolCall, Hashable {
        /// `XcodeMessageSend`.
        public static let name: XcodeMCPToolName = .xcodeMessageSend

        /// `workspaceIdentifier`: the workspace, from ``XcodeOpenWorkspace`` or ``XcodeListWorkspaces``. The Xcode 27.3 capture lists
        /// no `tabIdentifier` for this tool, so this call takes the identifier directly instead of an ``XcodeMCPScope``.
        public var workspaceIdentifier: String
        /// `message`: the message name, as a dot path such as `messages.list`.
        public var message: String
        /// `params`: the message's parameters.
        public var params: [String: MCPJSONValue]?

        /// Creates an `XcodeMessageSend` call; `nil` fields are omitted.
        public init(workspaceIdentifier: String, message: String, params: [String: MCPJSONValue]? = nil) {
            self.workspaceIdentifier = workspaceIdentifier
            self.message = message
            self.params = params
        }

        private enum CodingKeys: String, CodingKey {
            case workspaceIdentifier
            case message
            case params
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(workspaceIdentifier, forKey: .workspaceIdentifier)
            try container.encode(message, forKey: .message)
            try container.encodeIfPresent(params, forKey: .params)
        }

        /// The structured result of `XcodeMessageSend`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `error`: why the message failed.
            public var error: String?
            /// `response`: the response, as sent.
            public var response: MCPJSONValue?
        }
    }
}
