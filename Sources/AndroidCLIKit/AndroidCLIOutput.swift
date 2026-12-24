import Foundation

/// The kind of component `android run --type` launches
/// (``AndroidCLI/runApp(_:device:activity:type:installOptions:useDeltaInstall:debug:)``).
public enum AndroidComponentType: String, Codable, Sendable, Equatable, Hashable, CaseIterable {
    /// `ACTIVITY`.
    case activity = "ACTIVITY"
    /// `WATCH_FACE`.
    case watchFace = "WATCH_FACE"
    /// `TILE`.
    case tile = "TILE"
    /// `COMPLICATION`.
    case complication = "COMPLICATION"
    /// `DECLARATIVE_WATCH_FACE`.
    case declarativeWatchFace = "DECLARATIVE_WATCH_FACE"
    /// `WEAR_WIDGET`.
    case wearWidget = "WEAR_WIDGET"
}

/// A window in `android layout` output, with the UI elements it shows.
///
/// `android layout` prints a JSON array of windows. Unknown fields are ignored, so newer releases
/// that add fields keep decoding. An object with none of `window-title`, `type`, `layer`, and
/// `content` is not a window, and decoding it throws.
public struct AndroidLayoutWindow: Codable, Sendable, Equatable, Hashable {
    /// The window's title (`window-title`).
    public let title: String?
    /// The window type, e.g. `APPLICATION`, `INPUT_METHOD`, or `SYSTEM` (`type`).
    public let type: String?
    /// Whether the window is active (`active`). The tool writes the key only when it is.
    public let isActive: Bool
    /// Whether the window has input focus (`focused`). The tool writes the key only when it has.
    public let isFocused: Bool
    /// The window's z-order layer (`layer`).
    public let layer: Int?
    /// The window's bounds on screen, e.g. `"[0,0][1080,2400]"` (`bounds`).
    public let bounds: String?
    /// The window's top-level elements, each with its descendants in
    /// ``AndroidLayoutElement/children`` (`content`). With `android layout --flat` every element is
    /// listed here and none has children.
    public let content: [AndroidLayoutElement]

    /// Creates a window, for example as a test fixture.
    ///
    /// - Parameters:
    ///   - title: The window's title.
    ///   - type: The window type, e.g. `APPLICATION`.
    ///   - isActive: Whether the window is active.
    ///   - isFocused: Whether the window has input focus.
    ///   - layer: The window's z-order layer.
    ///   - bounds: The window's bounds on screen, e.g. `"[0,0][1080,2400]"`.
    ///   - content: The window's top-level elements.
    public init(
        title: String? = nil,
        type: String? = nil,
        isActive: Bool = false,
        isFocused: Bool = false,
        layer: Int? = nil,
        bounds: String? = nil,
        content: [AndroidLayoutElement] = []
    ) {
        self.title = title
        self.type = type
        self.isActive = isActive
        self.isFocused = isFocused
        self.layer = layer
        self.bounds = bounds
        self.content = content
    }

    /// Decodes a window from `android layout` JSON.
    ///
    /// - Throws: `DecodingError` when the object has none of the fields that identify a window.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Every field is optional, so without this check any array of objects would decode to
        // windows with nothing on screen.
        guard [.title, .type, .layer, .content].contains(where: container.contains) else {
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: decoder.codingPath, debugDescription: "Not a window of `android layout`: no title, type, layer, or content")
            )
        }
        self.title = try container.decodeIfPresent(String.self, forKey: .title)
        self.type = try container.decodeIfPresent(String.self, forKey: .type)
        self.isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? false
        self.isFocused = try container.decodeIfPresent(Bool.self, forKey: .isFocused) ?? false
        self.layer = try container.decodeIfPresent(Int.self, forKey: .layer)
        self.bounds = try container.decodeIfPresent(String.self, forKey: .bounds)
        self.content = try container.decodeIfPresent([AndroidLayoutElement].self, forKey: .content) ?? []
    }

    /// Every element in the window, each followed by its descendants, depth first.
    public var flattenedElements: [AndroidLayoutElement] {
        content.flatMap(\.flattened)
    }

    enum CodingKeys: String, CodingKey {
        case title = "window-title"
        case type, layer, bounds, content
        case isActive = "active"
        case isFocused = "focused"
    }
}

/// A UI element in `android layout` output.
///
/// The tool leaves out a key whose value is empty, blank, or `false`. Unknown fields are ignored, so
/// newer releases that add fields keep decoding. Decoding an object whose fields are all unknown
/// throws.
public struct AndroidLayoutElement: Codable, Sendable, Equatable, Hashable {
    /// The element's class name, e.g. `android.widget.Button` (`class`).
    public let className: String?
    /// The view's resource ID, e.g. `"com.example.app:id/login"` (`resource-id`).
    public let resourceID: String?
    /// Visible text (`text`).
    public let text: String?
    /// The accessibility content description (`content-desc`).
    public let contentDescription: String?
    /// Supported interactions, e.g. `"clickable"` (`interactions`).
    public let interactions: [String]
    /// State flags, e.g. `"checked"` or `"focused"` (`state`).
    public let state: [String]
    /// Whether the element is outside the visible viewport (`off-screen`).
    public let isOffScreen: Bool
    /// Whether the element is not visible to the user (`hidden`). Only `android layout --full`
    /// includes hidden elements.
    public let isHidden: Bool
    /// Bounds on screen, e.g. `"[0,0][1080,200]"` (`bounds`).
    public let bounds: String?
    /// The center point, e.g. `"[540,100]"`, suitable for tap input (`center`).
    public let center: String?
    /// The element's child elements (`children`). Empty with `android layout --flat`.
    public let children: [AndroidLayoutElement]

