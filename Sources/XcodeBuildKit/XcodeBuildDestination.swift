import Foundation

/// A destination listed by `xcodebuild -showdestinations`.
///
/// Obtain values with ``parse(_:)`` from the output of ``XcodeBuild/showDestinations()``. Running
/// the command, choosing which destinations to keep, and handling failures are the caller's job.
public struct XcodeBuildDestination: Codable, Sendable, Hashable {
    /// Platform identifier, e.g. `"iOS Simulator"`, `"iOS"`, `"macOS"`.
    public let platform: String
    /// Human-readable device or simulator name, e.g. `"iPhone 16 Pro"`.
    public let name: String
    /// Operating system version string, e.g. `"18.2"`.
    public let os: String?
    /// Identifier reported by xcodebuild, which may be a placeholder for a generic destination.
    public let udid: String?
    /// Whether the destination targets a simulator platform.
    public var isSimulator: Bool { platform.contains("Simulator") }
    /// Whether xcodebuild reported a generic build destination.
    public var isGeneric: Bool { udid?.hasSuffix(":placeholder") == true }

    /// The typed `-destination` value for this destination.
    ///
    /// Uses ``XcodeBuildDestinationSpecifier/generic(platform:)`` for generic destinations.
    /// Uses ``XcodeBuildDestinationSpecifier/id(platform:id:)`` when an identifier is known, since two
    /// simulators can share a name and OS version and only the identifier selects one. Without an
    /// identifier it falls back to ``XcodeBuildDestinationSpecifier/named(platform:name:os:)``.
    public var specifier: XcodeBuildDestinationSpecifier {
        if isGeneric {
            return .generic(platform: platform)
        }
        if let udid, !udid.isEmpty {
            return .id(platform: platform, id: udid)
        }
        return .named(platform: platform, name: name, os: os)
    }

    /// The full xcodebuild `-destination` string for this destination.
    public var destinationString: String { specifier.value }

    /// Creates a destination value.
    public init(platform: String, name: String, os: String? = nil, udid: String? = nil) {
        self.platform = platform
        self.name = name
        self.os = os
        self.udid = udid
    }

    /// Parses `xcodebuild -showdestinations` output into typed destination values.
    ///
    /// The output is a series of lines like:
    /// ```
    ///     { platform:iOS Simulator, id:..., OS:18.2, name:iPhone 16 Pro }
    ///     { platform:iOS, id:..., name:My iPhone }
    /// ```
    /// Each `{ ... }` block is one destination. Generic destinations are included; filter with
    /// ``isGeneric``. Blocks with an `error:` field, or without a platform and name, are skipped.
    /// Simulators sort before physical devices, each group by name.
    ///
    /// The function is pure: it runs nothing and logs nothing. Pass standard output, and standard
    /// error too when you want destinations from a run that exited non-zero.
    public static func parse(_ output: String) -> [XcodeBuildDestination] {
        let blockPattern = /\{([^}]+)\}/
        let destinations = output.matches(of: blockPattern).compactMap { parseBlock(String($0.output.1)) }
        return destinations.sorted { lhs, rhs in
            if lhs.isSimulator != rhs.isSimulator { return lhs.isSimulator }
            return lhs.name < rhs.name
        }
    }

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

        return XcodeBuildDestination(platform: platform, name: name, os: pairs["OS"], udid: pairs["id"])
    }
}
