#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `XcodeRead`: reads a file in the workspace, optionally a range of lines.
    ///
    /// Probably Xcode with UI only. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeRead: XcodeMCPToolCall, Hashable {
        /// `XcodeRead`.
        public static let name: XcodeMCPToolName = .xcodeRead

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `limit`: the most lines to read.
        public var limit: Int?
        /// `offset`: the first line to read.
        public var offset: Int?

        /// Creates an `XcodeRead` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, filePath: String, limit: Int? = nil, offset: Int? = nil) {
            self.scope = scope
            self.filePath = filePath
            self.limit = limit
            self.offset = offset
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case limit
            case offset
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encodeIfPresent(limit, forKey: .limit)
            try container.encodeIfPresent(offset, forKey: .offset)
        }

        /// The structured result of `XcodeRead`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `content`.
            public var content: String
            /// `filePath`.
            public var filePath: String
            /// `fileSize`.
            public var fileSize: Int
            /// `linesRead`.
            public var linesRead: Int
            /// `message`.
            public var message: String?
            /// `startLine`.
            public var startLine: Int
            /// `totalLines`.
            public var totalLines: Int
        }
    }

    /// `XcodeWrite`: writes a file in the workspace, replacing its content.
    ///
    /// Probably Xcode with UI only. **Mutating**. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeWrite: XcodeMCPToolCall, Hashable {
        /// `XcodeWrite`.
        public static let name: XcodeMCPToolName = .xcodeWrite

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `content`.
        public var content: String
        /// `filePath`.
        public var filePath: String

        /// Creates an `XcodeWrite` call.
        public init(scope: XcodeMCPScope, content: String, filePath: String) {
            self.scope = scope
            self.content = content
            self.filePath = filePath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case content
            case filePath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(content, forKey: .content)
            try container.encode(filePath, forKey: .filePath)
        }

        /// The structured result of `XcodeWrite`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `absolutePath`.
            public var absolutePath: String?
            /// `bytesWritten`.
            public var bytesWritten: Int
            /// `filePath`.
            public var filePath: String
            /// `linesWritten`.
            public var linesWritten: Int
            /// `message`.
            public var message: String
            /// `success`.
            public var success: Bool
            /// `wasExistingFile`.
            public var wasExistingFile: Bool
        }
    }

    /// `XcodeUpdate`: replaces text in a file in the workspace.
    ///
    /// Probably Xcode with UI only. **Mutating**. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeUpdate: XcodeMCPToolCall, Hashable {
        /// `XcodeUpdate`.
        public static let name: XcodeMCPToolName = .xcodeUpdate

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `newString`.
        public var newString: String
        /// `oldString`.
        public var oldString: String
        /// `replaceAll`: replace every occurrence of `oldString` instead of exactly one.
        public var replaceAll: Bool?

        /// Creates an `XcodeUpdate` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, filePath: String, newString: String, oldString: String, replaceAll: Bool? = nil) {
            self.scope = scope
            self.filePath = filePath
            self.newString = newString
            self.oldString = oldString
            self.replaceAll = replaceAll
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case newString
            case oldString
            case replaceAll
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encode(newString, forKey: .newString)
            try container.encode(oldString, forKey: .oldString)
            try container.encodeIfPresent(replaceAll, forKey: .replaceAll)
        }

        /// The structured result of `XcodeUpdate`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `editsApplied`.
            public var editsApplied: Int
            /// `filePath`.
            public var filePath: String
            /// `message`.
            public var message: String?
            /// `modifiedContentLength`.
            public var modifiedContentLength: Int
            /// `originalContentLength`.
            public var originalContentLength: Int
            /// `success`.
            public var success: Bool
        }
    }

    /// `XcodeRM`: removes a file or group from the project, optionally deleting it from disk.
    ///
    /// Xcode with UI and headless. **Mutating**. **Verified** against the Xcode 27.3 `tools/list` capture.
    public struct XcodeRM: XcodeMCPToolCall, Hashable {
        /// `XcodeRM`.
        public static let name: XcodeMCPToolName = .xcodeRM

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `path`.
        public var path: String
        /// `deleteFiles`: also delete the files from disk.
        public var deleteFiles: Bool?
        /// `recursive`.
        public var recursive: Bool?

        /// Creates an `XcodeRM` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, path: String, deleteFiles: Bool? = nil, recursive: Bool? = nil) {
            self.scope = scope
            self.path = path
            self.deleteFiles = deleteFiles
            self.recursive = recursive
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case path
            case deleteFiles
            case recursive
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(path, forKey: .path)
            try container.encodeIfPresent(deleteFiles, forKey: .deleteFiles)
            try container.encodeIfPresent(recursive, forKey: .recursive)
        }

        /// The structured result of `XcodeRM`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `message`.
            public var message: String
            /// `removedPath`.
            public var removedPath: String
            /// `success`.
            public var success: Bool
        }
    }

    /// `XcodeMV`: moves or copies a file in the project.
    ///
    /// Probably Xcode with UI only. **Mutating**. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeMV: XcodeMCPToolCall, Hashable {
        /// `XcodeMV`.
        public static let name: XcodeMCPToolName = .xcodeMV

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `destinationPath`.
        public var destinationPath: String
        /// `sourcePath`.
        public var sourcePath: String
        /// `operation`.
        public var operation: Operation?
        /// `overwriteExisting`.
        public var overwriteExisting: Bool?

        /// Creates an `XcodeMV` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            destinationPath: String,
            sourcePath: String,
            operation: Operation? = nil,
            overwriteExisting: Bool? = nil
        ) {
            self.scope = scope
            self.destinationPath = destinationPath
            self.sourcePath = sourcePath
            self.operation = operation
            self.overwriteExisting = overwriteExisting
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case destinationPath
            case sourcePath
            case operation
            case overwriteExisting
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(destinationPath, forKey: .destinationPath)
            try container.encode(sourcePath, forKey: .sourcePath)
            try container.encodeIfPresent(operation, forKey: .operation)
            try container.encodeIfPresent(overwriteExisting, forKey: .overwriteExisting)
        }

        /// Whether ``XcodeMV`` moves or copies.
        public enum Operation: String, Sendable, Hashable, Codable, CaseIterable {
            /// `move`.
            case move
            /// `copy`.
            case copy
        }

        /// The structured result of `XcodeMV`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `destinationFinalPath`.
            public var destinationFinalPath: String?
            /// `message`.
            public var message: String
            /// `operation`.
            public var operation: String
            /// `sourceOriginalPath`.
            public var sourceOriginalPath: String?
            /// `success`.
            public var success: Bool
        }
    }

    /// `XcodeMakeDir`: creates a folder or group in the project.
    ///
    /// Probably Xcode with UI only. **Mutating**. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeMakeDir: XcodeMCPToolCall, Hashable {
        /// `XcodeMakeDir`.
        public static let name: XcodeMCPToolName = .xcodeMakeDir

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `directoryPath`.
        public var directoryPath: String
        /// `directoryKind`: what to create. Values seen in the Xcode 27.3 binary: `folder`, `group`.
        public var directoryKind: String?

        /// Creates an `XcodeMakeDir` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, directoryPath: String, directoryKind: String? = nil) {
            self.scope = scope
            self.directoryPath = directoryPath
            self.directoryKind = directoryKind
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case directoryPath
            case directoryKind
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(directoryPath, forKey: .directoryPath)
            try container.encodeIfPresent(directoryKind, forKey: .directoryKind)
        }

        /// The structured result of `XcodeMakeDir`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `createdPath`.
            public var createdPath: String?
            /// `message`.
            public var message: String
            /// `success`.
            public var success: Bool
        }
    }

    /// `XcodeLS`: lists a directory or group in the project.
    ///
    /// Probably Xcode with UI only. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeLS: XcodeMCPToolCall, Hashable {
        /// `XcodeLS`.
        public static let name: XcodeMCPToolName = .xcodeLS

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `path`.
        public var path: String
        /// `ignore`: glob patterns to leave out.
        public var ignore: [String]?
        /// `recursive`.
        public var recursive: Bool?

        /// Creates an `XcodeLS` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, path: String, ignore: [String]? = nil, recursive: Bool? = nil) {
            self.scope = scope
            self.path = path
            self.ignore = ignore
            self.recursive = recursive
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case path
            case ignore
            case recursive
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(path, forKey: .path)
            try container.encodeIfPresent(ignore, forKey: .ignore)
            try container.encodeIfPresent(recursive, forKey: .recursive)
        }

        /// The structured result of `XcodeLS`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `items`.
            public var items: [String]
            /// `message`.
            public var message: String?
            /// `packageDependencies`.
            public var packageDependencies: [String]?
            /// `path`.
            public var path: String
        }
    }

    /// `XcodeGlob`: finds files in the project by glob pattern.
    ///
    /// Probably Xcode with UI only. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeGlob: XcodeMCPToolCall, Hashable {
        /// `XcodeGlob`.
        public static let name: XcodeMCPToolName = .xcodeGlob

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `path`.
        public var path: String?
        /// `pattern`.
        public var pattern: String?

        /// Creates an `XcodeGlob` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, path: String? = nil, pattern: String? = nil) {
            self.scope = scope
            self.path = path
            self.pattern = pattern
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case path
            case pattern
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(path, forKey: .path)
            try container.encodeIfPresent(pattern, forKey: .pattern)
        }

        /// The structured result of `XcodeGlob`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `matches`.
            public var matches: [String]
            /// `message`.
            public var message: String?
            /// `packageDependencies`.
            public var packageDependencies: [String]?
            /// `pattern`.
            public var pattern: String
            /// `searchPath`.
            public var searchPath: String
            /// `totalFound`.
            public var totalFound: Int
            /// `truncated`.
            public var truncated: Bool
        }
    }

    /// `XcodeGrep`: searches file contents in the project.
    ///
    /// Probably Xcode with UI only. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeGrep: XcodeMCPToolCall, Hashable {
        /// `XcodeGrep`.
        public static let name: XcodeMCPToolName = .xcodeGrep

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `pattern`.
        public var pattern: String
        /// `glob`.
        public var glob: String?
        /// `headLimit`: the most results to return.
        public var headLimit: Int?
        /// `ignoreCase`.
        public var ignoreCase: Bool?
        /// `linesAfter`.
        public var linesAfter: Int?
        /// `linesBefore`.
        public var linesBefore: Int?
        /// `linesContext`.
        public var linesContext: Int?
        /// `multiline`.
        public var multiline: Bool?
        /// `outputMode`.
        public var outputMode: OutputMode?
        /// `path`.
        public var path: String?
        /// `showLineNumbers`.
        public var showLineNumbers: Bool?
        /// `type`: a file type to search, as the tool names it.
        public var type: String?

        /// Creates an `XcodeGrep` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            pattern: String,
            glob: String? = nil,
            headLimit: Int? = nil,
            ignoreCase: Bool? = nil,
            linesAfter: Int? = nil,
            linesBefore: Int? = nil,
            linesContext: Int? = nil,
            multiline: Bool? = nil,
            outputMode: OutputMode? = nil,
            path: String? = nil,
            showLineNumbers: Bool? = nil,
            type: String? = nil
        ) {
            self.scope = scope
            self.pattern = pattern
            self.glob = glob
            self.headLimit = headLimit
            self.ignoreCase = ignoreCase
            self.linesAfter = linesAfter
            self.linesBefore = linesBefore
            self.linesContext = linesContext
            self.multiline = multiline
            self.outputMode = outputMode
            self.path = path
            self.showLineNumbers = showLineNumbers
            self.type = type
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case pattern
            case glob
            case headLimit
            case ignoreCase
            case linesAfter
            case linesBefore
            case linesContext
            case multiline
            case outputMode
            case path
            case showLineNumbers
            case type
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(pattern, forKey: .pattern)
            try container.encodeIfPresent(glob, forKey: .glob)
            try container.encodeIfPresent(headLimit, forKey: .headLimit)
            try container.encodeIfPresent(ignoreCase, forKey: .ignoreCase)
            try container.encodeIfPresent(linesAfter, forKey: .linesAfter)
            try container.encodeIfPresent(linesBefore, forKey: .linesBefore)
            try container.encodeIfPresent(linesContext, forKey: .linesContext)
            try container.encodeIfPresent(multiline, forKey: .multiline)
            try container.encodeIfPresent(outputMode, forKey: .outputMode)
            try container.encodeIfPresent(path, forKey: .path)
            try container.encodeIfPresent(showLineNumbers, forKey: .showLineNumbers)
            try container.encodeIfPresent(type, forKey: .type)
        }

        /// What ``XcodeGrep`` returns for each match.
        public enum OutputMode: String, Sendable, Hashable, Codable, CaseIterable {
            /// `content`.
            case content
            /// `filesWithMatches`.
            case filesWithMatches
            /// `count`.
            case count
        }

        /// The structured result of `XcodeGrep`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `matchCount`.
            public var matchCount: Int
            /// `message`.
            public var message: String?
            /// `packageDependencies`.
            public var packageDependencies: [String]?
            /// `pattern`.
            public var pattern: String
            /// `results`.
            public var results: [String]
            /// `searchPath`.
            public var searchPath: String
            /// `truncated`.
            public var truncated: Bool
        }
    }

    /// `XcodeGetCurrentFile`: reads the file open in the active editor and its selection.
    ///
    /// Probably Xcode with UI only. **Unverified:** not present in the Xcode 27.3 `tools/list` capture; schema unverified.
    public struct XcodeGetCurrentFile: XcodeMCPToolCall, Hashable {
        /// `XcodeGetCurrentFile`.
        public static let name: XcodeMCPToolName = .xcodeGetCurrentFile

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `includeContent`.
        public var includeContent: Bool?
        /// `includeSelection`.
        public var includeSelection: Bool?
        /// `limit`.
        public var limit: Int?
        /// `offset`.
        public var offset: Int?

        /// Creates an `XcodeGetCurrentFile` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            includeContent: Bool? = nil,
            includeSelection: Bool? = nil,
            limit: Int? = nil,
            offset: Int? = nil
        ) {
            self.scope = scope
            self.includeContent = includeContent
            self.includeSelection = includeSelection
            self.limit = limit
            self.offset = offset
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case includeContent
            case includeSelection
            case limit
            case offset
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(includeContent, forKey: .includeContent)
            try container.encodeIfPresent(includeSelection, forKey: .includeSelection)
            try container.encodeIfPresent(limit, forKey: .limit)
            try container.encodeIfPresent(offset, forKey: .offset)
        }

        /// The structured result of `XcodeGetCurrentFile`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `content`.
            public var content: String?
            /// `filePath`.
            public var filePath: String?
            /// `isEditable`.
            public var isEditable: Bool
            /// `linesRead`.
            public var linesRead: Int?
            /// `selection`.
            public var selection: Selection?
            /// `startLine`.
            public var startLine: Int?
            /// `totalLines`.
            public var totalLines: Int?

            /// `selection`: the selected text and its ranges.
            public struct Selection: Sendable, Hashable, Decodable {
                /// `characterRange`: the selection's character range, as sent.
                public var characterRange: MCPJSONValue
                /// `lineRange`: the selection's line range, as sent.
                public var lineRange: MCPJSONValue
                /// `text`.
                public var text: String
            }
        }
    }
}
