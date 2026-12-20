#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `AddEntitlement`: adds an entitlement to a target.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    ///
    /// The tool takes a type tag and one of three value keys; ``Value`` renders the tag and its matching
    /// key, so a mismatched pair cannot be built.
    public struct AddEntitlement: XcodeMCPToolCall, Hashable {
        /// `AddEntitlement`.
        public static let name: XcodeMCPToolName = .addEntitlement

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `targetName`.
        public var targetName: String
        /// `entitlementKey`, for example `com.apple.security.app-sandbox`.
        public var entitlementKey: String
        /// The value, rendered as `entitlementValueType` and its value key.
        public var value: Value
        /// `projectPath`: the project that contains the target; the workspace's only project when `nil`.
        public var projectPath: String?

        /// Creates an `AddEntitlement` call; `projectPath` is omitted when `nil`.
        public init(scope: XcodeMCPScope, targetName: String, entitlementKey: String, value: Value, projectPath: String? = nil) {
            self.scope = scope
            self.targetName = targetName
            self.entitlementKey = entitlementKey
            self.value = value
            self.projectPath = projectPath
        }

        /// An entitlement value and the keys it renders.
        ///
        /// How Xcode parses the text of `bool` and `int` values is not documented; they render as
        /// `true`/`false` and decimal digits.
        public enum Value: Sendable, Hashable {
            /// `entitlementValueType: "bool"`, `entitlementValue: "true"|"false"`.
            case bool(Bool)
            /// `entitlementValueType: "string"`, `entitlementValue`.
            case string(String)
            /// `entitlementValueType: "int"`, `entitlementValue` in decimal.
            case int(Int)
            /// `entitlementValueType: "stringArray"`, `entitlementValueItems`.
            case stringArray([String])
            /// `entitlementValueType: "dictionary"`, `entitlementDictionaryItems`: a JSON object as text.
            case dictionary(json: String)
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier, targetName, entitlementKey, projectPath
            case entitlementValueType, entitlementValue, entitlementValueItems, entitlementDictionaryItems
        }

        /// Encodes the scope key, the fields, the value's type tag, and its one value key.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(targetName, forKey: .targetName)
            try container.encode(entitlementKey, forKey: .entitlementKey)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
            switch value {
            case .bool(let flag):
                try container.encode("bool", forKey: .entitlementValueType)
                try container.encode(flag ? "true" : "false", forKey: .entitlementValue)
            case .string(let text):
                try container.encode("string", forKey: .entitlementValueType)
                try container.encode(text, forKey: .entitlementValue)
            case .int(let number):
                try container.encode("int", forKey: .entitlementValueType)
                try container.encode(String(number), forKey: .entitlementValue)
            case .stringArray(let items):
                try container.encode("stringArray", forKey: .entitlementValueType)
                try container.encode(items, forKey: .entitlementValueItems)
            case .dictionary(let json):
                try container.encode("dictionary", forKey: .entitlementValueType)
                try container.encode(json, forKey: .entitlementDictionaryItems)
            }
        }

        /// The structured result of `AddEntitlement`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `result`: whether Xcode added the entitlement.
            public var result: Bool
            /// `errorDescription`: why it did not.
            public var errorDescription: String?
        }
    }

    /// `AddInfoPlist`: adds a key to a target's Info.plist.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    ///
    /// The tool takes a type tag and one of three value keys; ``Value`` renders the tag and its matching
    /// key, so a mismatched pair cannot be built.
    public struct AddInfoPlist: XcodeMCPToolCall, Hashable {
        /// `AddInfoPlist`.
        public static let name: XcodeMCPToolName = .addInfoPlist

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `targetName`.
        public var targetName: String
        /// `infoPlistKey`, for example `NSCameraUsageDescription`.
        public var infoPlistKey: String
        /// The value, rendered as `infoPlistValueType` and its value key.
        public var value: Value
        /// `projectPath`: the project that contains the target; the workspace's only project when `nil`.
        public var projectPath: String?

        /// Creates an `AddInfoPlist` call; `projectPath` is omitted when `nil`.
        public init(scope: XcodeMCPScope, targetName: String, infoPlistKey: String, value: Value, projectPath: String? = nil) {
            self.scope = scope
            self.targetName = targetName
            self.infoPlistKey = infoPlistKey
            self.value = value
            self.projectPath = projectPath
        }

        /// An Info.plist value and the keys it renders.
        ///
        /// How Xcode parses the text of `bool` and `int` values is not documented; they render as
        /// `true`/`false` and decimal digits.
        public enum Value: Sendable, Hashable {
            /// `infoPlistValueType: "bool"`, `infoPlistValue: "true"|"false"`.
            case bool(Bool)
            /// `infoPlistValueType: "string"`, `infoPlistValue`.
            case string(String)
            /// `infoPlistValueType: "int"`, `infoPlistValue` in decimal.
            case int(Int)
            /// `infoPlistValueType: "stringArray"`, `infoPlistValueItems`.
            case stringArray([String])
            /// `infoPlistValueType: "dictionary"`, `infoPlistDictionaryItems`: a JSON object as text.
            case dictionary(json: String)
            /// `infoPlistValueType: "dictionaryArray"`, `infoPlistDictionaryItems`: a JSON array of objects
            /// as text.
            case dictionaryArray(json: String)
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier, targetName, infoPlistKey, projectPath
            case infoPlistValueType, infoPlistValue, infoPlistValueItems, infoPlistDictionaryItems
        }

        /// Encodes the scope key, the fields, the value's type tag, and its one value key.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(targetName, forKey: .targetName)
            try container.encode(infoPlistKey, forKey: .infoPlistKey)
            try container.encodeIfPresent(projectPath, forKey: .projectPath)
            switch value {
            case .bool(let flag):
                try container.encode("bool", forKey: .infoPlistValueType)
                try container.encode(flag ? "true" : "false", forKey: .infoPlistValue)
            case .string(let text):
                try container.encode("string", forKey: .infoPlistValueType)
                try container.encode(text, forKey: .infoPlistValue)
            case .int(let number):
                try container.encode("int", forKey: .infoPlistValueType)
                try container.encode(String(number), forKey: .infoPlistValue)
            case .stringArray(let items):
                try container.encode("stringArray", forKey: .infoPlistValueType)
                try container.encode(items, forKey: .infoPlistValueItems)
            case .dictionary(let json):
                try container.encode("dictionary", forKey: .infoPlistValueType)
                try container.encode(json, forKey: .infoPlistDictionaryItems)
            case .dictionaryArray(let json):
                try container.encode("dictionaryArray", forKey: .infoPlistValueType)
                try container.encode(json, forKey: .infoPlistDictionaryItems)
            }
        }

        /// The structured result of `AddInfoPlist`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `result`: whether Xcode added the key.
            public var result: Bool
            /// `errorDescription`: why it did not.
            public var errorDescription: String?
        }
    }
}
