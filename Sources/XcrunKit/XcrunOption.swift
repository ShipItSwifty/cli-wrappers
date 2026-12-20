import Foundation

/// A typed `xcrun` option and its raw arguments. Options modify how `xcrun` finds a tool; what it
/// does (run or find a tool, print an SDK value) is an operation on ``Xcrun``.
public struct XcrunOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--verbose`: verbose logging output.
    public static let verbose = Self("--verbose")
    /// `--log`: print the command to be executed before running a tool.
    public static let log = Self("--log")
    /// `--no-cache`: do not use the lookup cache.
    public static let noCache = Self("--no-cache")
    /// `--kill-cache`: invalidate all existing cache entries.
    public static let killCache = Self("--kill-cache")

    /// `--sdk <name>`: find the tool for the given SDK, such as `iphoneos`.
    public static func sdk(_ name: String) -> Self {
        Self("--sdk", name)
    }

    /// `--toolchain <name>`: find the tool for the given toolchain.
    public static func toolchain(_ name: String) -> Self {
        Self("--toolchain", name)
    }
}
