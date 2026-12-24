import Foundation
internal import WrapperSupport

// MARK: - Input commands
//
// `android input` targets UI elements with an `AndroidCLISelector`. The `input` group's `--device`
// option renders before the subcommand.

extension AndroidCLI {

    /// **Mutating**: `android input [--device=<serial>] tap [options] <selector>` — Tap the center
    /// of the UI element matching a selector.
    ///
    /// ```swift
    /// let tap = cli.inputTap(selector: .text("Sign in").and(.clickable()), device: "emulator-5554")
    /// ```
    ///
    /// - Parameters:
    ///   - selector: The selector of the element to tap.
    ///   - device: Pass `--device` with the target serial.
    ///   - match: Pass `--match` to choose what happens when several elements match. The tool
    ///     defaults to ``AndroidCLIInputMatch/single``, which fails.
    ///   - wait: Pass `--wait` with the longest time, in milliseconds, to wait for the element to
    ///     appear.
    public func inputTap(
        selector: AndroidCLISelector,
        device: String? = nil,
        match: AndroidCLIInputMatch? = nil,
        wait: Int? = nil
    ) -> Self {
        var args = inputArguments(command: "tap", device: device)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        args.append(selector.rawValue)
        return operation(args.arguments)
    }

    /// **Mutating**: `android input [--device=<serial>] text [options] -- <string> <selector>` —
    /// Replace the text of the UI element matching a selector.
    ///
    /// `--` keeps text that starts with `-` from being read as an option.
    ///
    /// - Parameters:
    ///   - text: The text to type. It replaces the element's existing text.
    ///   - selector: The selector of the input element.
    ///   - device: Pass `--device` with the target serial.
    ///   - submit: Pass `--submit` to press Enter after typing.
    ///   - match: Pass `--match` to choose what happens when several elements match.
    ///   - wait: Pass `--wait` with the longest time, in milliseconds, to wait for the element to
    ///     appear.
    public func inputText(
        _ text: String,
        selector: AndroidCLISelector,
        device: String? = nil,
        submit: Bool = false,
        match: AndroidCLIInputMatch? = nil,
        wait: Int? = nil
    ) -> Self {
        var args = inputArguments(command: "text", device: device)
        args.flag("--submit", submit)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        return operation(args.arguments, passthrough: [text, selector.rawValue], sensitive: [text])
    }

    /// **Mutating**: `android input [--device=<serial>] scroll [options] <selector>` — Scroll a
    /// container element, optionally until another element appears.
    ///
    /// - Parameters:
    ///   - selector: The selector of the container to scroll.
    ///   - device: Pass `--device` with the target serial.
    ///   - direction: Pass `--dir` with the direction to scroll.
    ///   - until: Pass `--until` with the selector of an element to scroll to.
    ///   - amount: Pass `--amount` with the scroll distance as a fraction of the container size,
    ///     greater than `0` and at most `1`.
    ///   - speed: Pass `--speed` with each gesture's speed in pixels per second.
    ///   - match: Pass `--match` to choose what happens when several elements match.
    ///   - wait: Pass `--wait` with the longest time, in milliseconds, to wait for the target to
    ///     appear.
    public func inputScroll(
        selector: AndroidCLISelector,
        device: String? = nil,
        direction: AndroidCLIInputDirection? = nil,
        until: AndroidCLISelector? = nil,
        amount: Double? = nil,
        speed: Int? = nil,
        match: AndroidCLIInputMatch? = nil,
        wait: Int? = nil
    ) -> Self {
        var args = inputArguments(command: "scroll", device: device)
        args.equalsOption("--dir", direction?.rawValue)
        args.equalsOption("--until", until?.rawValue)
        args.equalsOption("--amount", amount)
        args.equalsOption("--speed", speed)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        args.append(selector.rawValue)
        return operation(args.arguments)
    }

