import Foundation
internal import WrapperSupport

// MARK: - Input commands
//
// `android input` targets UI elements with a selector: comma-separated `key=value` (or `key:value`)
// pairs matched against the accessibility node tree, e.g. `text=Submit` or
// `id=submit_btn,class=Button,clickable=true`. String fields (`text`, `id`, `class`, `desc`) match
// case-insensitive substrings, or a regular expression wrapped in slashes; boolean fields
// (`clickable`, `scrollable`, `checkable`, `focusable`, `longclickable`, `checked`, `focused`,
// `selected`) take `true` or `false`. The `input` group's `--device` option renders before the
// subcommand.

extension AndroidCLI {

    /// **Mutating**: `android input [--device=<serial>] tap [options] <target>` — Tap the center of
    /// the UI element matching a selector.
    ///
    /// - Parameters:
    ///   - target: The selector of the element to tap.
    ///   - device: Pass `--device` with the target serial.
    ///   - match: Pass `--match` to choose what happens when several elements match. The tool
    ///     defaults to ``AndroidCLIInputMatch/single``, which fails.
    ///   - wait: Pass `--wait` with the longest time, in milliseconds, to wait for the element to
    ///     appear.
    public func inputTap(target: String, device: String? = nil, match: AndroidCLIInputMatch? = nil, wait: Int? = nil) -> Self {
        var args = inputArguments(command: "tap", device: device)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        args.append(target)
        return operation(args.arguments)
    }

    /// **Mutating**: `android input [--device=<serial>] text [options] <string> <selector>` — Replace
    /// the text of the UI element matching a selector.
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
        selector: String,
        device: String? = nil,
        submit: Bool = false,
        match: AndroidCLIInputMatch? = nil,
        wait: Int? = nil
    ) -> Self {
        var args = inputArguments(command: "text", device: device)
        args.flag("--submit", submit)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        args.append(contentsOf: [text, selector])
        return operation(args.arguments)
    }

    /// **Mutating**: `android input [--device=<serial>] scroll [options] <target>` — Scroll a
    /// container element, optionally until another element appears.
    ///
    /// - Parameters:
    ///   - target: The selector of the container to scroll.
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
        target: String,
        device: String? = nil,
        direction: AndroidCLIInputDirection? = nil,
        until: String? = nil,
        amount: Double? = nil,
        speed: Int? = nil,
        match: AndroidCLIInputMatch? = nil,
        wait: Int? = nil
    ) -> Self {
        var args = inputArguments(command: "scroll", device: device)
        args.equalsOption("--dir", direction?.rawValue)
        args.equalsOption("--until", until)
        args.equalsOption("--amount", amount)
        args.equalsOption("--speed", speed)
        args.equalsOption("--match", match?.rawValue)
        args.equalsOption("--wait", wait)
        args.append(target)
        return operation(args.arguments)
    }

    /// **Mutating**: `android input [--device=<serial>] swipe [options] <target>` — Swipe from the
    /// UI element matching a selector.
    ///
    /// - Parameters:
    ///   - target: The selector of the element to swipe from.
    ///   - device: Pass `--device` with the target serial.
    ///   - direction: Pass `--dir` with the direction to swipe.
    ///   - distance: Pass `--distance` with the swipe distance as a fraction of the screen size,
    ///     greater than `0` and at most `1`.
    ///   - speed: Pass `--speed` with the swipe speed in pixels per second.
    ///   - match: Pass `--match` to choose what happens when several elements match.
    ///   - wait: Pass `--wait` with the longest time, in milliseconds, to wait for the element to
    ///     appear.
    public func inputSwipe(
        target: String,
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
        args.append(target)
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
