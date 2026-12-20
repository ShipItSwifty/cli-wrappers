#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `XcodeListNavigatorIssues`: lists the issues in Xcode's Issue navigator.
    ///
    /// Xcode with UI only. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeListNavigatorIssues: XcodeMCPToolCall, Hashable {
        /// `XcodeListNavigatorIssues`.
        public static let name: XcodeMCPToolName = .xcodeListNavigatorIssues

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `glob`: a glob the issue path must match.
        public var glob: String?
        /// `pattern`: a pattern the issue message must match.
        public var pattern: String?
        /// `severity`: the lowest severity to include. Values seen in the Xcode 27.3 binary: `remark`, `warning`, `error`.
        public var severity: String?

        /// Creates an `XcodeListNavigatorIssues` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, glob: String? = nil, pattern: String? = nil, severity: String? = nil) {
            self.scope = scope
            self.glob = glob
            self.pattern = pattern
            self.severity = severity
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case glob
            case pattern
            case severity
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(glob, forKey: .glob)
            try container.encodeIfPresent(pattern, forKey: .pattern)
            try container.encodeIfPresent(severity, forKey: .severity)
        }

        /// The structured result of `XcodeListNavigatorIssues`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `issues`.
            public var issues: [Issue]
            /// `message`.
            public var message: String?
            /// `totalFound`.
            public var totalFound: Int
            /// `truncated`: whether `issues` is a prefix of the matches.
            public var truncated: Bool

            /// An item of `issues`.
            public struct Issue: Sendable, Hashable, Decodable {
                /// `category`.
                public var category: String?
                /// `line`.
                public var line: Int?
                /// `message`.
                public var message: String
                /// `path`.
                public var path: String?
                /// `severity`.
                public var severity: XcodeMCPTools.IssueSeverity
                /// `vitality`.
                public var vitality: Vitality?

                /// Whether an issue is from the latest build (`fresh`) or an earlier one (`stale`); an open set.
                public struct Vitality: Sendable, Hashable, Decodable {
                    /// The value as sent.
                    public let rawValue: String

                    /// Creates a value the members below do not model.
                    public init(_ rawValue: String) {
                        self.rawValue = rawValue
                    }

                    /// Decodes the value from a JSON string.
                    public init(from decoder: any Decoder) throws {
                        self.rawValue = try decoder.singleValueContainer().decode(String.self)
                    }

                    /// `fresh`.
                    public static let fresh = Self("fresh")
                    /// `stale`.
                    public static let stale = Self("stale")
                }
            }
        }
    }

    /// `XcodeRefreshCodeIssuesInFile`: refreshes and returns the compiler diagnostics for one file.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeRefreshCodeIssuesInFile: XcodeMCPToolCall, Hashable {
        /// `XcodeRefreshCodeIssuesInFile`.
        public static let name: XcodeMCPToolName = .xcodeRefreshCodeIssuesInFile

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String

        /// Creates an `XcodeRefreshCodeIssuesInFile` call.
        public init(scope: XcodeMCPScope, filePath: String) {
            self.scope = scope
            self.filePath = filePath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
        }

        /// The structured result of `XcodeRefreshCodeIssuesInFile`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `content`: the diagnostics, as text.
            public var content: String
            /// `diagnosticsCount`.
            public var diagnosticsCount: Int
            /// `filePath`.
            public var filePath: String
            /// `success`.
            public var success: Bool
        }
    }

    /// `RunCodeSnippet`: compiles and runs a Swift snippet in the context of a source file and returns its output.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct RunCodeSnippet: XcodeMCPToolCall, Hashable {
        /// `RunCodeSnippet`.
        public static let name: XcodeMCPToolName = .runCodeSnippet

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `codeSnippet`: the Swift code to run.
        public var codeSnippet: String
        /// `purpose`: why the snippet runs, as shown to the user.
        public var purpose: String
        /// `sourceFilePath`: the file whose module and imports the snippet uses.
        public var sourceFilePath: String
        /// `timeout`: how long to wait; the unit is not documented.
        public var timeout: Int?

        /// Creates a `RunCodeSnippet` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, codeSnippet: String, purpose: String, sourceFilePath: String, timeout: Int? = nil) {
            self.scope = scope
            self.codeSnippet = codeSnippet
            self.purpose = purpose
            self.sourceFilePath = sourceFilePath
            self.timeout = timeout
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case codeSnippet
            case purpose
            case sourceFilePath
            case timeout
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(codeSnippet, forKey: .codeSnippet)
            try container.encode(purpose, forKey: .purpose)
            try container.encode(sourceFilePath, forKey: .sourceFilePath)
            try container.encodeIfPresent(timeout, forKey: .timeout)
        }

        /// The structured result of `RunCodeSnippet`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `error`.
            public var error: SnippetError?
            /// `executionResults`: the snippet's output.
            public var executionResults: String?

            /// `error`: why the snippet did not run.
            public struct SnippetError: Sendable, Hashable, Decodable {
                /// `detailsPath`.
                public var detailsPath: String?
                /// `message`.
                public var message: String
                /// `recoveryAdvice`.
                public var recoveryAdvice: String?
                /// `summary`.
                public var summary: String
            }
        }
    }

    /// `DocumentationSearch`: searches Apple's developer documentation.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct DocumentationSearch: XcodeMCPToolCall, Hashable {
        /// `DocumentationSearch`.
        public static let name: XcodeMCPToolName = .documentationSearch

        /// `frameworks`: limits the search to these frameworks.
        public var frameworks: [String]?
        /// `query`: the search text.
        public var query: String

        /// Creates a `DocumentationSearch` call; `nil` fields are omitted.
        public init(frameworks: [String]? = nil, query: String) {
            self.frameworks = frameworks
            self.query = query
        }

        private enum CodingKeys: String, CodingKey {
            case frameworks
            case query
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encodeIfPresent(frameworks, forKey: .frameworks)
            try container.encode(query, forKey: .query)
        }

        /// The structured result of `DocumentationSearch`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `documents`.
            public var documents: [Document]

            /// An item of `documents`.
            public struct Document: Sendable, Hashable, Decodable {
                /// `contents`.
                public var contents: String
                /// `kind`.
                public var kind: String
                /// `score`.
                public var score: Double
                /// `title`.
                public var title: String
                /// `uri`.
                public var uri: String
            }
        }
    }
}
