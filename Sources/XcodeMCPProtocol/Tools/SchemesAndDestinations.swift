#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `XcodeListSchemes`: the workspace's schemes and which one is active.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeListSchemes: XcodeMCPToolCall, Hashable {
        /// `XcodeListSchemes`.
        public static let name: XcodeMCPToolName = .xcodeListSchemes

        /// The workspace.
        public var scope: XcodeMCPScope

        /// Creates an `XcodeListSchemes` call.
        public init(scope: XcodeMCPScope) {
            self.scope = scope
        }

        /// Encodes the scope key.
        public func encode(to encoder: any Encoder) throws {
            try scope.encode(to: encoder)
        }

        /// The structured result of `XcodeListSchemes`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `schemes`.
            public var schemes: [Scheme]
            /// `activeSchemeName`.
            public var activeSchemeName: String?
            /// `totalSchemes`.
            public var totalSchemes: Int
            /// `truncated`: whether `schemes` is a prefix of the full list.
            public var truncated: Bool
            /// `fullSchemeListPath`: a file with the full list.
            public var fullSchemeListPath: String
            /// `message`.
            public var message: String?

            /// An item of `schemes`.
            public struct Scheme: Sendable, Hashable, Decodable {
                /// `name`.
                public var name: String
                /// `disambiguatedName`: the name to pass to ``XcodeSwitchScheme``.
                public var disambiguatedName: String
                /// `isActive`.
                public var isActive: Bool
                /// `isShared`.
                public var isShared: Bool
                /// `containerName`.
                public var containerName: String?
            }
        }
    }

    /// `XcodeSwitchScheme`: makes a scheme active.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeSwitchScheme: XcodeMCPToolCall, Hashable {
        /// `XcodeSwitchScheme`.
        public static let name: XcodeMCPToolName = .xcodeSwitchScheme

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `schemeName`.
        public var schemeName: String

        /// Creates an `XcodeSwitchScheme` call.
        public init(scope: XcodeMCPScope, schemeName: String) {
            self.scope = scope
            self.schemeName = schemeName
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier, schemeName
        }

        /// Encodes the scope key and `schemeName`.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(schemeName, forKey: .schemeName)
        }

        /// The structured result of `XcodeSwitchScheme`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `activeSchemeName`.
            public var activeSchemeName: String
            /// `activeDestinationDisplayTitle`.
            public var activeDestinationDisplayTitle: String?
            /// `activeTestPlanName`.
            public var activeTestPlanName: String?
            /// `message`.
            public var message: String
        }
    }

    /// `XcodeListRunDestinations`: the run destinations of the active scheme.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeListRunDestinations: XcodeMCPToolCall, Hashable {
        /// `XcodeListRunDestinations`.
        public static let name: XcodeMCPToolName = .xcodeListRunDestinations

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `includeIncompatible`: whether to list destinations the scheme cannot run on.
        public var includeIncompatible: Bool?

        /// Creates an `XcodeListRunDestinations` call; `includeIncompatible` is omitted when `nil`.
        public init(scope: XcodeMCPScope, includeIncompatible: Bool? = nil) {
            self.scope = scope
            self.includeIncompatible = includeIncompatible
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier, includeIncompatible
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(includeIncompatible, forKey: .includeIncompatible)
        }

        /// The structured result of `XcodeListRunDestinations`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `destinations`.
            public var destinations: [Destination]
            /// `groups`.
            public var groups: [Group]
            /// `activeDestinationDisplayTitle`.
            public var activeDestinationDisplayTitle: String?
            /// `activeSchemeName`.
            public var activeSchemeName: String?
            /// `totalDestinations`.
            public var totalDestinations: Int
            /// `truncated`: whether `destinations` is a prefix of the full list.
            public var truncated: Bool
            /// `fullRunDestinationListPath`: a file with the full list.
            public var fullRunDestinationListPath: String
            /// `message`.
            public var message: String?

            /// An item of `destinations`.
            public struct Destination: Sendable, Hashable, Decodable {
                /// `displayTitle`: the title to pass to ``XcodeSwitchRunDestination``.
                public var displayTitle: String
                /// `group`: the name of the destination's group.
                public var group: String
                /// `isActive`.
                public var isActive: Bool
                /// `isEligible`.
                public var isEligible: Bool
                /// `ineligibilityMessage`.
                public var ineligibilityMessage: String?
                /// `platformIdentifier`.
                public var platformIdentifier: String?
                /// `osVersion`.
                public var osVersion: String?
                /// `architecture`.
                public var architecture: String?
                /// `sdkDisplayName`.
                public var sdkDisplayName: String?
                /// `isSimulator`.
                public var isSimulator: Bool
                /// `isGenericDevice`.
                public var isGenericDevice: Bool
            }

            /// An item of `groups`.
            public struct Group: Sendable, Hashable, Decodable {
                /// `name`.
                public var name: String
                /// `count`.
                public var count: Int
            }
        }
    }

    /// `XcodeSwitchRunDestination`: makes a run destination active.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeSwitchRunDestination: XcodeMCPToolCall, Hashable {
        /// `XcodeSwitchRunDestination`.
        public static let name: XcodeMCPToolName = .xcodeSwitchRunDestination

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `displayTitle`: from ``XcodeListRunDestinations/Output/Destination/displayTitle``.
        public var displayTitle: String

        /// Creates an `XcodeSwitchRunDestination` call.
        public init(scope: XcodeMCPScope, displayTitle: String) {
            self.scope = scope
            self.displayTitle = displayTitle
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier, displayTitle
        }

        /// Encodes the scope key and `displayTitle`.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(displayTitle, forKey: .displayTitle)
        }

        /// The structured result of `XcodeSwitchRunDestination`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `activeDestinationDisplayTitle`.
            public var activeDestinationDisplayTitle: String
            /// `activeSchemeName`.
            public var activeSchemeName: String
            /// `message`.
            public var message: String
        }
    }

    /// `XcodeListTargets`: the workspace's targets.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeListTargets: XcodeMCPToolCall, Hashable {
        /// `XcodeListTargets`.
        public static let name: XcodeMCPToolName = .xcodeListTargets

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `projectPath`: limits the list to one project of the workspace.
        public var projectPath: String?
        /// `productTypeFilter`: limits the list to these product types.
        public var productTypeFilter: [String]?

        /// Creates an `XcodeListTargets` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, projectPath: String? = nil, productTypeFilter: [String]? = nil) {
            self.scope = scope
            self.projectPath = projectPath
            self.productTypeFilter = productTypeFilter
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier, projectPath, productTypeFilter
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
            try container.encodeIfPresent(productTypeFilter, forKey: .productTypeFilter)
        }

        /// The structured result of `XcodeListTargets`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `targets`.
            public var targets: [Target]
            /// `totalTargets`.
            public var totalTargets: Int
            /// `truncated`: whether `targets` is a prefix of the full list.
            public var truncated: Bool
            /// `fullTargetListPath`: a file with the full list.
            public var fullTargetListPath: String
            /// `message`.
            public var message: String?

            /// An item of `targets`.
            public struct Target: Sendable, Hashable, Decodable {
                /// `name`.
                public var name: String
                /// `containingProjectPath`.
                public var containingProjectPath: String?
                /// `productTypeIdentifier`, for example `com.apple.product-type.application`.
                public var productTypeIdentifier: String?
                /// `productTypeName`.
                public var productTypeName: String?
                /// `isTestTarget`.
                public var isTestTarget: Bool
                /// `supportsHostingTests`.
                public var supportsHostingTests: Bool
                /// `isAppExtension`.
                public var isAppExtension: Bool
                /// `isAggregate`.
                public var isAggregate: Bool
            }
        }
    }
}
