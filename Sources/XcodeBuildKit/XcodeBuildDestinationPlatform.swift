/// The platform of an `xcodebuild` destination: the `platform` key of a `-destination` value and of a
/// `-showdestinations` row.
///
/// The set grows with Xcode releases, so ``init(_:)`` takes any other name. This is a different
/// value set from ``XcodeBuildPlatform``, which names the platforms `-downloadPlatform` accepts.
public struct XcodeBuildDestinationPlatform: Sendable, Equatable, Hashable, Codable {
    /// The platform name as `xcodebuild` spells it, such as `iOS Simulator`.
    public let rawValue: String

    /// Creates a platform the static members do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Decodes a platform from its name.
    public init(from decoder: any Decoder) throws {
        self.rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    /// Encodes the platform as its name.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// Whether this is a simulator platform: its name ends in ` Simulator`.
    public var isSimulator: Bool { rawValue.hasSuffix(" Simulator") }

    /// `iOS`: a physical iPhone or iPad.
    public static let iOS = Self("iOS")
    /// `iOS Simulator`.
    public static let iOSSimulator = Self("iOS Simulator")
    /// `macOS`: the Mac, including its Mac Catalyst, DriverKit, and Designed for iPad variants.
    public static let macOS = Self("macOS")
    /// `tvOS`: a physical Apple TV.
    public static let tvOS = Self("tvOS")
    /// `tvOS Simulator`.
    public static let tvOSSimulator = Self("tvOS Simulator")
    /// `watchOS`: a physical Apple Watch.
    public static let watchOS = Self("watchOS")
    /// `watchOS Simulator`.
    public static let watchOSSimulator = Self("watchOS Simulator")
    /// `visionOS`: a physical Apple Vision Pro.
    public static let visionOS = Self("visionOS")
    /// `visionOS Simulator`.
    public static let visionOSSimulator = Self("visionOS Simulator")
    /// `DriverKit`: the generic DriverKit host.
    public static let driverKit = Self("DriverKit")
}

/// The variant of an `xcodebuild` destination: the `variant` key of a `-destination` value and of a
/// `-showdestinations` row, which tells apart the ways one Mac can run a product.
///
/// The set grows with Xcode releases, so ``init(_:)`` takes any other value. A `-destination` value
/// cannot contain a comma, so use a spelling without one.
public struct XcodeBuildDestinationVariant: Sendable, Equatable, Hashable, Codable {
    /// The variant as passed in a `-destination` value, such as `Mac Catalyst`.
    public let rawValue: String

    /// Creates a variant the static members do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Decodes a variant from its value.
    public init(from decoder: any Decoder) throws {
        self.rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    /// Encodes the variant as its value.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// `Mac Catalyst`: an iPad app built for the Mac with Mac Catalyst.
    public static let macCatalyst = Self("Mac Catalyst")
    /// `DriverKit`: a driver for the Mac.
    public static let driverKit = Self("DriverKit")
    /// `Designed for iPad`: an iPhone or iPad app running unmodified on an Apple silicon Mac.
    ///
    /// `-showdestinations` lists this variant as `Designed for [iPad,iPhone]`, which a
    /// `-destination` value cannot hold because of its comma; `xcodebuild` accepts
    /// `Designed for iPad` for the same destination. ``XcodeBuildDestination/parse(_:)`` returns
    /// this value for such rows.
    public static let designedForiPad = Self("Designed for iPad")
}