    /// Creates an element, for example as a test fixture.
    ///
    /// - Parameters:
    ///   - className: The element's class name.
    ///   - resourceID: The view's resource ID.
    ///   - text: Visible text.
    ///   - contentDescription: The accessibility content description.
    ///   - interactions: Supported interactions.
    ///   - state: State flags.
    ///   - isOffScreen: Whether the element is outside the visible viewport.
    ///   - isHidden: Whether the element is not visible to the user.
    ///   - bounds: Bounds on screen, e.g. `"[0,0][1080,200]"`.
    ///   - center: The center point, e.g. `"[540,100]"`.
    ///   - children: The element's child elements.
    public init(
        className: String? = nil,
        resourceID: String? = nil,
        text: String? = nil,
        contentDescription: String? = nil,
        interactions: [String] = [],
        state: [String] = [],
        isOffScreen: Bool = false,
        isHidden: Bool = false,
        bounds: String? = nil,
        center: String? = nil,
        children: [AndroidLayoutElement] = []
    ) {
        self.className = className
        self.resourceID = resourceID
        self.text = text
        self.contentDescription = contentDescription
        self.interactions = interactions
        self.state = state
        self.isOffScreen = isOffScreen
        self.isHidden = isHidden
        self.bounds = bounds
        self.center = center
        self.children = children
    }

    /// Decodes an element from `android layout` JSON.
    ///
    /// - Throws: `DecodingError` when the object has fields and none of them is an element's.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard try !container.allKeys.isEmpty || decoder.container(keyedBy: AnyKey.self).allKeys.isEmpty else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: decoder.codingPath, debugDescription: "Not an element of `android layout`: every field is unknown"))
        }
        self.className = try container.decodeIfPresent(String.self, forKey: .className)
        self.resourceID = try container.decodeIfPresent(String.self, forKey: .resourceID)
        self.text = try container.decodeIfPresent(String.self, forKey: .text)
        self.contentDescription = try container.decodeIfPresent(String.self, forKey: .contentDescription)
        self.interactions = try container.decodeIfPresent([String].self, forKey: .interactions) ?? []
        self.state = try container.decodeIfPresent([String].self, forKey: .state) ?? []
        self.isOffScreen = try container.decodeIfPresent(Bool.self, forKey: .isOffScreen) ?? false
        self.isHidden = try container.decodeIfPresent(Bool.self, forKey: .isHidden) ?? false
        self.bounds = try container.decodeIfPresent(String.self, forKey: .bounds)
        self.center = try container.decodeIfPresent(String.self, forKey: .center)
        self.children = try container.decodeIfPresent([AndroidLayoutElement].self, forKey: .children) ?? []
    }

    /// This element followed by its descendants, depth first.
    public var flattened: [AndroidLayoutElement] {
        [self] + children.flatMap(\.flattened)
    }

    enum CodingKeys: String, CodingKey {
        case className = "class"
        case resourceID = "resource-id"
        case text
        case contentDescription = "content-desc"
        case interactions, state, bounds, center, children
        case isOffScreen = "off-screen"
        case isHidden = "hidden"
    }

    /// Any field name, to tell an empty object from one with only unknown fields.
    private struct AnyKey: CodingKey {
        let stringValue: String
        let intValue: Int? = nil

        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }
}

/// Parsers for AndroidCLI output.
public enum AndroidCLIOutputParser {
    /// Decodes `android layout` JSON into its windows.
    ///
    /// ```swift
    /// let windows = try AndroidCLIOutputParser.layoutWindows(from: json)
    /// let signIn = windows.flatMap(\.flattenedElements).first { $0.text == "Sign in" }
    /// ```
    ///
    /// - Throws: `DecodingError` when `json` is not a list of windows, so output in another shape is
    ///   never mistaken for an empty screen.
    public static func layoutWindows(from json: String) throws -> [AndroidLayoutWindow] {
        try JSONDecoder().decode([AndroidLayoutWindow].self, from: Data(json.utf8))
    }

    /// Parses `key: value` lines (e.g. `android info`) into a dictionary. Only the first `:` splits
    /// a line, so values containing colons (paths, URLs) are preserved; lines without `:` are skipped.
    public static func keyValues(from output: String) -> [String: String] {
        output.split(separator: "\n").reduce(into: [:]) { result, line in
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { return }
            result[String(parts[0]).trimmingCharacters(in: .whitespaces)] =
                String(parts[1]).trimmingCharacters(in: .whitespaces)
        }
    }
}