    /// **Mutating**: `android input [--device=<serial>] swipe [options] <selector>` — Swipe from
    /// the UI element matching a selector.
    ///
    /// - Parameters:
    ///   - selector: The selector of the element to swipe from.
    ///   - device: Pass `--device` with the target serial.
    ///   - direction: Pass `--dir` with the direction to swipe.
    ///   - distance: Pass `--distance` with the swipe distance as a fraction of the screen size,
    ///     greater than `0` and at most `1`.
    ///   - speed: Pass `--speed` with the swipe speed in pixels per second.
    ///   - match: Pass `--match` to choose what happens when several elements match.
    ///   - wait: Pass `--wait` with the longest time, in milliseconds, to wait for the element to
    ///     appear.
    public func inputSwipe(
        selector: AndroidCLISelector,
        device: String? = nil,
        direction: AndroidCLIInputDirection? = nil,
        distance: Double? = nil,
        speed: Int? = nil,
        match: AndroidCLIInputMatch? = nil,
        wait: Int? = nil
    ) -> Self {
        var args = inputArguments(command: "swipe", device: device)
        args.equalsOption("--dir", direction?.rawValue)
        args.equalsOption("--distance", distance)
        args.equalsOption("--speed", speed)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        args.append(selector.rawValue)
        return operation(args.arguments)
    }

    /// **Mutating**: `android input [--device=<serial>] key [--alt] [--ctrl] [--shift] <key>` — Press
    /// a hardware button, navigation key, or Android keycode.
    ///
    /// - Parameters:
    ///   - key: The key to press.
    ///   - device: Pass `--device` with the target serial.
    ///   - alt: Pass `--alt` to hold Alt.
    ///   - ctrl: Pass `--ctrl` to hold Ctrl.
    ///   - shift: Pass `--shift` to hold Shift.
    public func inputKey(
        _ key: AndroidCLIInputKey,
        device: String? = nil,
        alt: Bool = false,
        ctrl: Bool = false,
        shift: Bool = false
    ) -> Self {
        var args = inputArguments(command: "key", device: device)
        args.flag("--alt", alt)
        args.flag("--ctrl", ctrl)
        args.flag("--shift", shift)
        args.append(key.rawValue)
        return operation(args.arguments)
    }

    private func inputArguments(command: String, device: String?) -> ArgumentList {
        var args = ArgumentList(["input"])
        args.equalsOption("--device", device)
        args.append(command)
        return args
    }
}

/// A UI element selector for `android input`: comma-separated `key=value` conditions an element
/// must all satisfy, matched against the device's accessibility node tree.
///
/// The string factories match a case-insensitive substring of the field, as a plain selector value
/// does. The tool cuts a plain value at the first comma, trims spaces around it, reads a value that
/// starts with `/` as a regular expression, and reads `*` as "any non-empty value", so a value with a
/// comma, leading or trailing whitespace, a leading `/`, or that is exactly `*` is rendered instead
/// as an escaped, case-insensitive `/…/i` regular expression that matches the same text:
///
/// ```swift
/// let login = AndroidCLISelector.id("com.example.app:id/login").and(.clickable())
/// let price = AndroidCLISelector.text("1,299")
/// ```
///
/// `login` renders `id=com.example.app:id/login,clickable=true` and `price` renders
/// `text=/1,299/i`. Use ``init(_:)`` for a selector the factories do not model, such as
/// `text=/^Item [0-9]+$/` or `desc=*`.
public struct AndroidCLISelector: Sendable, Equatable, Hashable {
    /// The selector passed to `android input`.
    public let rawValue: String

    /// Creates a selector from its raw text, passed unchanged, e.g. `text=/^Submit$/`.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `text=<value>`: the element's visible text contains `value`, ignoring case.
    ///
    /// - Parameter value: The text to look for.
    public static func text(_ value: String) -> Self {
        field("text", value)
    }

    /// `id=<value>`: the element's view resource ID contains `value`, ignoring case, e.g. `login`
    /// or `com.example.app:id/login`.
    ///
    /// - Parameter value: The resource ID, or part of it, to look for.
    public static func id(_ value: String) -> Self {
        field("id", value)
    }

    /// `class=<value>`: the element's class name contains `value`, ignoring case, e.g. `Button` or
    /// `android.widget.Button`.
    ///
    /// - Parameter value: The class name, or part of it, to look for.
    public static func className(_ value: String) -> Self {
        field("class", value)
    }

