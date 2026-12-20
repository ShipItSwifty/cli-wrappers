/// What `xcstringstool compile --format` produces overall.
public enum XCStringsCompileFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `.strings` and `.stringsdict` files (xcstringstool's default).
    case stringsAndStringsdict
    /// `.stringsdict` files only.
    case stringsdictOnly
}

/// How `xcstringstool compile --serialization-format` writes files that have more than one
/// representation.
public enum XCStringsSerializationFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Text (xcstringstool's default).
    case text
    /// Binary.
    case binary
}

/// A language `xcstringstool generate-symbols --language` generates symbols in.
public enum XCStringsSymbolLanguage: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Swift.
    case swift
    /// Objective-C.
    case objc
}

/// The file format `xcstringstool extract --output-format` writes.
public enum XCStringsExtractOutputFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `.stringsdata` files (xcstringstool's default).
    case stringsdata
    /// String catalogs.
    case xcstrings
    /// `.strings` files.
    case strings
}

/// A typed `xcstringstool extract` option and its raw arguments.
public struct XCStringsExtractOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    ///
    /// xcstringstool reads a separate value that starts with `-` as another flag; for such a value,
    /// pass the flag and value as one `--name=value` argument.
    ///
    /// - Parameters:
    ///   - flag: The option's flag.
    ///   - values: The values that follow the flag, each its own argument.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    private init(_ flag: String, equals value: String) {
        self.arguments = ["\(flag)=\(value)"]
    }

    /// `--all-potential-swift-keys`: every Swift string literal that could be a localization key,
    /// except those provably unused as one.
    public static let allPotentialSwiftKeys = Self("--all-potential-swift-keys")

    /// `--legacy-localizable-strings`: `NSLocalizedString` and its sibling macros and functions, as
    /// `genstrings` does.
    public static let legacyLocalizableStrings = Self("--legacy-localizable-strings")

    /// `--modern-localizable-strings`: `String(localized:)`, `AttributedString(localized:)`, and
    /// `LocalizedStringResource` initializers.
    public static let modernLocalizableStrings = Self("--modern-localizable-strings")

    /// `--SwiftUI-Text`: SwiftUI `Text()`, as `genstrings -SwiftUI` does.
    public static let swiftUIText = Self("--SwiftUI-Text")

    /// `--SwiftUI`: various SwiftUI APIs, `Text()` included. Do not combine with ``swiftUIText``.
    public static let swiftUI = Self("--SwiftUI")

    /// `--extract-from-comments`: `NSLocalizedString` and its siblings even inside code comments.
    public static let extractFromComments = Self("--extract-from-comments")

    /// `--auto-dnt`: marks every extracted string as not needing translation
    /// (`shouldTranslate: false`).
    public static let autoDNT = Self("--auto-dnt")

    /// `--omit-empty-stringsdata`: skips writing `.stringsdata` files that would hold no strings.
    public static let omitEmptyStringsdata = Self("--omit-empty-stringsdata")

    /// `--avoid-arg-placeholder`: leaves out strings whose interpolation format specifier is
    /// unknown, instead of using `%arg`.
    public static let avoidArgPlaceholder = Self("--avoid-arg-placeholder")

    /// `--append`: with an ``outputFormat(_:)`` of `xcstrings` or `strings`, adds to existing files
    /// in the output directory instead of overwriting them.
    public static let append = Self("--append")

    /// `-s=<name>`: also extracts calls to a custom localization function or C macro with the
    /// signature of `NSLocalizedString`. Repeat the option for several.
    ///
    /// - Parameter name: The function's base name.
    public static func function(_ name: String) -> Self {
        Self("-s", equals: name)
    }

    /// `--skipTable=<table>`: skips strings from a localization table. Repeat the option for
    /// several.
    ///
    /// - Parameter table: The table name.
    public static func skipTable(_ table: String) -> Self {
        Self("--skipTable", equals: table)
    }

    /// `--table=<table>`: extracts only strings from a localization table. Repeat the option for
    /// several.
    ///
    /// - Parameter table: The table name.
    public static func table(_ table: String) -> Self {
        Self("--table", equals: table)
    }

    /// `--output-format=<format>`: the file format to write; xcstringstool's default is
    /// `stringsdata`.
    ///
    /// - Parameter format: The format to write.
    public static func outputFormat(_ format: XCStringsExtractOutputFormat) -> Self {
        Self("--output-format", equals: format.rawValue)
    }
}
