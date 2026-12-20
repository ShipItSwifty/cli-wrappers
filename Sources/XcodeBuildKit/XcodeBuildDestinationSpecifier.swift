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
    /// version; use ``id(platform:id:arch:variant:)`` to select one unambiguously.
    ///
    /// - Parameters:
    ///   - platform: The destination platform, such as ``XcodeBuildDestinationPlatform/iOS``.
    ///   - name: The device or simulator name.
    ///   - os: The OS version; `nil` leaves the choice to `xcodebuild`.
    public static func named(platform: XcodeBuildDestinationPlatform, name: String, os: String? = nil) -> Self {
        var parts = ["platform=\(platform.rawValue)", "name=\(name)"]
        if let os {
            parts.append("OS=\(os)")
        }
        return Self(parts.joined(separator: ","))
    }

    /// Selects a simulator by name and optional OS version.
    ///
    /// Emits `platform=<platform>,name=<name>[,OS=<os>]`.
    ///
    /// - Parameters:
    ///   - platform: The simulator platform; ``XcodeBuildDestinationPlatform/iOSSimulator`` by default.
    ///   - name: The simulator name.
    ///   - os: The OS version; `nil` leaves the choice to `xcodebuild`.
    public static func simulator(
        platform: XcodeBuildDestinationPlatform = .iOSSimulator,
        name: String,
        os: String? = nil
    ) -> Self {
        named(platform: platform, name: name, os: os)
    }

    /// Selects a destination by the identifier `xcodebuild` reports for it.
    ///
    /// Emits `platform=<platform>[,arch=<arch>][,variant=<variant>],id=<id>`. The Mac is listed
    /// once per architecture and variant under one identifier, so pass `arch` and `variant` to pick
    /// one of those rows; without them `xcodebuild` warns and uses the first match.
    ///
    /// - Parameters:
    ///   - platform: The destination platform.
    ///   - id: The identifier `-showdestinations` lists.
    ///   - arch: The architecture, such as `arm64`; `nil` omits it.
    ///   - variant: The variant, such as ``XcodeBuildDestinationVariant/macCatalyst``; `nil` omits it.
    public static func id(
        platform: XcodeBuildDestinationPlatform,
        id: String,
        arch: String? = nil,
        variant: XcodeBuildDestinationVariant? = nil
    ) -> Self {
        var parts = ["platform=\(platform.rawValue)"]
        if let arch {
            parts.append("arch=\(arch)")
        }
        if let variant {
            parts.append("variant=\(variant.rawValue)")
        }
        parts.append("id=\(id)")
        return Self(parts.joined(separator: ","))
    }

    /// Selects the generic build destination of a platform.
    ///
    /// Emits `generic/platform=<platform>[,variant=<variant>]`.
    ///
    /// - Parameters:
    ///   - platform: The destination platform.
    ///   - variant: The variant, such as ``XcodeBuildDestinationVariant/macCatalyst`` for
    ///     `Any Mac (Mac Catalyst)`; `nil` omits it.
    public static func generic(platform: XcodeBuildDestinationPlatform, variant: XcodeBuildDestinationVariant? = nil) -> Self {
        var value = "generic/platform=\(platform.rawValue)"
        if let variant {
            value += ",variant=\(variant.rawValue)"
        }
        return Self(value)
    }

    /// Selects the Mac, optionally narrowed by architecture and variant.
    ///
    /// Emits `platform=macOS[,arch=<arch>][,variant=<variant>]`.
    ///
    /// - Parameters:
    ///   - arch: The architecture, such as `arm64`; `nil` omits it.
    ///   - variant: The variant, such as ``XcodeBuildDestinationVariant/macCatalyst``; `nil` omits it.
    public static func macOS(arch: String? = nil, variant: XcodeBuildDestinationVariant? = nil) -> Self {
        var parts = ["platform=macOS"]
        if let arch {
            parts.append("arch=\(arch)")
        }
        if let variant {
            parts.append("variant=\(variant.rawValue)")
        }
        return Self(parts.joined(separator: ","))
    }
}
