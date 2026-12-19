/// A typed value for the `-destination` option of `xcodebuild`.
///
/// Build one with a factory, or take it from a parsed ``XcodeBuildDestination/specifier``, and pass
/// it to ``XcodeBuildOption``'s `destination(_:)`.
///
/// ```swift
/// let option = XcodeBuildOption.destination(.simulator(name: "iPhone 16", os: "18.2"))
/// ```
public struct XcodeBuildDestinationSpecifier: Sendable, Hashable {
    /// The exact string passed after `-destination`.
    public let value: String

    /// Creates a specifier from a raw `-destination` string.
    ///
    /// Prefer the typed factories. Use this for destination keys they do not model.
    public init(_ value: String) {
        self.value = value
    }

    /// Selects a destination by platform, name, and optional OS version.
    ///
    /// Emits `platform=<platform>,name=<name>[,OS=<os>]`. Two destinations can share a name and OS
    /// version; use ``id(platform:id:)`` to select one unambiguously.
    public static func named(platform: String, name: String, os: String? = nil) -> Self {
        var parts = ["platform=\(platform)", "name=\(name)"]
        if let os {
            parts.append("OS=\(os)")
        }
        return Self(parts.joined(separator: ","))
    }

    /// Selects a simulator by name and optional OS version.
    ///
    /// Emits `platform=<platform>,name=<name>[,OS=<os>]`, with `platform` defaulting to
    /// `"iOS Simulator"`.
    public static func simulator(
        platform: String = "iOS Simulator",
        name: String,
        os: String? = nil
    ) -> Self {
        named(platform: platform, name: name, os: os)
    }

    /// Selects a destination by the identifier `xcodebuild` reports for it.
    ///
    /// Emits `platform=<platform>,id=<id>`.
    public static func id(platform: String, id: String) -> Self {
        Self("platform=\(platform),id=\(id)")
    }

    /// Selects the generic build destination of a platform.
    ///
    /// Emits `generic/platform=<platform>`.
    public static func generic(platform: String) -> Self {
        Self("generic/platform=\(platform)")
    }

    /// Selects the Mac, optionally narrowed by architecture and variant.
    ///
    /// Emits `platform=macOS[,arch=<arch>][,variant=<variant>]`, for example
    /// `variant: "Mac Catalyst"`.
    public static func macOS(arch: String? = nil, variant: String? = nil) -> Self {
        var parts = ["platform=macOS"]
        if let arch {
            parts.append("arch=\(arch)")
        }
        if let variant {
            parts.append("variant=\(variant)")
        }
        return Self(parts.joined(separator: ","))
    }
}
