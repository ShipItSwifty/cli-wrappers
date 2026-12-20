import Foundation
internal import WrapperSupport

/// What ``Adb/getprop(_:defaultValue:detail:)`` prints instead of property values.
public enum AdbPropertyDetail: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `-T`: property types.
    case types = "-T"
    /// `-Z`: SELinux property contexts.
    case contexts = "-Z"
}

/// A settings provider namespace.
public enum AdbSettingsNamespace: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `system`.
    case system
    /// `secure`.
    case secure
    /// `global`.
    case global
}

/// What ``Adb/settingsReset(_:target:user:)`` resets the namespace to.
public enum AdbSettingsResetTarget: Sendable, Equatable, Hashable {
    /// `<package>`: the settings this package set.
    case package(String)
    /// `untrusted_defaults`.
    case untrustedDefaults
    /// `untrusted_clear`.
    case untrustedClear
    /// `trusted_defaults`.
    case trustedDefaults

    /// The argument this target renders.
    public var rawValue: String {
        switch self {
        case .package(let package): package
        case .untrustedDefaults: "untrusted_defaults"
        case .untrustedClear: "untrusted_clear"
        case .trustedDefaults: "trusted_defaults"
        }
    }
}

/// An input device source for the `input` commands.
public struct AdbInputSource: Sendable, Equatable, Hashable {
    /// The source name `input` takes.
    public let rawValue: String

    /// Creates a source the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `touchnavigation`.
    public static let touchNavigation = Self("touchnavigation")
    /// `touchscreen`: the default for tap, swipe, drag-and-drop, and motion events.
    public static let touchscreen = Self("touchscreen")
    /// `joystick`.
    public static let joystick = Self("joystick")
    /// `stylus`.
    public static let stylus = Self("stylus")
    /// `touchpad`.
    public static let touchpad = Self("touchpad")
    /// `gamepad`.
    public static let gamepad = Self("gamepad")
    /// `dpad`.
    public static let dpad = Self("dpad")
    /// `mouse`.
    public static let mouse = Self("mouse")
    /// `keyboard`: the default for text, key events, and key combinations.
    public static let keyboard = Self("keyboard")
    /// `trackball`: the default for press and roll.
    public static let trackball = Self("trackball")
    /// `rotaryencoder`: the default for scroll.
    public static let rotaryEncoder = Self("rotaryencoder")
}

/// How long ``Adb/inputKeyevent(_:press:doubleTap:async:delayMilliseconds:source:display:)``
/// holds the key down.
public enum AdbKeyPress: Sendable, Equatable, Hashable {
    /// `--longpress`.
    case longPress
    /// `--duration <milliseconds>`.
    case duration(milliseconds: Int)

    /// The arguments this press renders.
    public var arguments: [String] {
        switch self {
        case .longPress: ["--longpress"]
        case .duration(let milliseconds): ["--duration", String(milliseconds)]
        }
    }
}

/// A motion event action for ``Adb/inputMotionEvent(_:x:y:source:display:)``.
public enum AdbMotionAction: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `DOWN`.
    case down = "DOWN"
    /// `UP`.
    case up = "UP"
    /// `MOVE`.
    case move = "MOVE"
    /// `CANCEL`.
    case cancel = "CANCEL"
}

/// An axis value for ``Adb/inputScroll(position:axes:source:display:)``, rendered as
/// `--axis <axis>,<value>`.
public struct AdbInputAxisValue: Sendable, Equatable, Hashable {
    /// The `MotionEvent` axis name without its `AXIS_` prefix.
    public let axis: String
    /// The axis value.
    public let value: Double

    /// Creates an axis value; `axis` is a `MotionEvent` axis name without `AXIS_`, e.g. `X`.
    public init(axis: String, value: Double) {
        self.axis = axis
        self.value = value
    }

    /// `SCROLL`.
    public static func scroll(_ value: Double) -> Self { Self(axis: "SCROLL", value: value) }
    /// `HSCROLL`.
    public static func horizontalScroll(_ value: Double) -> Self { Self(axis: "HSCROLL", value: value) }
    /// `VSCROLL`.
    public static func verticalScroll(_ value: Double) -> Self { Self(axis: "VSCROLL", value: value) }

    /// The arguments this axis value renders, the value without an exponent.
    public var arguments: [String] {
        ["--axis", "\(axis),\(fixedNotation(value))"]
    }
}

/// A display size for ``Adb/wmSize(_:display:)``.
public enum AdbDisplaySize: Sendable, Equatable, Hashable {
    /// `reset`: the physical size.
    case reset
    /// `<width>x<height>` in pixels.
    case pixels(width: Int, height: Int)
    /// `<width>dpx<height>dp` in density-independent pixels.
    case dp(width: Int, height: Int)

    /// The argument this size renders.
    public var rawValue: String {
        switch self {
        case .reset: "reset"
        case .pixels(let width, let height): "\(width)x\(height)"
        case .dp(let width, let height): "\(width)dpx\(height)dp"
        }
    }
}

