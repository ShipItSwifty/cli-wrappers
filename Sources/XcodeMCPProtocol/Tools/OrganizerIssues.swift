#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `GetTopCrashIssues`: lists an app's top crash issues, as the Xcode Organizer reports them.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetTopCrashIssues: XcodeMCPToolCall, Hashable {
        /// `GetTopCrashIssues`.
        public static let name: XcodeMCPToolName = .getTopCrashIssues

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `app_version`: the app version.
        public var appVersion: String?
        /// `bundle_id`: the app; the workspace's app when `nil`.
        public var bundleID: String?
        /// `count`: the most issues to return.
        public var count: Int?
        /// `is_beta`: whether to report TestFlight builds.
        public var isBeta: Bool?
        /// `platform`: the platform, as Xcode names it.
        public var platform: String?

        /// Creates a `GetTopCrashIssues` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            appVersion: String? = nil,
            bundleID: String? = nil,
            count: Int? = nil,
            isBeta: Bool? = nil,
            platform: String? = nil
        ) {
            self.scope = scope
            self.appVersion = appVersion
            self.bundleID = bundleID
            self.count = count
            self.isBeta = isBeta
            self.platform = platform
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case appVersion = "app_version"
            case bundleID = "bundle_id"
            case count
            case isBeta = "is_beta"
            case platform
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(appVersion, forKey: .appVersion)
            try container.encodeIfPresent(bundleID, forKey: .bundleID)
            try container.encodeIfPresent(count, forKey: .count)
            try container.encodeIfPresent(isBeta, forKey: .isBeta)
            try container.encodeIfPresent(platform, forKey: .platform)
        }

        /// The structured result of `GetTopCrashIssues`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `appVersion`.
            public var appVersion: String?
            /// `bundleId`.
            public var bundleID: String
            /// `data`: the report, as text.
            public var data: String
            /// `message`.
            public var message: String
            /// `success`.
            public var success: Bool

            private enum CodingKeys: String, CodingKey {
                case appVersion
                case bundleID = "bundleId"
                case data
                case message
                case success
            }
        }
    }

    /// `GetCrashIssueLogs`: reads the crash logs of one crash issue.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetCrashIssueLogs: XcodeMCPToolCall, Hashable {
        /// `GetCrashIssueLogs`.
        public static let name: XcodeMCPToolName = .getCrashIssueLogs

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `signature_name`: the issue, from ``GetTopCrashIssues``.
        public var signatureName: String
        /// `app_version`: the app version.
        public var appVersion: String?
        /// `bundle_id`: the app; the workspace's app when `nil`.
        public var bundleID: String?
        /// `is_beta`: whether to report TestFlight builds.
        public var isBeta: Bool?
        /// `platform`: the platform, as Xcode names it.
        public var platform: String?

        /// Creates a `GetCrashIssueLogs` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            signatureName: String,
            appVersion: String? = nil,
            bundleID: String? = nil,
            isBeta: Bool? = nil,
            platform: String? = nil
        ) {
            self.scope = scope
            self.signatureName = signatureName
            self.appVersion = appVersion
            self.bundleID = bundleID
            self.isBeta = isBeta
            self.platform = platform
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case signatureName = "signature_name"
            case appVersion = "app_version"
            case bundleID = "bundle_id"
            case isBeta = "is_beta"
            case platform
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(signatureName, forKey: .signatureName)
            try container.encodeIfPresent(appVersion, forKey: .appVersion)
            try container.encodeIfPresent(bundleID, forKey: .bundleID)
            try container.encodeIfPresent(isBeta, forKey: .isBeta)
            try container.encodeIfPresent(platform, forKey: .platform)
        }

        /// The structured result of `GetCrashIssueLogs`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `appVersion`.
            public var appVersion: String?
            /// `bundleId`.
            public var bundleID: String
            /// `data`: the report, as text.
            public var data: String
            /// `message`.
            public var message: String
            /// `signatureName`.
            public var signatureName: String
            /// `success`.
            public var success: Bool

            private enum CodingKeys: String, CodingKey {
                case appVersion
                case bundleID = "bundleId"
                case data
                case message
                case signatureName
                case success
            }
        }
    }

    /// `GetTopFieldPerformanceIssues`: lists an app's top field performance issues (hangs, launches, and so on), as the Xcode Organizer reports them.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetTopFieldPerformanceIssues: XcodeMCPToolCall, Hashable {
        /// `GetTopFieldPerformanceIssues`.
        public static let name: XcodeMCPToolName = .getTopFieldPerformanceIssues

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `diagnostic_type`: the kind of performance issue, as Xcode names it.
        public var diagnosticType: String
        /// `app_version`: the app version.
        public var appVersion: String?
        /// `bundle_id`: the app; the workspace's app when `nil`.
        public var bundleID: String?
        /// `is_beta`: whether to report TestFlight builds.
        public var isBeta: Bool?
        /// `platform`: the platform, as Xcode names it.
        public var platform: String?

        /// Creates a `GetTopFieldPerformanceIssues` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            diagnosticType: String,
            appVersion: String? = nil,
            bundleID: String? = nil,
            isBeta: Bool? = nil,
            platform: String? = nil
        ) {
            self.scope = scope
            self.diagnosticType = diagnosticType
            self.appVersion = appVersion
            self.bundleID = bundleID
            self.isBeta = isBeta
            self.platform = platform
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case diagnosticType = "diagnostic_type"
            case appVersion = "app_version"
            case bundleID = "bundle_id"
            case isBeta = "is_beta"
            case platform
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(diagnosticType, forKey: .diagnosticType)
            try container.encodeIfPresent(appVersion, forKey: .appVersion)
            try container.encodeIfPresent(bundleID, forKey: .bundleID)
            try container.encodeIfPresent(isBeta, forKey: .isBeta)
            try container.encodeIfPresent(platform, forKey: .platform)
        }

        /// The structured result of `GetTopFieldPerformanceIssues`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `appVersion`.
            public var appVersion: String?
            /// `availableVersions`: the app versions with reports, as sent.
            public var availableVersions: [JSONValue]?
            /// `bundleId`.
            public var bundleID: String
            /// `data`: the report, as text.
            public var data: String
            /// `diagnosticType`.
            public var diagnosticType: String
            /// `message`.
            public var message: String
            /// `success`.
            public var success: Bool

            private enum CodingKeys: String, CodingKey {
                case appVersion
                case availableVersions
                case bundleID = "bundleId"
                case data
                case diagnosticType
                case message
                case success
            }
        }
    }

    /// `GetFieldPerformanceIssueLogs`: reads the logs and triage notes of one field performance issue.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetFieldPerformanceIssueLogs: XcodeMCPToolCall, Hashable {
        /// `GetFieldPerformanceIssueLogs`.
        public static let name: XcodeMCPToolName = .getFieldPerformanceIssueLogs

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `app_version`: the app version.
        public var appVersion: String
        /// `diagnostic_type`: the kind of performance issue, as Xcode names it.
        public var diagnosticType: String
        /// `signature_name`: the issue, from ``GetTopFieldPerformanceIssues``.
        public var signatureName: String
        /// `bundle_id`: the app; the workspace's app when `nil`.
        public var bundleID: String?
        /// `is_beta`: whether to report TestFlight builds.
        public var isBeta: Bool?
        /// `platform`: the platform, as Xcode names it.
        public var platform: String?

        /// Creates a `GetFieldPerformanceIssueLogs` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            appVersion: String,
            diagnosticType: String,
            signatureName: String,
            bundleID: String? = nil,
            isBeta: Bool? = nil,
            platform: String? = nil
        ) {
            self.scope = scope
            self.appVersion = appVersion
            self.diagnosticType = diagnosticType
            self.signatureName = signatureName
            self.bundleID = bundleID
            self.isBeta = isBeta
            self.platform = platform
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case appVersion = "app_version"
            case diagnosticType = "diagnostic_type"
            case signatureName = "signature_name"
            case bundleID = "bundle_id"
            case isBeta = "is_beta"
            case platform
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(appVersion, forKey: .appVersion)
            try container.encode(diagnosticType, forKey: .diagnosticType)
            try container.encode(signatureName, forKey: .signatureName)
            try container.encodeIfPresent(bundleID, forKey: .bundleID)
            try container.encodeIfPresent(isBeta, forKey: .isBeta)
            try container.encodeIfPresent(platform, forKey: .platform)
        }

        /// The structured result of `GetFieldPerformanceIssueLogs`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `appVersion`.
            public var appVersion: String
            /// `bundleId`.
            public var bundleID: String
            /// `data`: the report, as text.
            public var data: String
            /// `diagnosticType`.
            public var diagnosticType: String
            /// `message`.
            public var message: String
            /// `signatureName`.
            public var signatureName: String
            /// `success`.
            public var success: Bool

            private enum CodingKeys: String, CodingKey {
                case appVersion
                case bundleID = "bundleId"
                case data
                case diagnosticType
                case message
                case signatureName
                case success
            }
        }
    }
}