    /// `desc=<value>`: the element's accessibility content description contains `value`, ignoring
    /// case.
    ///
    /// - Parameter value: The content description, or part of it, to look for.
    public static func desc(_ value: String) -> Self {
        field("desc", value)
    }

    /// `clickable=<value>`: whether the element can be clicked.
    ///
    /// - Parameter value: The required value.
    public static func clickable(_ value: Bool = true) -> Self {
        Self("clickable=\(value)")
    }

    /// `scrollable=<value>`: whether the element is a scrollable container.
    ///
    /// - Parameter value: The required value.
    public static func scrollable(_ value: Bool = true) -> Self {
        Self("scrollable=\(value)")
    }

    /// `checkable=<value>`: whether the element can be checked or toggled.
    ///
    /// - Parameter value: The required value.
    public static func checkable(_ value: Bool = true) -> Self {
        Self("checkable=\(value)")
    }

    /// `focusable=<value>`: whether the element can receive focus.
    ///
    /// - Parameter value: The required value.
    public static func focusable(_ value: Bool = true) -> Self {
        Self("focusable=\(value)")
    }

    /// `longclickable=<value>`: whether the element supports long clicks.
    ///
    /// - Parameter value: The required value.
    public static func longClickable(_ value: Bool = true) -> Self {
        Self("longclickable=\(value)")
    }

    /// `checked=<value>`: whether the element is checked.
    ///
    /// - Parameter value: The required value.
    public static func checked(_ value: Bool = true) -> Self {
        Self("checked=\(value)")
    }

    /// `focused=<value>`: whether the element has focus.
    ///
    /// - Parameter value: The required value.
    public static func focused(_ value: Bool = true) -> Self {
        Self("focused=\(value)")
    }

    /// `selected=<value>`: whether the element is selected.
    ///
    /// - Parameter value: The required value.
    public static func selected(_ value: Bool = true) -> Self {
        Self("selected=\(value)")
    }

    /// A selector that requires this selector's conditions and `other`'s, joined with a comma.
    ///
    /// - Parameter other: The conditions to add.
    public func and(_ other: Self) -> Self {
        Self("\(rawValue),\(other.rawValue)")
    }

    private static func field(_ key: String, _ value: String) -> Self {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let isPlain = !value.contains(",") && trimmed == value && !value.hasPrefix("/") && value != "*"
        return Self(isPlain ? "\(key)=\(value)" : "\(key)=/\(escapedPattern(value))/i")
    }

    private static func escapedPattern(_ value: String) -> String {
        value.reduce(into: "") { result, character in
            if "\\^$.|?*+()[]{}/".contains(character) {
                result.append("\\")
            }
            result.append(character)
        }
    }
}

/// What `android input` does when a selector matches several elements (`--match`).
public enum AndroidCLIInputMatch: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `single`: fail and list the matches. The tool's default.
    case single
    /// `first`: act on the first match in the UI hierarchy.
    case first
}

/// A gesture direction for `android input scroll` and `android input swipe` (`--dir`).
public enum AndroidCLIInputDirection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `up`.
    case up
    /// `down`.
    case down
    /// `left`.
    case left
    /// `right`.
    case right
}

/// A key for ``AndroidCLI/inputKey(_:device:alt:ctrl:shift:)``: a key name or an Android keycode.
public struct AndroidCLIInputKey: Sendable, Equatable, Hashable {
    /// The value passed to `android input key`.
    public let rawValue: String

    /// Creates a key the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a key from its integer Android keycode, e.g. `3` for Home.
    public init(code: Int) {
        self.rawValue = String(code)
    }

    /// `back`.
    public static let back = Self("back")
    /// `home`.
    public static let home = Self("home")
    /// `recents`: the recent-apps overview.
    public static let recents = Self("recents")
    /// `power`.
    public static let power = Self("power")
    /// `volume-up`.
    public static let volumeUp = Self("volume-up")
    /// `volume-down`.
    public static let volumeDown = Self("volume-down")
    /// `enter`.
    public static let enter = Self("enter")
    /// `tab`.
    public static let tab = Self("tab")
    /// `esc`.
    public static let escape = Self("esc")
}
