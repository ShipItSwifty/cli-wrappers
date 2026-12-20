#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `LocalizationPlanner`: prepares a project for translation: adds the requested languages, builds to extract strings, and syncs every String Catalog.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct LocalizationPlanner: XcodeMCPToolCall, Hashable {
        /// `LocalizationPlanner`.
        public static let name: XcodeMCPToolName = .localizationPlanner

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `targetLocaleIdentifiers`: the languages to add; when `nil`, the tool only builds and syncs.
        public var targetLocaleIdentifiers: [String]?

        /// Creates a `LocalizationPlanner` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, targetLocaleIdentifiers: [String]? = nil) {
            self.scope = scope
            self.targetLocaleIdentifiers = targetLocaleIdentifiers
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case targetLocaleIdentifiers
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(targetLocaleIdentifiers, forKey: .targetLocaleIdentifiers)
        }

        /// The structured result of `LocalizationPlanner`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `changesMade`.
            public var changesMade: String?
            /// `localizableFiles`: the project's localizable files, grouped by project.
            public var localizableFiles: [FileGroup]
            /// `stepsFailed`.
            public var stepsFailed: String?
            /// `suggestions`.
            public var suggestions: String?

            /// An item of `localizableFiles`.
            public struct FileGroup: Sendable, Hashable, Decodable {
                /// `files`.
                public var files: [File]
                /// `projectPath`.
                public var projectPath: String

                /// An item of `files`.
                public struct File: Sendable, Hashable, Decodable {
                    /// `path`.
                    public var path: String
                    /// `targets`.
                    public var targets: [String]
                }
            }
        }
    }

    /// `LocalizationStatus`: reports per String Catalog how far translation, extraction, or validation has progressed.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct LocalizationStatus: XcodeMCPToolCall, Hashable {
        /// `LocalizationStatus`.
        public static let name: XcodeMCPToolName = .localizationStatus

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `queryKind`.
        public var queryKind: QueryKind
        /// `filePath`: limits the report to one String Catalog.
        public var filePath: String?
        /// `locale`.
        public var locale: String?

        /// Creates a `LocalizationStatus` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, queryKind: QueryKind, filePath: String? = nil, locale: String? = nil) {
            self.scope = scope
            self.queryKind = queryKind
            self.filePath = filePath
            self.locale = locale
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case queryKind
            case filePath
            case locale
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(queryKind, forKey: .queryKind)
            try container.encodeIfPresent(filePath, forKey: .filePath)
            try container.encodeIfPresent(locale, forKey: .locale)
        }

        /// The dimension ``LocalizationStatus`` reports.
        public enum QueryKind: String, Sendable, Hashable, Codable, CaseIterable {
            /// `translation`.
            case translation
            /// `extraction`.
            case extraction
            /// `validation`.
            case validation
        }

        /// The structured result of `LocalizationStatus`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `catalogs`.
            public var catalogs: [Catalog]
            /// `projectLocales`.
            public var projectLocales: [ProjectLocales]
            /// `queryKind`.
            public var queryKind: String

            /// An item of `catalogs`.
            public struct Catalog: Sendable, Hashable, Decodable {
                /// `byLocale`: counts per locale; absent for `extraction`.
                public var byLocale: [LocaleCounts]?
                /// `catalogCounts`: key counts per bucket label (for example `translation.new`), as sent; a label is a ``StringCatalogRead/query``.
                public var catalogCounts: JSONValue?
                /// `filePath`.
                public var filePath: String

                /// An item of `byLocale`.
                public struct LocaleCounts: Sendable, Hashable, Decodable {
                    /// `counts`: key counts per bucket label, as sent.
                    public var counts: JSONValue
                    /// `localeIdentifier`.
                    public var localeIdentifier: String
                }
            }

            /// An item of `projectLocales`.
            public struct ProjectLocales: Sendable, Hashable, Decodable {
                /// `developmentLocale`.
                public var developmentLocale: String
                /// `locales`.
                public var locales: [String]
                /// `projectName`.
                public var projectName: String
            }
        }
    }

    /// `StringCatalogRead`: lists the string keys of one String Catalog that match a bucket label, a page at a time.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct StringCatalogRead: XcodeMCPToolCall, Hashable {
        /// `StringCatalogRead`.
        public static let name: XcodeMCPToolName = .stringCatalogRead

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `keyLimit`: the most keys to return.
        public var keyLimit: Int?
        /// `locale`.
        public var locale: String?
        /// `offset`: from the previous page's ``Output/nextOffset``.
        public var offset: Int?
        /// `query`: a bucket label such as `translation.new`, from ``LocalizationStatus``.
        public var query: String?

        /// Creates a `StringCatalogRead` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            filePath: String,
            keyLimit: Int? = nil,
            locale: String? = nil,
            offset: Int? = nil,
            query: String? = nil
        ) {
            self.scope = scope
            self.filePath = filePath
            self.keyLimit = keyLimit
            self.locale = locale
            self.offset = offset
            self.query = query
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case keyLimit
            case locale
            case offset
            case query
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encodeIfPresent(keyLimit, forKey: .keyLimit)
            try container.encodeIfPresent(locale, forKey: .locale)
            try container.encodeIfPresent(offset, forKey: .offset)
            try container.encodeIfPresent(query, forKey: .query)
        }

        /// The structured result of `StringCatalogRead`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `filePath`.
            public var filePath: String
            /// `nextOffset`: the offset of the next page; `nil` on the last page.
            public var nextOffset: Int?
            /// `query`.
            public var query: String?
            /// `returnedCount`.
            public var returnedCount: Int
            /// `stringKeys`.
            public var stringKeys: [String]
            /// `total`.
            public var total: Int
        }
    }

    /// `StringCatalogReadMetadata`: reads the state, source value, symbol, and validation issues of strings in a String Catalog.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct StringCatalogReadMetadata: XcodeMCPToolCall, Hashable {
        /// `StringCatalogReadMetadata`.
        public static let name: XcodeMCPToolName = .stringCatalogReadMetadata

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `stringKeys`.
        public var stringKeys: [String]
        /// `locale`.
        public var locale: String?

        /// Creates a `StringCatalogReadMetadata` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, filePath: String, stringKeys: [String], locale: String? = nil) {
            self.scope = scope
            self.filePath = filePath
            self.stringKeys = stringKeys
            self.locale = locale
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case stringKeys
            case locale
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encode(stringKeys, forKey: .stringKeys)
            try container.encodeIfPresent(locale, forKey: .locale)
        }

        /// The structured result of `StringCatalogReadMetadata`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `filePath`.
            public var filePath: String
            /// `metadata`.
            public var metadata: [StringMetadata]
            /// `symbolsUnavailableReason`.
            public var symbolsUnavailableReason: String?
            /// `unresolvedKeys`: requested keys the catalog does not contain.
            public var unresolvedKeys: [String]?
            /// `usageDataUnavailable`.
            public var usageDataUnavailable: String?

            /// An item of `metadata`.
            public struct StringMetadata: Sendable, Hashable, Decodable {
                /// `appearances`.
                public var appearances: [JSONValue]?
                /// `comment`.
                public var comment: String?
                /// `extractionState`.
                public var extractionState: String
                /// `isStringSet`.
                public var isStringSet: Bool?
                /// `shouldTranslate`.
                public var shouldTranslate: Bool
                /// `sourceValues`.
                public var sourceValues: XcodeMCPTools.StringCatalogSourceValues
                /// `stringKey`.
                public var stringKey: String
                /// `symbolName`.
                public var symbolName: String?
                /// `symbolUnavailableReason`.
                public var symbolUnavailableReason: String?
                /// `translation`: the translation, as sent.
                public var translation: JSONValue?
                /// `translationStates`.
                public var translationStates: [String]?
                /// `usageLocations`.
                public var usageLocations: [JSONValue]?
                /// `validationIssues`.
                public var validationIssues: [XcodeMCPTools.StringCatalogValidationIssue]?
            }
        }
    }

    /// `StringCatalogTranslationContext`: reads the source value and the context for translating one string into one language.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct StringCatalogTranslationContext: XcodeMCPToolCall, Hashable {
        /// `StringCatalogTranslationContext`.
        public static let name: XcodeMCPToolName = .stringCatalogTranslationContext

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `stringKey`.
        public var stringKey: String
        /// `targetLocaleIdentifier`.
        public var targetLocaleIdentifier: String

        /// Creates a `StringCatalogTranslationContext` call.
        public init(scope: XcodeMCPScope, filePath: String, stringKey: String, targetLocaleIdentifier: String) {
            self.scope = scope
            self.filePath = filePath
            self.stringKey = stringKey
            self.targetLocaleIdentifier = targetLocaleIdentifier
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case stringKey
            case targetLocaleIdentifier
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encode(stringKey, forKey: .stringKey)
            try container.encode(targetLocaleIdentifier, forKey: .targetLocaleIdentifier)
        }

        /// The structured result of `StringCatalogTranslationContext`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `appearances`.
            public var appearances: [JSONValue]?
            /// `comment`.
            public var comment: String?
            /// `isStringSet`.
            public var isStringSet: Bool?
            /// `nextSteps`: what to do next, as text.
            public var nextSteps: String
            /// `relevantPluralCases`.
            public var relevantPluralCases: [String]?
            /// `shouldTranslate`.
            public var shouldTranslate: Bool
            /// `similarStrings`.
            public var similarStrings: [JSONValue]
            /// `sourcePluralCasesToAdd`.
            public var sourcePluralCasesToAdd: [String]?
            /// `sourceValues`: the text to translate.
            public var sourceValues: XcodeMCPTools.StringCatalogSourceValues
            /// `supportedDevices`.
            public var supportedDevices: [String]?
            /// `translations`.
            public var translations: [JSONValue]
            /// `usageDataUnavailable`.
            public var usageDataUnavailable: String?
            /// `usageLocations`.
            public var usageLocations: [JSONValue]
        }
    }

    /// `StringCatalogWriteStrings`: adds, updates, or removes strings in a String Catalog.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct StringCatalogWriteStrings: XcodeMCPToolCall, Hashable {
        /// `StringCatalogWriteStrings`.
        public static let name: XcodeMCPToolName = .stringCatalogWriteStrings

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `remove`: the keys to remove.
        public var remove: [String]?
        /// `strings`: the strings to add or update.
        public var strings: [StringWrite]?

        /// Creates a `StringCatalogWriteStrings` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, filePath: String, remove: [String]? = nil, strings: [StringWrite]? = nil) {
            self.scope = scope
            self.filePath = filePath
            self.remove = remove
            self.strings = strings
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case remove
            case strings
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encodeIfPresent(remove, forKey: .remove)
            try container.encodeIfPresent(strings, forKey: .strings)
        }

        /// An item of `strings`.
        public struct StringWrite: Sendable, Hashable, Encodable {
            /// `key`.
            public var key: String
            /// `comment`.
            public var comment: String?
            /// `generateSymbol`.
            public var generateSymbol: Bool?
            /// `managementState`.
            public var managementState: String?
            /// `reviewState`.
            public var reviewState: [ReviewStateChange]?
            /// `shouldTranslate`.
            public var shouldTranslate: Bool?
            /// `sourceValue`.
            public var sourceValue: String?

            /// Creates a value; `nil` fields are omitted.
            public init(
                key: String, comment: String? = nil, generateSymbol: Bool? = nil, managementState: String? = nil,
                reviewState: [ReviewStateChange]? = nil, shouldTranslate: Bool? = nil, sourceValue: String? = nil
            ) {
                self.key = key
                self.comment = comment
                self.generateSymbol = generateSymbol
                self.managementState = managementState
                self.reviewState = reviewState
                self.shouldTranslate = shouldTranslate
                self.sourceValue = sourceValue
            }

            /// An item of `reviewState`.
            public struct ReviewStateChange: Sendable, Hashable, Encodable {
                /// `locale`.
                public var locale: String
                /// `needsReview`.
                public var needsReview: Bool

                /// Creates a value; `nil` fields are omitted.
                public init(locale: String, needsReview: Bool) {
                    self.locale = locale
                    self.needsReview = needsReview
                }
            }
        }

        /// The structured result of `StringCatalogWriteStrings`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `counts`.
            public var counts: Counts
            /// `filePath`.
            public var filePath: String
            /// `newValidationIssues`.
            public var newValidationIssues: [KeyValidationIssues]?
            /// `results`.
            public var results: [KeyResult]

            /// `counts`.
            public struct Counts: Sendable, Hashable, Decodable {
                /// `added`.
                public var added: Int
                /// `blocked`.
                public var blocked: Int
                /// `removed`.
                public var removed: Int
                /// `updated`.
                public var updated: Int
            }

            /// An item of `newValidationIssues`.
            public struct KeyValidationIssues: Sendable, Hashable, Decodable {
                /// `issues`.
                public var issues: [XcodeMCPTools.StringCatalogValidationIssue]
                /// `key`.
                public var key: String
            }

            /// An item of `results`.
            public struct KeyResult: Sendable, Hashable, Decodable {
                /// `key`.
                public var key: String
                /// `notApplied`.
                public var notApplied: [NotAppliedField]?
                /// `outcome`.
                public var outcome: String
                /// `reason`.
                public var reason: String?
                /// `sourcePluralCasesToAdd`.
                public var sourcePluralCasesToAdd: [String]?
                /// `symbol`.
                public var symbol: String?

                /// An item of `notApplied`.
                public struct NotAppliedField: Sendable, Hashable, Decodable {
                    /// `field`.
                    public var field: String
                    /// `localeIdentifier`.
                    public var localeIdentifier: String?
                    /// `reason`.
                    public var reason: String
                }
            }
        }
    }

    /// `StringCatalogWriteTranslation`: writes the translation of one string into one language.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``). Set one of `translation`, `templateTranslation`, `variationTranslation`, or
    /// `stringSetTranslation`.
    public struct StringCatalogWriteTranslation: XcodeMCPToolCall, Hashable {
        /// `StringCatalogWriteTranslation`.
        public static let name: XcodeMCPToolName = .stringCatalogWriteTranslation

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `filePath`.
        public var filePath: String
        /// `stringKey`.
        public var stringKey: String
        /// `targetLocaleIdentifier`.
        public var targetLocaleIdentifier: String
        /// `stringSetTranslation`: the translations of a string set.
        public var stringSetTranslation: [String]?
        /// `templateTranslation`.
        public var templateTranslation: TemplateTranslation?
        /// `translation`: a plain translation.
        public var translation: String?
        /// `variationTranslation`.
        public var variationTranslation: VariationTranslation?

        /// Creates a `StringCatalogWriteTranslation` call; `nil` fields are omitted.
        public init(
            scope: XcodeMCPScope,
            filePath: String,
            stringKey: String,
            targetLocaleIdentifier: String,
            stringSetTranslation: [String]? = nil,
            templateTranslation: TemplateTranslation? = nil,
            translation: String? = nil,
            variationTranslation: VariationTranslation? = nil
        ) {
            self.scope = scope
            self.filePath = filePath
            self.stringKey = stringKey
            self.targetLocaleIdentifier = targetLocaleIdentifier
            self.stringSetTranslation = stringSetTranslation
            self.templateTranslation = templateTranslation
            self.translation = translation
            self.variationTranslation = variationTranslation
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case filePath
            case stringKey
            case targetLocaleIdentifier
            case stringSetTranslation
            case templateTranslation
            case translation
            case variationTranslation
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(filePath, forKey: .filePath)
            try container.encode(stringKey, forKey: .stringKey)
            try container.encode(targetLocaleIdentifier, forKey: .targetLocaleIdentifier)
            try container.encodeIfPresent(stringSetTranslation, forKey: .stringSetTranslation)
            try container.encodeIfPresent(templateTranslation, forKey: .templateTranslation)
            try container.encodeIfPresent(translation, forKey: .translation)
            try container.encodeIfPresent(variationTranslation, forKey: .variationTranslation)
        }

        /// A translation with substitutions.
        public struct TemplateTranslation: Sendable, Hashable, Encodable {
            /// `substitutions`.
            public var substitutions: [XcodeMCPTools.StringCatalogWriteTranslation.Substitution]
            /// `template`.
            public var template: String

            /// Creates a value; `nil` fields are omitted.
            public init(substitutions: [XcodeMCPTools.StringCatalogWriteTranslation.Substitution], template: String) {
                self.substitutions = substitutions
                self.template = template
            }
        }

        /// A translation that varies, for example by plural or device.
        public struct VariationTranslation: Sendable, Hashable, Encodable {
            /// `topLevelVariation`: translations keyed by variation path.
            public var topLevelVariation: [String: String]
            /// `substitutions`.
            public var substitutions: [XcodeMCPTools.StringCatalogWriteTranslation.Substitution]?

            /// Creates a value; `nil` fields are omitted.
            public init(
                topLevelVariation: [String: String], substitutions: [XcodeMCPTools.StringCatalogWriteTranslation.Substitution]? = nil
            ) {
                self.topLevelVariation = topLevelVariation
                self.substitutions = substitutions
            }
        }

        /// The structured result of `StringCatalogWriteTranslation`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `message`.
            public var message: String
            /// `success`.
            public var success: Bool
        }
    }
}
