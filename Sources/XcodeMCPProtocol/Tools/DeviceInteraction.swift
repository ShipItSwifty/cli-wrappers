#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `DeviceInteractionStartSession`: starts a device interaction session on a device.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct DeviceInteractionStartSession: XcodeMCPToolCall, Hashable {
        /// `DeviceInteractionStartSession`.
        public static let name: XcodeMCPToolName = .deviceInteractionStartSession

        /// `deviceIdentifier`.
        public var deviceIdentifier: String
        /// `sessionIdentifier`.
        public var sessionIdentifier: String

        /// Creates a `DeviceInteractionStartSession` call.
        public init(deviceIdentifier: String, sessionIdentifier: String) {
            self.deviceIdentifier = deviceIdentifier
            self.sessionIdentifier = sessionIdentifier
        }

        private enum CodingKeys: String, CodingKey {
            case deviceIdentifier
            case sessionIdentifier
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(deviceIdentifier, forKey: .deviceIdentifier)
            try container.encode(sessionIdentifier, forKey: .sessionIdentifier)
        }

        /// The structured result of `DeviceInteractionStartSession`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `deviceUUID`.
            public var deviceUUID: String
            /// `interactionSessionKey`: identifies the session for the other `DeviceInteraction` tools.
            public var interactionSessionKey: String
            /// `skillToTrigger`.
            public var skillToTrigger: String
            /// `summary`.
            public var summary: String
        }
    }

    /// `DeviceInteractionStartWorkspaceSession`: starts a device interaction session from a workspace.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct DeviceInteractionStartWorkspaceSession: XcodeMCPToolCall, Hashable {
        /// `DeviceInteractionStartWorkspaceSession`.
        public static let name: XcodeMCPToolName = .deviceInteractionStartWorkspaceSession

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `sessionIdentifier`.
        public var sessionIdentifier: String
        /// `deviceIdentifier`.
        public var deviceIdentifier: String?

        /// Creates a `DeviceInteractionStartWorkspaceSession` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, sessionIdentifier: String, deviceIdentifier: String? = nil) {
            self.scope = scope
            self.sessionIdentifier = sessionIdentifier
            self.deviceIdentifier = deviceIdentifier
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case sessionIdentifier
            case deviceIdentifier
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(sessionIdentifier, forKey: .sessionIdentifier)
            try container.encodeIfPresent(deviceIdentifier, forKey: .deviceIdentifier)
        }

        /// The structured result of `DeviceInteractionStartWorkspaceSession`.
        public typealias Output = XcodeMCPTools.DeviceInteractionStartSession.Output
    }

    /// `DeviceInteractionInstallAndRun`: installs and runs the app in a device interaction session.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct DeviceInteractionInstallAndRun: XcodeMCPToolCall, Hashable {
        /// `DeviceInteractionInstallAndRun`.
        public static let name: XcodeMCPToolName = .deviceInteractionInstallAndRun

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `interactionSessionKey`: from ``DeviceInteractionStartSession/Output/interactionSessionKey``.
        public var interactionSessionKey: String
        /// `commandLineArguments`.
        public var commandLineArguments: [String]?
        /// `environmentVariables`.
        public var environmentVariables: [String: String]?

        /// Creates a `DeviceInteractionInstallAndRun` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            interactionSessionKey: String,
            commandLineArguments: [String]? = nil,
            environmentVariables: [String: String]? = nil
        ) {
            self.scope = scope
            self.interactionSessionKey = interactionSessionKey
            self.commandLineArguments = commandLineArguments
            self.environmentVariables = environmentVariables
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case interactionSessionKey
            case commandLineArguments
            case environmentVariables
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(interactionSessionKey, forKey: .interactionSessionKey)
            try container.encodeIfPresent(commandLineArguments, forKey: .commandLineArguments)
            try container.encodeIfPresent(environmentVariables, forKey: .environmentVariables)
        }

        /// The structured result of `DeviceInteractionInstallAndRun`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `userMessage`.
            public var userMessage: String
        }
    }

    /// `DeviceInteractionSynthesize`: synthesizes device events (tap, swipe, type, and so on) in a device interaction session.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct DeviceInteractionSynthesize: XcodeMCPToolCall, Hashable {
        /// `DeviceInteractionSynthesize`.
        public static let name: XcodeMCPToolName = .deviceInteractionSynthesize

        /// `interactSessionKey`: from ``DeviceInteractionStartSession/Output/interactionSessionKey``. This tool names the key `interactSessionKey`.
        public var interactSessionKey: String
        /// `activationBundleId`: the app to bring to the front first.
        public var activationBundleID: String?
        /// `interactionCommand`: the events to synthesize, as text.
        public var interactionCommand: String?

        /// Creates a `DeviceInteractionSynthesize` call; `nil` fields are omitted.
        public init(interactSessionKey: String, activationBundleID: String? = nil, interactionCommand: String? = nil) {
            self.interactSessionKey = interactSessionKey
            self.activationBundleID = activationBundleID
            self.interactionCommand = interactionCommand
        }

        private enum CodingKeys: String, CodingKey {
            case interactSessionKey
            case activationBundleID = "activationBundleId"
            case interactionCommand
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(interactSessionKey, forKey: .interactSessionKey)
            try container.encodeIfPresent(activationBundleID, forKey: .activationBundleID)
            try container.encodeIfPresent(interactionCommand, forKey: .interactionCommand)
        }

        /// The structured result of `DeviceInteractionSynthesize`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `applicationState`.
            public var applicationState: String
            /// `hierarchyPath`: the view hierarchy after the events.
            public var hierarchyPath: String
            /// `logsPath`.
            public var logsPath: String
            /// `screenshotPath`: a screenshot taken after the events.
            public var screenshotPath: String
            /// `thumbnailScreenshotPath`.
            public var thumbnailScreenshotPath: String
        }
    }

    /// `DeviceInteractionEndSession`: ends a device interaction session.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct DeviceInteractionEndSession: XcodeMCPToolCall, Hashable {
        /// `DeviceInteractionEndSession`.
        public static let name: XcodeMCPToolName = .deviceInteractionEndSession

        /// `interactionSessionKey`: from ``DeviceInteractionStartSession/Output/interactionSessionKey``.
        public var interactionSessionKey: String

        /// Creates a `DeviceInteractionEndSession` call.
        public init(interactionSessionKey: String) {
            self.interactionSessionKey = interactionSessionKey
        }

        private enum CodingKeys: String, CodingKey {
            case interactionSessionKey
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(interactionSessionKey, forKey: .interactionSessionKey)
        }

        /// The structured result of `DeviceInteractionEndSession`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `userMessage`.
            public var userMessage: String
        }
    }
}
