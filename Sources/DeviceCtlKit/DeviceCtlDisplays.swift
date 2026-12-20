import Foundation

/// The kind of a display in `device info displays`.
public enum DeviceCtlDisplayType: Sendable, Equatable, Hashable {
    /// `{"integrated": {}}`: a display built into the device.
    case integrated
    /// `{"external": …}`: a connected external display.
    case external
    /// Any other kind devicectl reports, keyed by the single member name it uses.
    case other(String)
}

extension DeviceCtlDisplayType: Decodable {
    private struct Key: CodingKey {
        let stringValue: String
        let intValue: Int? = nil
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    /// Decodes a display type from devicectl's single-member object.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        guard let key = container.allKeys.first else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "A display type has no member."))
        }
        switch key.stringValue {
        case "integrated": self = .integrated
        case "external": self = .external
        default: self = .other(key.stringValue)
        }
    }
}

/// A width and height in pixels, decoded from devicectl's `[width, height]` array.
public struct DeviceCtlDisplaySize: Sendable, Equatable, Hashable, Decodable {
    /// The width.
    public let width: Double
    /// The height.
    public let height: Double

    /// Creates a size.
    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }

    /// Decodes a size from devicectl's two-member `[width, height]` array.
    public init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let width = try container.decode(Double.self)
        let height = try container.decode(Double.self)
        guard container.isAtEnd else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "A display size has more than two members."))
        }
        self.init(width: width, height: height)
    }
}

/// One display from `device info displays`.
///
/// Every flag is optional because devicectl omits keys it does not report: a single-display
/// simulator omits `active`, so ``active`` is `nil` there and never `false`. Treat `nil` as
/// "not reported", not as "off".
public struct DeviceCtlDisplay: Sendable, Equatable, Hashable, Decodable {
    /// The id that `--display` and `--display-unique-id` options take.
    public let uniqueID: String?
    /// The numeric display id.
    public let displayID: Int?
    /// The display name, e.g. `LCD`.
    public let name: String?
    /// Whether devicectl marks this the primary display; `nil` when the key is absent.
    public let primary: Bool?
    /// Whether the display is active (showing content); `nil` when the key is absent.
    public let active: Bool?
    /// The display's backlight state, e.g. `activeOn`.
    public let backlightState: String?
    /// Whether the display is integrated, external, or another kind.
    public let type: DeviceCtlDisplayType?
    /// The native resolution in pixels.
    public let nativeSize: DeviceCtlDisplaySize?
    /// The ratio of pixels to points.
    public let pointScale: Double?
    /// The current orientation, e.g. `rot0`.
    public let currentOrientation: String?

    /// Creates a display.
    public init(
        uniqueID: String? = nil, displayID: Int? = nil, name: String? = nil, primary: Bool? = nil, active: Bool? = nil,
        backlightState: String? = nil, type: DeviceCtlDisplayType? = nil, nativeSize: DeviceCtlDisplaySize? = nil,
        pointScale: Double? = nil, currentOrientation: String? = nil
    ) {
        self.uniqueID = uniqueID
        self.displayID = displayID
        self.name = name
        self.primary = primary
        self.active = active
        self.backlightState = backlightState
        self.type = type
        self.nativeSize = nativeSize
        self.pointScale = pointScale
        self.currentOrientation = currentOrientation
    }

    private enum CodingKeys: String, CodingKey {
        case uniqueID = "uniqueId"
        case displayID = "displayId"
        case name, primary, active, backlightState, type, nativeSize, pointScale, currentOrientation
    }
}

/// The `--json-output` document of `device info displays`.
///
/// ```swift
/// let displays = try DeviceCtlDisplays(jsonOutput: Data(output.stdout.utf8))
/// let active = displays.displays.filter { $0.active == true }
/// ```
///
/// `--stream` prints human-readable text, not JSON, so this type decodes only the one-shot form.
public struct DeviceCtlDisplays: Sendable, Equatable, Hashable {
    /// The device-wide backlight state, e.g. `activeOn`.
    public let backlightState: String?
    /// The displays, in the order devicectl reports them.
    public let displays: [DeviceCtlDisplay]

    /// The displays that report `active == true`. A display with no `active` key is not included.
    public var activeDisplays: [DeviceCtlDisplay] { displays.filter { $0.active == true } }

    /// Creates a result.
    public init(backlightState: String? = nil, displays: [DeviceCtlDisplay] = []) {
        self.backlightState = backlightState
        self.displays = displays
    }

    /// Decodes the document devicectl writes for `device info displays --json-output`.
    ///
    /// - Throws: A `DecodingError` when the data is not that document, including a failed run whose
    ///   JSON carries an `error` instead of a `result`.
    public init(jsonOutput data: Data) throws {
        let envelope = try JSONDecoder().decode(Envelope.self, from: data)
        self.init(backlightState: envelope.result.backlightState, displays: envelope.result.displays ?? [])
    }

    private struct Envelope: Decodable {
        struct Result: Decodable {
            let backlightState: String?
            let displays: [DeviceCtlDisplay]?
        }
        let result: Result
    }
}