/// A display density for ``Adb/wmDensity(_:display:uniqueID:)``.
public enum AdbDisplayDensity: Sendable, Equatable, Hashable {
    /// `reset`: the physical density.
    case reset
    /// The density in dots per inch.
    case dpi(Int)

    /// The argument this density renders.
    public var rawValue: String {
        switch self {
        case .reset: "reset"
        case .dpi(let dpi): String(dpi)
        }
    }
}

/// A display scaling mode for ``Adb/wmScaling(_:display:)``.
public enum AdbDisplayScaling: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `off`.
    case off
    /// `auto`.
    case auto
}

/// A display rotation, as `Surface.ROTATION_*`.
public enum AdbRotation: Int, Sendable, Equatable, Hashable, CaseIterable {
    /// `0`: the natural orientation.
    case rotation0 = 0
    /// `1`: 90 degrees.
    case rotation90 = 1
    /// `2`: 180 degrees.
    case rotation180 = 2
    /// `3`: 270 degrees.
    case rotation270 = 3
}

/// The user rotation setting for ``Adb/wmUserRotation(_:display:)``.
public enum AdbUserRotation: Sendable, Equatable, Hashable {
    /// `free`: follow the sensor.
    case free
    /// `lock [<rotation>]`: lock, at `rotation` or at the current rotation when `nil`.
    case lock(AdbRotation? = nil)

    /// The arguments this setting renders.
    public var arguments: [String] {
        switch self {
        case .free: ["free"]
        case .lock(let rotation): ["lock"] + (rotation.map { [String($0.rawValue)] } ?? [])
        }
    }
}

/// A fixed-to-user-rotation mode for ``Adb/wmFixedToUserRotation(_:display:)``.
public enum AdbFixedToUserRotation: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `enabled`.
    case enabled
    /// `disabled`.
    case disabled
    /// `default`.
    case `default`
    /// `enabled_if_no_auto_rotation`.
    case enabledIfNoAutoRotation = "enabled_if_no_auto_rotation"
}

/// What ``Adb/dumpsys(_:timeout:priority:mode:proto:)`` dumps.
public enum AdbDumpsysTarget: Sendable, Equatable, Hashable {
    /// Every service.
    case all
    /// `-l`: list the services without dumping them.
    case list
    /// `--skip <services>`: every service but these.
    case allExcept([String])
    /// `<service> [<argument>...]`: one service, with the arguments that service takes.
    case service(String, arguments: [String] = [])

    /// The arguments this target renders.
    public var arguments: [String] {
        switch self {
        case .all: []
        case .list: ["-l"]
        case .allExcept(let services): ["--skip", services.joined(separator: ",")]
        case .service(let service, let arguments): [service] + arguments
        }
    }
}

/// How long ``Adb/dumpsys(_:timeout:priority:mode:proto:)`` waits for each service.
public enum AdbDumpsysTimeout: Sendable, Equatable, Hashable {
    /// `-t <seconds>`.
    case seconds(Int)
    /// `-T <milliseconds>`.
    case milliseconds(Int)

    /// The arguments this timeout renders.
    public var arguments: [String] {
        switch self {
        case .seconds(let seconds): ["-t", String(seconds)]
        case .milliseconds(let milliseconds): ["-T", String(milliseconds)]
        }
    }
}

/// A service priority for ``Adb/dumpsys(_:timeout:priority:mode:proto:)``.
public enum AdbDumpsysPriority: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `CRITICAL`.
    case critical = "CRITICAL"
    /// `HIGH`.
    case high = "HIGH"
    /// `NORMAL`.
    case normal = "NORMAL"
}

/// What ``Adb/dumpsys(_:timeout:priority:mode:proto:)`` prints for each service.
public enum AdbDumpsysMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--clients`: client PIDs.
    case clients = "--clients"
    /// `--dump`: the service's own dump, `dumpsys`'s default.
    case dump = "--dump"
    /// `--pid`: the service's PID.
    case pid = "--pid"
    /// `--thread`: thread usage.
    case thread = "--thread"
    /// `--stability`: binder stability information.
    case stability = "--stability"
}

/// Values accepted by ``Adb/cmdUimodeNight(_:)``.
public enum AdbUimodeNight: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Dark mode (`yes`).
    case yes
    /// Light mode (`no`).
    case no
    /// System auto (`auto`).
    case auto
    /// Dark mode on a custom schedule (`custom_schedule`). Older Android releases reject it.
    case customSchedule = "custom_schedule"
    /// Dark mode at bedtime (`custom_bedtime`). Older Android releases reject it.
    case customBedtime = "custom_bedtime"
}

/// The schedule boundary ``Adb/cmdUimodeTime(_:time:)`` sets.
public enum AdbUimodeTimeBoundary: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `start`.
    case start
    /// `end`.
    case end
}
