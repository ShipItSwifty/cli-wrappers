#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `XcodeMessageSend`: sends a named message to Xcode and returns its JSON response.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``). The
    /// message `messages.list` lists the available messages; some route Xcode actions that change state.
    public struct XcodeMessageSend: XcodeMCPToolCall, Hashable {
        /// `XcodeMessageSend`.
        public static let name: XcodeMCPToolName = .xcodeMessageSend

        /// `tabIdentifier`: the window tab, from ``XcodeListWindows``. The Xcode 27.3 binary declares it required and has no `workspaceIdentifier` for this tool.
        public var tabIdentifier: String
        /// `message`: the message name, as a dot path such as `messages.list`.
        public var message: String
        /// `params`: the message's parameters.
        public var params: [String: JSONValue]?

        /// Creates an `XcodeMessageSend` call; `nil` fields are omitted.
        public init(tabIdentifier: String, message: String, params: [String: JSONValue]? = nil) {
            self.tabIdentifier = tabIdentifier
            self.message = message
            self.params = params
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case message
            case params
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(tabIdentifier, forKey: .tabIdentifier)
            try container.encode(message, forKey: .message)
            try container.encodeIfPresent(params, forKey: .params)
        }

        /// The structured result of `XcodeMessageSend`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `error`: why the message failed.
            public var error: String?
            /// `response`: the response, as sent.
            public var response: JSONValue?
        }
    }
}
