import Foundation

/// A destination listed by `xcodebuild -showdestinations`.
///
/// Obtain values with ``parse(_:)`` from the output of ``XcodeBuild/showDestinations()``. Running
/// the command, choosing which destinations to keep, ordering them, and handling failures are the
/// caller's job.
public struct XcodeBuildDestination: Codable, Sendable, Hashable {
    /// The platform, such as ``XcodeBuildDestinationPlatform/iOSSimulator`` or ``XcodeBuildDestinationPlatform/macOS``.
    public let platform: XcodeBuildDestinationPlatform
    /// Human-readable device or simulator name, e.g. `"iPhone 16 Pro"`.
    public let name: String
    /// Operating system version string, e.g. `"18.2"`.
    public let os: String?
    /// Identifier reported by xcodebuild, which may be a placeholder for a generic destination.
    public let udid: String?
    /// The architecture xcodebuild reports, e.g. `"arm64"`; `nil` when the row has none.
    public let arch: String?
    /// The variant xcodebuild reports, e.g. ``XcodeBuildDestinationVariant/macCatalyst``; `nil` when
    /// the row has none, as for the Mac's native destination.
    public let variant: XcodeBuildDestinationVariant?
    /// Whether the destination targets a simulator platform.
    public var isSimulator: Bool { platform.isSimulator }
    /// Whether xcodebuild reported a generic build destination: one whose identifier is a
    /// placeholder, or one with no identifier, such as `Any Mac`.
    public var isGeneric: Bool {
        guard let udid, !udid.isEmpty else { return true }
        return udid.hasSuffix(":placeholder")
    }

    /// The typed `-destination` value for this destination.
    ///
    /// Uses ``XcodeBuildDestinationSpecifier/generic(platform:variant:)`` for generic destinations.
    /// Otherwise uses ``XcodeBuildDestinationSpecifier/id(platform:id:arch:variant:)`` with the
    /// architecture and variant, since the Mac lists several destinations under one identifier and
    /// two simulators can share a name and OS version.
    ///
    /// A value created with ``init(platform:name:os:udid:arch:variant:)`` and no `udid` is generic,
    /// so its specifier is `generic/platform=…` and leaves out the name. To select a device by name,
    /// pass ``XcodeBuildDestinationSpecifier/named(platform:name:os:)`` to
    /// ``XcodeBuildOption/destination(_:)`` instead.
    public var specifier: XcodeBuildDestinationSpecifier {
        guard !isGeneric, let udid else {
            return .generic(platform: platform, variant: variant)
        }
        return .id(platform: platform, id: udid, arch: arch, variant: variant)
    }

    /// The full xcodebuild `-destination` string for this destination.
    public var destinationString: String { specifier.value }

    /// Creates a destination value.
    ///
    /// - Parameters:
    ///   - platform: The destination platform.
    ///   - name: The device or simulator name.
    ///   - os: The OS version, if xcodebuild reports one.
    ///   - udid: The identifier xcodebuild reports; `nil` or a `:placeholder` identifier makes the
    ///     destination generic, so ``specifier`` renders `generic/platform=…` rather than the name.
    ///   - arch: The architecture, if xcodebuild reports one.
    ///   - variant: The variant, if xcodebuild reports one.
    public init(
        platform: XcodeBuildDestinationPlatform,
        name: String,
        os: String? = nil,
        udid: String? = nil,
        arch: String? = nil,
        variant: XcodeBuildDestinationVariant? = nil
    ) {
        self.platform = platform
        self.name = name
        self.os = os
        self.udid = udid
        self.arch = arch
        self.variant = variant
    }

    /// Parses `xcodebuild -showdestinations` output into typed destination values.
    ///
    /// The output is a series of lines like:
    /// ```
    ///     { platform:iOS Simulator, arch:arm64, id:..., OS:18.2, name:iPhone 16 Pro }
    ///     { platform:macOS, arch:arm64, variant:Mac Catalyst, id:..., name:My Mac }
    ///     { platform:macOS, name:Any Mac }
    /// ```
    /// Each `{ ... }` block is one destination, returned in the order xcodebuild lists them.
    /// Generic destinations are included; filter with ``isGeneric``. Blocks with an `error:` field,
    /// or without a platform and name, are skipped. The `Designed for [iPad,iPhone]` variant is
    /// returned as ``XcodeBuildDestinationVariant/designedForiPad``, a spelling a `-destination`
    /// value can hold.
    ///
    /// The function is pure: it runs nothing and logs nothing. Pass standard output, and standard
    /// error too when you want destinations from a run that exited non-zero.
    public static func parse(_ output: String) -> [XcodeBuildDestination] {
        let blockPattern = /\{([^}]+)\}/
        return output.matches(of: blockPattern).compactMap { parseBlock(String($0.output.1)) }
    }

    /// The variant spelling `-showdestinations` prints for Designed for iPad destinations.
    private static let listedDesignedForiPadVariant = "Designed for [iPad,iPhone]"

    /// Parses a single `key:value, key:value` block.
    ///
    /// Values may contain spaces and commas, so the block is split only on `, <known-key>:`.
    private static func parseBlock(_ block: String) -> XcodeBuildDestination? {
        let fieldSeparator = /,\s*(?=(?:platform|id|OS|name|variant|arch|error):)/
        var pairs: [String: String] = [:]

        for segment in block.split(separator: fieldSeparator) {
            let trimmed = segment.trimmingCharacters(in: .whitespaces)
            guard let colon = trimmed.firstIndex(of: ":") else { continue }
            let key = String(trimmed[trimmed.startIndex..<colon]).trimmingCharacters(in: .whitespaces)
            let value = String(trimmed[trimmed.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
            pairs[key] = value
        }

        guard let platform = pairs["platform"], !platform.isEmpty,
            let name = pairs["name"], !name.isEmpty,
            pairs["error"] == nil
        else { return nil }

        let variant = pairs["variant"].flatMap { value -> XcodeBuildDestinationVariant? in
            if value.isEmpty {
                return nil
            }
            return value == listedDesignedForiPadVariant ? .designedForiPad : XcodeBuildDestinationVariant(value)
        }
        return XcodeBuildDestination(
            platform: XcodeBuildDestinationPlatform(platform),
            name: name,
            os: pairs["OS"],
            udid: pairs["id"],
            arch: pairs["arch"].flatMap { $0.isEmpty ? nil : $0 },
            variant: variant
        )
    }
}
