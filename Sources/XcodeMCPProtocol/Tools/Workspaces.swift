#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `XcodeListWindows`: the open Xcode windows and their tab identifiers, for ``XcodeMCPScope/tab(_:)``.
    ///
    /// Xcode with UI only; takes no arguments. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``). The result is free text, which this module does not parse.
    public struct XcodeListWindows: XcodeMCPToolCall, Hashable {
        /// `XcodeListWindows`.
        public static let name: XcodeMCPToolName = .xcodeListWindows

        /// Creates an `XcodeListWindows` call.
        public init() {}

        /// Encodes an empty arguments object.
        public func encode(to encoder: any Encoder) throws {
            _ = encoder.container(keyedBy: NoArgumentKeys.self)
        }

        /// The structured result of `XcodeListWindows`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `message`: a human-readable list of windows with their tab identifiers.
            public var message: String
        }
    }

    /// `XcodeListWorkspaces`: the workspaces headless Xcode has open, for ``XcodeMCPScope/workspace(_:)``.
    ///
    /// Headless Xcode only; takes no arguments. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``). The result is free text, which this module does not parse.
    public struct XcodeListWorkspaces: XcodeMCPToolCall, Hashable {
        /// `XcodeListWorkspaces`.
        public static let name: XcodeMCPToolName = .xcodeListWorkspaces

        /// Creates an `XcodeListWorkspaces` call.
        public init() {}

        /// Encodes an empty arguments object.
        public func encode(to encoder: any Encoder) throws {
            _ = encoder.container(keyedBy: NoArgumentKeys.self)
        }

        /// The structured result of `XcodeListWorkspaces`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `message`: a human-readable list of workspaces with their identifiers.
            public var message: String
        }
    }

    /// `XcodeOpenWorkspace`: opens a workspace or project in headless Xcode and returns the identifier
    /// for ``XcodeMCPScope/workspace(_:)``.
    ///
    /// Headless Xcode only. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeOpenWorkspace: XcodeMCPToolCall, Hashable {
        /// `XcodeOpenWorkspace`.
        public static let name: XcodeMCPToolName = .xcodeOpenWorkspace

        /// `path`: the `.xcodeproj` or `.xcworkspace` to open.
        public var path: String

        /// Creates an `XcodeOpenWorkspace` call.
        public init(path: String) {
            self.path = path
        }

        /// The structured result of `XcodeOpenWorkspace`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `workspaceIdentifier`: the identifier for ``XcodeMCPScope/workspace(_:)``.
            public var workspaceIdentifier: String
            /// `workspacePath`.
            public var workspacePath: String?
            /// `activeScheme`.
            public var activeScheme: String?
            /// `activeRunDestination`.
            public var activeRunDestination: String?
            /// `message`.
            public var message: String?
        }
    }

    /// `XcodeCloseWorkspace`: closes a workspace that headless Xcode has open.
    ///
    /// Headless Xcode only. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``). The tool
    /// takes a workspace identifier and no tab identifier, so this call takes the identifier directly
    /// instead of an ``XcodeMCPScope``.
    public struct XcodeCloseWorkspace: XcodeMCPToolCall, Hashable {
        /// `XcodeCloseWorkspace`.
        public static let name: XcodeMCPToolName = .xcodeCloseWorkspace

        /// `workspaceIdentifier`: from ``XcodeOpenWorkspace/Output/workspaceIdentifier``.
        public var workspaceIdentifier: String

        /// Creates an `XcodeCloseWorkspace` call.
        public init(workspaceIdentifier: String) {
            self.workspaceIdentifier = workspaceIdentifier
        }

        /// The structured result of `XcodeCloseWorkspace`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `message`.
            public var message: String
        }
    }
}
