import Foundation

/// A signal name for ``Adb/shellPkill(signal:process:)``.
public struct AdbSignal: Sendable, Equatable, Hashable {
    /// The signal name without the `SIG` prefix, e.g. `INT`, or a signal number.
    public let rawValue: String

    /// Creates a signal from a name or number the members below do not model, e.g. `AdbSignal("WINCH")`.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `HUP`.
    public static let hangup = Self("HUP")
    /// `INT`: what Ctrl-C sends; `screenrecord` finalizes its file on it.
    public static let interrupt = Self("INT")
    /// `QUIT`.
    public static let quit = Self("QUIT")
    /// `KILL`: cannot be caught.
    public static let kill = Self("KILL")
    /// `TERM`: `pkill`'s own default.
    public static let terminate = Self("TERM")
    /// `USR1`.
    public static let user1 = Self("USR1")
    /// `USR2`.
    public static let user2 = Self("USR2")
    /// `STOP`.
    public static let stop = Self("STOP")
    /// `CONT`.
    public static let `continue` = Self("CONT")
}

/// A key for ``Adb/inputKeyevent(_:press:doubleTap:async:delayMilliseconds:source:display:)``: an Android `KEYCODE_*` name or a numeric key code.
public struct AdbKeycode: Sendable, Equatable, Hashable {
    /// The value passed to `input keyevent`.
    public let rawValue: String

    /// Creates a keycode from a `KEYCODE_*` name the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a keycode from its numeric code, e.g. `3` for Home.
    public init(code: Int) {
        self.rawValue = String(code)
    }

    /// `KEYCODE_HOME`.
    public static let home = Self("KEYCODE_HOME")
    /// `KEYCODE_BACK`.
    public static let back = Self("KEYCODE_BACK")
    /// `KEYCODE_MENU`.
    public static let menu = Self("KEYCODE_MENU")
    /// `KEYCODE_ENTER`.
    public static let enter = Self("KEYCODE_ENTER")
    /// `KEYCODE_POWER`.
    public static let power = Self("KEYCODE_POWER")
    /// `KEYCODE_VOLUME_UP`.
    public static let volumeUp = Self("KEYCODE_VOLUME_UP")
    /// `KEYCODE_VOLUME_DOWN`.
    public static let volumeDown = Self("KEYCODE_VOLUME_DOWN")
    /// `KEYCODE_APP_SWITCH`: the recent-apps overview.
    public static let appSwitch = Self("KEYCODE_APP_SWITCH")
    /// `KEYCODE_DEL`: backspace.
    public static let delete = Self("KEYCODE_DEL")
    /// `KEYCODE_TAB`.
    public static let tab = Self("KEYCODE_TAB")
    /// `KEYCODE_ESCAPE`.
    public static let escape = Self("KEYCODE_ESCAPE")
    /// `KEYCODE_DPAD_UP`.
    public static let dpadUp = Self("KEYCODE_DPAD_UP")
    /// `KEYCODE_DPAD_DOWN`.
    public static let dpadDown = Self("KEYCODE_DPAD_DOWN")
    /// `KEYCODE_DPAD_LEFT`.
    public static let dpadLeft = Self("KEYCODE_DPAD_LEFT")
    /// `KEYCODE_DPAD_RIGHT`.
    public static let dpadRight = Self("KEYCODE_DPAD_RIGHT")
    /// `KEYCODE_DPAD_CENTER`.
    public static let dpadCenter = Self("KEYCODE_DPAD_CENTER")
    /// `KEYCODE_WAKEUP`.
    public static let wakeup = Self("KEYCODE_WAKEUP")
    /// `KEYCODE_SLEEP`.
    public static let sleep = Self("KEYCODE_SLEEP")
}
