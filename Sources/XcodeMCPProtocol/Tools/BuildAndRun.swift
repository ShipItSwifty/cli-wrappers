#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `BuildProject`: builds the active scheme and reports the result and its errors.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct BuildProject: XcodeMCPToolCall, Hashable {
        /// `BuildProject`.
        public static let name: XcodeMCPToolName = .buildProject

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `buildForTesting`: build for testing instead of running.
        public var buildForTesting: Bool?

        /// Creates a `BuildProject` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, buildForTesting: Bool? = nil) {
            self.scope = scope
            self.buildForTesting = buildForTesting
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case buildForTesting
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(buildForTesting, forKey: .buildForTesting)
        }

        /// The structured result of `BuildProject`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `buildResult`.
            public var buildResult: XcodeMCPTools.BuildResult
            /// `elapsedTime`: the build time.
            public var elapsedTime: Double?
            /// `errors`.
            public var errors: [XcodeMCPTools.BuildError]
            /// `fullLogPath`: a file with the full build log.
            public var fullLogPath: String
        }
    }

    /// `GetBuildLog`: reads the current or most recent build log, filtered by severity, message pattern, or file glob.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetBuildLog: XcodeMCPToolCall, Hashable {
        /// `GetBuildLog`.
        public static let name: XcodeMCPToolName = .getBuildLog

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `glob`: a glob the issue path must match.
        public var glob: String?
        /// `pattern`: a pattern the issue message must match.
        public var pattern: String?
        /// `severity`: the lowest severity to include.
        public var severity: Severity?

        /// Creates a `GetBuildLog` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, glob: String? = nil, pattern: String? = nil, severity: Severity? = nil) {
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

        /// A severity for ``GetBuildLog/severity``.
        public enum Severity: String, Sendable, Hashable, Codable, CaseIterable {
            /// `remark`.
            case remark
            /// `warning`.
            case warning
            /// `error`.
            case error
        }

        /// The structured result of `GetBuildLog`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `buildIsRunning`: whether a build is still running.
            public var buildIsRunning: Bool
            /// `buildLogEntries`.
            public var buildLogEntries: [Entry]
            /// `buildResult`.
            public var buildResult: XcodeMCPTools.BuildResult
            /// `fullLogPath`: a file with the full build log.
            public var fullLogPath: String
            /// `message`.
            public var message: String?
            /// `totalFound`.
            public var totalFound: Int
            /// `truncated`: whether `buildLogEntries` is a prefix of the matches.
            public var truncated: Bool

            /// An item of `buildLogEntries`.
            public struct Entry: Sendable, Hashable, Decodable {
                /// `buildTask`.
                public var buildTask: String?
                /// `emittedIssues`.
                public var emittedIssues: [Issue]

                /// An item of `emittedIssues`.
                public struct Issue: Sendable, Hashable, Decodable {
                    /// `line`.
                    public var line: Int?
                    /// `message`.
                    public var message: String
                    /// `path`.
                    public var path: String?
                    /// `severity`.
                    public var severity: XcodeMCPTools.IssueSeverity
                }
            }
        }
    }

    /// `RunProject`: builds and runs the active scheme on the active run destination.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct RunProject: XcodeMCPToolCall, Hashable {
        /// `RunProject`.
        public static let name: XcodeMCPToolName = .runProject

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `attachDebugger`: attach the debugger to the launched process.
        public var attachDebugger: Bool?

        /// Creates a `RunProject` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, attachDebugger: Bool? = nil) {
            self.scope = scope
            self.attachDebugger = attachDebugger
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case attachDebugger
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(attachDebugger, forKey: .attachDebugger)
        }

        /// The structured result of `RunProject`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `buildErrors`.
            public var buildErrors: [XcodeMCPTools.BuildError]
            /// `elapsedTime`.
            public var elapsedTime: Double?
            /// `fullLogPath`: a file with the full build log.
            public var fullLogPath: String
            /// `launchSessionReference`: identifies the launch for ``GetConsoleOutput``.
            public var launchSessionReference: String?
            /// `processIdentifier`.
            public var processIdentifier: Int?
            /// `runResult`.
            public var runResult: XcodeMCPTools.RunResult
        }
    }

    /// `StopProject`: stops the app that ``RunProject`` launched.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct StopProject: XcodeMCPToolCall, Hashable {
        /// `StopProject`.
        public static let name: XcodeMCPToolName = .stopProject

        /// The workspace.
        public var scope: XcodeMCPScope

        /// Creates a `StopProject` call.
        public init(scope: XcodeMCPScope) {
            self.scope = scope
        }

        /// Encodes the scope key.
        public func encode(to encoder: any Encoder) throws {
            try scope.encode(to: encoder)
        }

        /// The structured result of `StopProject`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `processIdentifier`.
            public var processIdentifier: Int?
            /// `stopResult`: the outcome, as sent.
            public var stopResult: String
        }
    }

    /// `GetConsoleOutput`: reads the console output of a launched app: its standard output and unified log.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetConsoleOutput: XcodeMCPToolCall, Hashable {
        /// `GetConsoleOutput`.
        public static let name: XcodeMCPToolName = .getConsoleOutput

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `contextLines`: units of context around each match.
        public var contextLines: Int?
        /// `includeMetadata`: include each unified log entry's metadata.
        public var includeMetadata: Bool?
        /// `launchSessionReference`: from ``RunProject/Output/launchSessionReference``; the latest launch when `nil`.
        public var launchSessionReference: String?
        /// `oslogSeverity`: unified log severities to include. Values seen in the Xcode 27.3 binary: `error`, `fault`, `info`, `debug`, `default`.
        public var oslogSeverity: [String]?
        /// `outputType`.
        public var outputType: OutputType?
        /// `pattern`: a pattern the output must match.
        public var pattern: String?
        /// `tailLimit`: the most recent units to return.
        public var tailLimit: Int?

        /// Creates a `GetConsoleOutput` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            contextLines: Int? = nil,
            includeMetadata: Bool? = nil,
            launchSessionReference: String? = nil,
            oslogSeverity: [String]? = nil,
            outputType: OutputType? = nil,
            pattern: String? = nil,
            tailLimit: Int? = nil
        ) {
            self.scope = scope
            self.contextLines = contextLines
            self.includeMetadata = includeMetadata
            self.launchSessionReference = launchSessionReference
            self.oslogSeverity = oslogSeverity
            self.outputType = outputType
            self.pattern = pattern
            self.tailLimit = tailLimit
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case contextLines
            case includeMetadata
            case launchSessionReference
            case oslogSeverity
            case outputType
            case pattern
            case tailLimit
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(contextLines, forKey: .contextLines)
            try container.encodeIfPresent(includeMetadata, forKey: .includeMetadata)
            try container.encodeIfPresent(launchSessionReference, forKey: .launchSessionReference)
            try container.encodeIfPresent(oslogSeverity, forKey: .oslogSeverity)
            try container.encodeIfPresent(outputType, forKey: .outputType)
            try container.encodeIfPresent(pattern, forKey: .pattern)
            try container.encodeIfPresent(tailLimit, forKey: .tailLimit)
        }

        /// Which output ``GetConsoleOutput/outputType`` reads.
        public enum OutputType: String, Sendable, Hashable, Codable, CaseIterable {
            /// `stdio`.
            case stdio
            /// `oslog`.
            case oslog
            /// `all`.
            case all
        }

        /// The structured result of `GetConsoleOutput`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `launchSessionInfo`.
            public var launchSessionInfo: String
            /// `totalCount`.
            public var totalCount: Int
            /// `truncated`.
            public var truncated: Bool
            /// `units`.
            public var units: [Unit]

            /// An item of `units`.
            public struct Unit: Sendable, Hashable, Decodable {
                /// `content`.
                public var content: String
                /// `kind`.
                public var kind: String
                /// `metadata`.
                public var metadata: Metadata?
                /// `severity`.
                public var severity: String?
                /// `timestamp`.
                public var timestamp: Double

                /// `metadata`.
                public struct Metadata: Sendable, Hashable, Decodable {
                    /// `category`.
                    public var category: String?
                    /// `format`.
                    public var format: String?
                    /// `library`.
                    public var library: String?
                    /// `messageType`.
                    public var messageType: String?
                    /// `pid`.
                    public var pid: Int
                    /// `processName`.
                    public var processName: String?
                    /// `senderFunctionName`.
                    public var senderFunctionName: String?
                    /// `senderImagePath`.
                    public var senderImagePath: String?
                    /// `senderImageUUID`.
                    public var senderImageUUID: String?
                    /// `senderSourceLine`.
                    public var senderSourceLine: Int?
                    /// `senderSourcePath`.
                    public var senderSourcePath: String?
                    /// `sessionUUID`.
                    public var sessionUUID: String?
                    /// `subsystem`.
                    public var subsystem: String?
                    /// `tid`.
                    public var tid: Int
                    /// `timestamp`.
                    public var timestamp: String?
                }
            }
        }
    }

    /// `InvokeDebuggerCommand`: runs an LLDB command in the active debug session.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct InvokeDebuggerCommand: XcodeMCPToolCall, Hashable {
        /// `InvokeDebuggerCommand`.
        public static let name: XcodeMCPToolName = .invokeDebuggerCommand

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `command`: the LLDB command line.
        public var command: String
        /// `timeout`: how long to wait for output; the unit is not documented.
        public var timeout: Int?

        /// Creates an `InvokeDebuggerCommand` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, command: String, timeout: Int? = nil) {
            self.scope = scope
            self.command = command
            self.timeout = timeout
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case command
            case timeout
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(command, forKey: .command)
            try container.encodeIfPresent(timeout, forKey: .timeout)
        }

        /// The structured result of `InvokeDebuggerCommand`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `debugSessionActive`.
            public var debugSessionActive: Bool
            /// `isWaitingForMore`: whether the command is still producing output.
            public var isWaitingForMore: Bool
            /// `output`.
            public var output: String
            /// `processIdentifier`.
            public var processIdentifier: Int?
        }
    }
}
