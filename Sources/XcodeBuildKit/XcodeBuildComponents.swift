/// A platform name passed to `xcodebuild -downloadPlatform` or `-prepareDeviceSupport -platform`.
///
/// `xcodebuild -help` lists `iOS`, `watchOS`, `tvOS`, and `visionOS` for `-downloadPlatform`, and
/// gives `iOS` and `macOS` as examples for `-platform`. The set grows with Xcode releases, so
/// ``init(_:)`` takes any other name.
public struct XcodeBuildPlatform: Sendable, Equatable, Hashable {
    /// The platform name passed to `xcodebuild`.
    public let rawValue: String

    /// Creates a platform the static members do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `iOS`.
    public static let iOS = Self("iOS")
    /// `watchOS`.
    public static let watchOS = Self("watchOS")
    /// `tvOS`.
    public static let tvOS = Self("tvOS")
    /// `visionOS`.
    public static let visionOS = Self("visionOS")
    /// `macOS`: valid for device support, not for `-downloadPlatform`.
    public static let macOS = Self("macOS")
}

/// The simulator runtime architecture passed to `xcodebuild -architectureVariant`.
public enum XcodeBuildArchitectureVariant: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `universal`.
    case universal
    /// `arm64`.
    case arm64
}

/// A component type passed to `xcodebuild -downloadComponent`, `-importComponent`,
/// `-deleteComponent`, or `-showComponent`.
///
/// `xcodebuild -help` lists `metaltoolchain` and `devicesupport` as the supported components. The
/// set grows with Xcode releases, so ``init(_:)`` takes any other name.
public struct XcodeBuildComponent: Sendable, Equatable, Hashable {
    /// The component type passed to `xcodebuild`.
    public let rawValue: String

    /// Creates a component the static members do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `metaltoolchain`: the Metal toolchain.
    public static let metalToolchain = Self("metaltoolchain")
    /// `devicesupport`: device support files.
    public static let deviceSupport = Self("devicesupport")
}
