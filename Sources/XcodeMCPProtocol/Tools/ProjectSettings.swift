#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `GetFileCompilerFlags`: reads the per-file compiler flags of a source file in a target.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetFileCompilerFlags: XcodeMCPToolCall, Hashable {
        /// `GetFileCompilerFlags`.
        public static let name: XcodeMCPToolName = .getFileCompilerFlags

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `targetName`.
        public var targetName: String
        /// `projectPath`: the project that contains the target; the workspace's only project when `nil`.
        public var projectPath: String?

        /// Creates a `GetFileCompilerFlags` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, filePath: String, targetName: String, projectPath: String? = nil) {
            self.scope = scope
            self.filePath = filePath
            self.targetName = targetName
            self.projectPath = projectPath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case targetName
            case projectPath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encode(targetName, forKey: .targetName)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
        }

        /// The structured result of `GetFileCompilerFlags`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `compilerFlags`.
            public var compilerFlags: String
            /// `filePath`.
            public var filePath: String
            /// `guidance`.
            public var guidance: String?
            /// `targetName`.
            public var targetName: String
            /// `warning`.
            public var warning: String?
        }
    }

    /// `UpdateFileCompilerFlags`: sets or appends to the per-file compiler flags of a source file in a target.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct UpdateFileCompilerFlags: XcodeMCPToolCall, Hashable {
        /// `UpdateFileCompilerFlags`.
        public static let name: XcodeMCPToolName = .updateFileCompilerFlags

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `targetName`.
        public var targetName: String
        /// `appendValue`: append `compilerFlags` to the existing flags instead of replacing them.
        public var appendValue: Bool?
        /// `compilerFlags`.
        public var compilerFlags: String?
        /// `projectPath`: the project that contains the target; the workspace's only project when `nil`.
        public var projectPath: String?

        /// Creates an `UpdateFileCompilerFlags` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            filePath: String,
            targetName: String,
            appendValue: Bool? = nil,
            compilerFlags: String? = nil,
            projectPath: String? = nil
        ) {
            self.scope = scope
            self.filePath = filePath
            self.targetName = targetName
            self.appendValue = appendValue
            self.compilerFlags = compilerFlags
            self.projectPath = projectPath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case targetName
            case appendValue
            case compilerFlags
            case projectPath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encode(targetName, forKey: .targetName)
            try container.encodeIfPresent(appendValue, forKey: .appendValue)
            try container.encodeIfPresent(compilerFlags, forKey: .compilerFlags)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
        }

        /// The structured result of `UpdateFileCompilerFlags`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `compilerFlags`.
            public var compilerFlags: String
            /// `filePath`.
            public var filePath: String
            /// `guidance`.
            public var guidance: String?
            /// `previousFlags`: the flags before the change.
            public var previousFlags: String
            /// `targetName`.
            public var targetName: String
            /// `warning`.
            public var warning: String?
        }
    }

    /// `GetTargetBuildSettings`: reads a target's build settings.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetTargetBuildSettings: XcodeMCPToolCall, Hashable {
        /// `GetTargetBuildSettings`.
        public static let name: XcodeMCPToolName = .getTargetBuildSettings

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `targetName`.
        public var targetName: String
        /// `buildSettingNames`: limits the result to these settings.
        public var buildSettingNames: [String]?
        /// `projectPath`: the project that contains the target; the workspace's only project when `nil`.
        public var projectPath: String?

        /// Creates a `GetTargetBuildSettings` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, targetName: String, buildSettingNames: [String]? = nil, projectPath: String? = nil) {
            self.scope = scope
            self.targetName = targetName
            self.buildSettingNames = buildSettingNames
            self.projectPath = projectPath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case targetName
            case buildSettingNames
            case projectPath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(targetName, forKey: .targetName)
            try container.encodeIfPresent(buildSettingNames, forKey: .buildSettingNames)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
        }

        /// The structured result of `GetTargetBuildSettings`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `buildSettings`: the settings, as sent.
            public var buildSettings: [JSONValue]
            /// `notFound`: requested settings the target does not define.
            public var notFound: [String]
            /// `targetName`.
            public var targetName: String
        }
    }

    /// `UpdateTargetBuildSetting`: sets or appends to one build setting of a target.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct UpdateTargetBuildSetting: XcodeMCPToolCall, Hashable {
        /// `UpdateTargetBuildSetting`.
        public static let name: XcodeMCPToolName = .updateTargetBuildSetting

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `buildSettingName`.
        public var buildSettingName: String
        /// `targetName`.
        public var targetName: String
        /// `appendValue`: append `buildSettingValue` to the existing value instead of replacing it.
        public var appendValue: Bool?
        /// `buildSettingValue`.
        public var buildSettingValue: String?
        /// `projectPath`: the project that contains the target; the workspace's only project when `nil`.
        public var projectPath: String?

        /// Creates an `UpdateTargetBuildSetting` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            buildSettingName: String,
            targetName: String,
            appendValue: Bool? = nil,
            buildSettingValue: String? = nil,
            projectPath: String? = nil
        ) {
            self.scope = scope
            self.buildSettingName = buildSettingName
            self.targetName = targetName
            self.appendValue = appendValue
            self.buildSettingValue = buildSettingValue
            self.projectPath = projectPath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case buildSettingName
            case targetName
            case appendValue
            case buildSettingValue
            case projectPath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(buildSettingName, forKey: .buildSettingName)
            try container.encode(targetName, forKey: .targetName)
            try container.encodeIfPresent(appendValue, forKey: .appendValue)
            try container.encodeIfPresent(buildSettingValue, forKey: .buildSettingValue)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
        }

        /// The structured result of `UpdateTargetBuildSetting`.
        public struct Output: Sendable, Hashable, Decodable {}
    }

    /// `XcodeNewProject`: creates a project from a template.
    ///
    /// Headless Xcode only. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeNewProject: XcodeMCPToolCall, Hashable {
        /// `XcodeNewProject`.
        public static let name: XcodeMCPToolName = .xcodeNewProject

        /// `destinationPath`: the directory to create the project in.
        public var destinationPath: String
        /// `productName`.
        public var productName: String
        /// `templateIdentifier`: from ``XcodeListTemplates/Output/Template/identifier``.
        public var templateIdentifier: String
        /// `options`: template option values, keyed by ``XcodeListTemplates/Output/Template/Option/identifier``.
        public var options: [String: String]?
        /// `organizationIdentifier`.
        public var organizationIdentifier: String?
        /// `teamIdentifier`.
        public var teamIdentifier: String?

        /// Creates an `XcodeNewProject` call; `nil` fields are omitted.
        public init(
            destinationPath: String,
            productName: String,
            templateIdentifier: String,
            options: [String: String]? = nil,
            organizationIdentifier: String? = nil,
            teamIdentifier: String? = nil
        ) {
            self.destinationPath = destinationPath
            self.productName = productName
            self.templateIdentifier = templateIdentifier
            self.options = options
            self.organizationIdentifier = organizationIdentifier
            self.teamIdentifier = teamIdentifier
        }

        private enum CodingKeys: String, CodingKey {
            case destinationPath
            case productName
            case templateIdentifier
            case options
            case organizationIdentifier
            case teamIdentifier
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(destinationPath, forKey: .destinationPath)
            try container.encode(productName, forKey: .productName)
            try container.encode(templateIdentifier, forKey: .templateIdentifier)
            try container.encodeIfPresent(options, forKey: .options)
            try container.encodeIfPresent(organizationIdentifier, forKey: .organizationIdentifier)
            try container.encodeIfPresent(teamIdentifier, forKey: .teamIdentifier)
        }

        /// The structured result of `XcodeNewProject`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `createdTargets`.
            public var createdTargets: [String]
            /// `projectPath`.
            public var projectPath: String
        }
    }

    /// `XcodeNewTarget`: adds a target to a project from a template.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct XcodeNewTarget: XcodeMCPToolCall, Hashable {
        /// `XcodeNewTarget`.
        public static let name: XcodeMCPToolName = .xcodeNewTarget

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `productName`.
        public var productName: String
        /// `templateIdentifier`: from ``XcodeListTemplates/Output/Template/identifier``.
        public var templateIdentifier: String
        /// `embedInAppNamed`: the app target that embeds the new target, for extensions.
        public var embedInAppNamed: String?
        /// `options`: template option values, keyed by ``XcodeListTemplates/Output/Template/Option/identifier``.
        public var options: [String: String]?
        /// `organizationIdentifier`.
        public var organizationIdentifier: String?
        /// `projectPath`: the project to add the target to.
        public var projectPath: String?

        /// Creates an `XcodeNewTarget` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            productName: String,
            templateIdentifier: String,
            embedInAppNamed: String? = nil,
            options: [String: String]? = nil,
            organizationIdentifier: String? = nil,
            projectPath: String? = nil
        ) {
            self.scope = scope
            self.productName = productName
            self.templateIdentifier = templateIdentifier
            self.embedInAppNamed = embedInAppNamed
            self.options = options
            self.organizationIdentifier = organizationIdentifier
            self.projectPath = projectPath
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case productName
            case templateIdentifier
            case embedInAppNamed
            case options
            case organizationIdentifier
            case projectPath
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(productName, forKey: .productName)
            try container.encode(templateIdentifier, forKey: .templateIdentifier)
            try container.encodeIfPresent(embedInAppNamed, forKey: .embedInAppNamed)
            try container.encodeIfPresent(options, forKey: .options)
            try container.encodeIfPresent(organizationIdentifier, forKey: .organizationIdentifier)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
        }

        /// The structured result of `XcodeNewTarget`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `activeSchemeName`.
            public var activeSchemeName: String?
            /// `additionalTargetsCreated`.
            public var additionalTargetsCreated: [String]
            /// `containingProjectPath`.
            public var containingProjectPath: String?
            /// `primaryFilePath`.
            public var primaryFilePath: String?
            /// `targetGroupPath`.
            public var targetGroupPath: String?
            /// `targetName`.
            public var targetName: String
        }
    }

    /// `XcodeListTemplates`: lists the project and target templates.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeListTemplates: XcodeMCPToolCall, Hashable {
        /// `XcodeListTemplates`.
        public static let name: XcodeMCPToolName = .xcodeListTemplates

        /// `categoryFilter`.
        public var categoryFilter: [String]?
        /// `kind`: the kind of template, as Xcode names it.
        public var kind: String?
        /// `nameFilter`.
        public var nameFilter: String?
        /// `platformFilter`.
        public var platformFilter: [String]?
        /// `templateIdentifier`.
        public var templateIdentifier: String?

        /// Creates an `XcodeListTemplates` call; `nil` fields are omitted.
        public init(
            categoryFilter: [String]? = nil,
            kind: String? = nil,
            nameFilter: String? = nil,
            platformFilter: [String]? = nil,
            templateIdentifier: String? = nil
        ) {
            self.categoryFilter = categoryFilter
            self.kind = kind
            self.nameFilter = nameFilter
            self.platformFilter = platformFilter
            self.templateIdentifier = templateIdentifier
        }

        private enum CodingKeys: String, CodingKey {
            case categoryFilter
            case kind
            case nameFilter
            case platformFilter
            case templateIdentifier
        }

        /// Encodes the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encodeIfPresent(categoryFilter, forKey: .categoryFilter)
            try container.encodeIfPresent(kind, forKey: .kind)
            try container.encodeIfPresent(nameFilter, forKey: .nameFilter)
            try container.encodeIfPresent(platformFilter, forKey: .platformFilter)
            try container.encodeIfPresent(templateIdentifier, forKey: .templateIdentifier)
        }

        /// The structured result of `XcodeListTemplates`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `fullTemplateListPath`: a file with the full list.
            public var fullTemplateListPath: String
            /// `message`.
            public var message: String?
            /// `templates`.
            public var templates: [Template]
            /// `totalTemplates`.
            public var totalTemplates: Int
            /// `truncated`: whether `templates` is a prefix of the full list.
            public var truncated: Bool

            /// An item of `templates`.
            public struct Template: Sendable, Hashable, Decodable {
                /// `identifier`.
                public var identifier: String
                /// `isMultiPlatform`.
                public var isMultiPlatform: Bool
                /// `isPlatformGeneric`.
                public var isPlatformGeneric: Bool
                /// `options`.
                public var options: [Option]
                /// `platforms`.
                public var platforms: [String]
                /// `summary`.
                public var summary: String?
                /// `templateCategory`.
                public var templateCategory: String
                /// `templateName`.
                public var templateName: String

                /// An item of `options`.
                public struct Option: Sendable, Hashable, Decodable {
                    /// `defaultValue`.
                    public var defaultValue: String?
                    /// `identifier`.
                    public var identifier: String
                    /// `name`.
                    public var name: String?
                    /// `possibleValues`.
                    public var possibleValues: [String]?
                    /// `type`.
                    public var type: String
                }
            }
        }
    }
}
