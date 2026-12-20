#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// The source-language value of a string, as ``StringCatalogReadMetadata`` and
    /// ``StringCatalogTranslationContext`` report it.
    public struct StringCatalogSourceValues: Sendable, Hashable, Decodable {
        /// `sourceLocaleIdentifier`: the language the string is authored in.
        public var sourceLocaleIdentifier: String
        /// `value`: the source text, for a plain string.
        public var value: String?
        /// `setValues`: the source texts, for a string set.
        public var setValues: [String]?
        /// `variationDescription`: for a varied string, a description of the variants to translate.
        public var variationDescription: String?
    }

    /// A String Catalog validation issue, as ``StringCatalogReadMetadata`` and
    /// ``StringCatalogWriteStrings`` report it.
    public struct StringCatalogValidationIssue: Sendable, Hashable, Decodable {
        /// `localeIdentifier`: the language the issue is in; `nil` for the source.
        public var localeIdentifier: String?
        /// `message`.
        public var message: String
        /// `severity`, as sent.
        public var severity: String
        /// `suggestedFixes`, as sent.
        public var suggestedFixes: [MCPJSONValue]?
    }
}

extension XcodeMCPTools.StringCatalogWriteTranslation {
    /// A substitution in a ``TemplateTranslation`` or ``VariationTranslation``.
    public struct Substitution: Sendable, Hashable, Encodable {
        /// `name`: the substitution's name in the template.
        public var name: String
        /// `argNum`: the format argument it stands for.
        public var argNum: Int
        /// `formatSpecifier`: the argument's format specifier, for example `lld`.
        public var formatSpecifier: String
        /// `variants`: translations keyed by variation path.
        public var variants: [String: String]

        /// Creates a substitution.
        public init(name: String, argNum: Int, formatSpecifier: String, variants: [String: String]) {
            self.name = name
            self.argNum = argNum
            self.formatSpecifier = formatSpecifier
            self.variants = variants
        }
    }
}
