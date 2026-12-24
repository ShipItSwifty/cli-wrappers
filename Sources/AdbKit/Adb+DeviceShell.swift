import Foundation
internal import WrapperSupport

// The other on-device tools reached through `adb shell`: system properties, `settings`, `input`,
// `wm`, `dumpsys`, `screencap`, `screenrecord`, `cmd`, `pkill`, and `rm`. Every argument is quoted
// for the device shell.
//
// Not modelled `wm` subcommands (select them with `shell(_:)`): folded-area, disable-blur,
// dump-visible-window-views, set-sandbox-display-apis, set/get/reset-letterbox-style,
// set/get/reset-multi-window-config.
extension Adb {
    // MARK: - System properties

    /// `adb shell getprop [-T | -Z] [-- <property> [<default>]]` — Read a system property, e.g.
    /// `sys.boot_completed` (`"1"` once an emulator has finished booting) or
    /// `ro.build.version.sdk`, or list them all.
    ///
    /// `--` precedes the property, so a default that starts with `-` (`-1`) is printed rather than
    /// read as an option.
    ///
    /// - Parameters:
    ///   - property: The property to read; `nil` lists every property.
    ///   - defaultValue: The value to print when `property` is unset. Rendered only with a
    ///     `property`.
    ///   - detail: Print property types or contexts instead of values.
    public func getprop(_ property: String? = nil, defaultValue: String? = nil, detail: AdbPropertyDetail? = nil) -> Self {
        var args = ArgumentList(["getprop"])
        args.append(contentsOf: detail.map { [$0.rawValue] } ?? [])
        if let property {
            args.append("--")
            args.append(property)
            if let defaultValue {
                args.append(defaultValue)
            }
        }
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell setprop <property> <value>` — Set a system property.
    public func setprop(_ property: String, value: String) -> Self {
        shellOperation(["setprop", property, value])
    }

    // MARK: - Settings

    /// `adb shell settings get [--user <id>] <namespace> <key>` — Read a setting.
    ///
    /// - Parameters:
    ///   - namespace: The settings namespace.
    ///   - key: The setting.
    ///   - user: Pass `--user` with a user id or `current`.
    public func settingsGet(_ namespace: AdbSettingsNamespace, key: String, user: String? = nil) -> Self {
        shellOperation(["settings", "get"] + option("--user", user) + [namespace.rawValue, key])
    }

    /// **Mutating**: `adb shell settings put [--user <id>] <namespace> <key> <value> [<tag>] [default]`
    /// — Change a setting.
    ///
    /// ```swift
    /// let animationsOff = adb.settingsPut(.global, key: "window_animation_scale", value: "0")
    /// ```
    ///
    /// - Parameters:
    ///   - namespace: The settings namespace.
    ///   - key: The setting.
    ///   - value: The new value.
    ///   - tag: A tag to associate with the setting.
    ///   - makeDefault: Pass `default` to also make the value the default (`global` and `secure`
    ///     only).
    ///   - user: Pass `--user` with a user id or `current`.
    public func settingsPut(
        _ namespace: AdbSettingsNamespace,
        key: String,
        value: String,
        tag: String? = nil,
        makeDefault: Bool = false,
        user: String? = nil
    ) -> Self {
        var args = ArgumentList(["settings", "put"])
        args.option("--user", user)
        args.append(contentsOf: [namespace.rawValue, key, value])
        if let tag {
            args.append(tag)
        }
        args.flag("default", makeDefault)
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell settings delete [--user <id>] <namespace> <key>` — Delete a setting.
    public func settingsDelete(_ namespace: AdbSettingsNamespace, key: String, user: String? = nil) -> Self {
        shellOperation(["settings", "delete"] + option("--user", user) + [namespace.rawValue, key])
    }

    /// **Mutating**: `adb shell settings reset [--user <id>] <namespace> <package | mode>` — Reset the
    /// `global` or `secure` table for a package or with a reset mode.
    public func settingsReset(_ namespace: AdbSettingsNamespace, target: AdbSettingsResetTarget, user: String? = nil) -> Self {
        shellOperation(["settings", "reset"] + option("--user", user) + [namespace.rawValue, target.rawValue])
    }

    /// `adb shell settings list [--user <id>] <namespace>` — Print every key in a namespace.
    public func settingsList(_ namespace: AdbSettingsNamespace, user: String? = nil) -> Self {
        shellOperation(["settings", "list"] + option("--user", user) + [namespace.rawValue])
    }

    // MARK: - Input

    /// **Mutating**: `adb shell input [<source>] [-d <display>] text <text>`.
    ///
    /// The device's input command also interprets `%s` as a space.
    ///
    /// - Parameters:
    ///   - text: The text to type.
    ///   - source: The input source; `nil` leaves `input`'s default, `keyboard`.
    ///   - display: Pass `-d` to target a display.
    public func inputText(_ text: String, source: AdbInputSource? = nil, display: Int? = nil) -> Self {
        inputOperation(["text", text], source: source, display: display, sensitive: [text])
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] keyevent [--longpress | --duration <ms>] [--doubletap] [--async] [--delay <ms>] <keycode>...`
    /// — Synthesize hardware key events.
    ///
    /// - Parameters:
    ///   - keycodes: The keys to send, in order.
    ///   - press: Hold each key for a long press or a set duration.
    ///   - doubleTap: Pass `--doubletap`.
    ///   - async: Pass `--async` to return without waiting for the events to be handled.
    ///   - delayMilliseconds: Pass `--delay` with the pause between key codes.
    ///   - source: The input source; `nil` leaves `input`'s default, `keyboard`.
    ///   - display: Pass `-d` to target a display.
    public func inputKeyevent(
        _ keycodes: [AdbKeycode],
        press: AdbKeyPress? = nil,
        doubleTap: Bool = false,
        async: Bool = false,
        delayMilliseconds: Int? = nil,
        source: AdbInputSource? = nil,
        display: Int? = nil
    ) -> Self {
        var args = ArgumentList(["keyevent"])
        args.append(contentsOf: press?.arguments ?? [])
        args.flag("--doubletap", doubleTap)
        args.flag("--async", async)
        args.option("--delay", delayMilliseconds)
        args.append(contentsOf: keycodes.map(\.rawValue))
        return inputOperation(args.arguments, source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] keycombination [-t <ms>] <keycode>...` —
    /// Press keys together, in order.
    ///
    /// - Parameters:
    ///   - keycodes: The keys to press together; the order matters.
    ///   - durationMilliseconds: Pass `-t` with how long to hold the combination.
    ///   - source: The input source; `nil` leaves `input`'s default, `keyboard`.
    ///   - display: Pass `-d` to target a display.
    public func inputKeyCombination(
        _ keycodes: [AdbKeycode],
        durationMilliseconds: Int? = nil,
        source: AdbInputSource? = nil,
        display: Int? = nil
    ) -> Self {
        inputOperation(
            ["keycombination"] + option("-t", durationMilliseconds) + keycodes.map(\.rawValue), source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] tap <x> <y>`.
    ///
    /// - Parameters:
    ///   - x: The horizontal position, in pixels.
    ///   - y: The vertical position, in pixels.
    ///   - source: The input source; `nil` leaves `input`'s default, `touchscreen`.
    ///   - display: Pass `-d` to target a display.
    public func inputTap(x: Int, y: Int, source: AdbInputSource? = nil, display: Int? = nil) -> Self {
        inputOperation(["tap", String(x), String(y)], source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] swipe <x1> <y1> <x2> <y2> [<duration>]`.
    ///
    /// - Parameters:
    ///   - fromX: The start's horizontal position, in pixels.
    ///   - fromY: The start's vertical position, in pixels.
    ///   - toX: The end's horizontal position, in pixels.
    ///   - toY: The end's vertical position, in pixels.
    ///   - durationMilliseconds: How long the swipe takes.
    ///   - source: The input source; `nil` leaves `input`'s default, `touchscreen`.
    ///   - display: Pass `-d` to target a display.
    public func inputSwipe(
        fromX: Int,
        fromY: Int,
        toX: Int,
        toY: Int,
        durationMilliseconds: Int? = nil,
        source: AdbInputSource? = nil,
        display: Int? = nil
    ) -> Self {
        inputOperation(
            ["swipe", String(fromX), String(fromY), String(toX), String(toY)] + (durationMilliseconds.map { [String($0)] } ?? []),
            source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] draganddrop <x1> <y1> <x2> <y2> [<duration>]`.
    ///
    /// - Parameters:
    ///   - fromX: The start's horizontal position, in pixels.
    ///   - fromY: The start's vertical position, in pixels.
    ///   - toX: The end's horizontal position, in pixels.
    ///   - toY: The end's vertical position, in pixels.
    ///   - durationMilliseconds: How long the drag takes.
    ///   - source: The input source; `nil` leaves `input`'s default, `touchscreen`.
    ///   - display: Pass `-d` to target a display.
    public func inputDragAndDrop(
        fromX: Int,
        fromY: Int,
        toX: Int,
        toY: Int,
        durationMilliseconds: Int? = nil,
        source: AdbInputSource? = nil,
        display: Int? = nil
    ) -> Self {
        inputOperation(
            ["draganddrop", String(fromX), String(fromY), String(toX), String(toY)]
                + (durationMilliseconds.map { [String($0)] } ?? []),
            source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] press` — A trackball press.
    ///
    /// - Parameters:
    ///   - source: The input source; `nil` leaves `input`'s default, `trackball`.
    ///   - display: Pass `-d` to target a display.
    public func inputPress(source: AdbInputSource? = nil, display: Int? = nil) -> Self {
        inputOperation(["press"], source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] roll <dx> <dy>` — A trackball roll.
    ///
    /// - Parameters:
    ///   - dx: The horizontal movement.
    ///   - dy: The vertical movement.
    ///   - source: The input source; `nil` leaves `input`'s default, `trackball`.
    ///   - display: Pass `-d` to target a display.
    public func inputRoll(dx: Int, dy: Int, source: AdbInputSource? = nil, display: Int? = nil) -> Self {
        inputOperation(["roll", String(dx), String(dy)], source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] motionevent <action> <x> <y>` — One
    /// motion event, e.g. to hold a touch down across commands.
    ///
    /// - Parameters:
    ///   - action: The motion event action.
    ///   - x: The horizontal position, in pixels.
    ///   - y: The vertical position, in pixels.
    ///   - source: The input source; `nil` leaves `input`'s default, `touchscreen`.
    ///   - display: Pass `-d` to target a display.
    public func inputMotionEvent(
        _ action: AdbMotionAction,
        x: Int,
        y: Int,
        source: AdbInputSource? = nil,
        display: Int? = nil
    ) -> Self {
        inputOperation(["motionevent", action.rawValue, String(x), String(y)], source: source, display: display)
    }

    /// **Mutating**: `adb shell input [<source>] [-d <display>] scroll [<x> <y>] [--axis <axis>,<value>]...`.
    ///
    /// ```swift
    /// let vertical = adb.inputScroll(axes: [.verticalScroll(2), .scroll(-2.4)])
    /// let pointer = adb.inputScroll(position: (x: 540, y: 1200), axes: [.verticalScroll(-1)], source: .mouse)
    /// ```
    ///
    /// - Parameters:
    ///   - position: Where to scroll, for pointer-based sources.
    ///   - axes: The axis values, one `--axis` each.
    ///   - source: The input source; `nil` leaves `input`'s default, `rotaryencoder`.
    ///   - display: Pass `-d` to target a display.
    public func inputScroll(
        position: (x: Int, y: Int)? = nil,
        axes: [AdbInputAxisValue] = [],
        source: AdbInputSource? = nil,
        display: Int? = nil
    ) -> Self {
        var args = ArgumentList(["scroll"])
        if let position {
            args.append(contentsOf: [String(position.x), String(position.y)])
        }
        args.append(contentsOf: axes.flatMap(\.arguments))
        return inputOperation(args.arguments, source: source, display: display)
    }

    // MARK: - Window manager

    /// `adb shell wm size [reset | <w>x<h> | <w>dpx<h>dp] [-d <display>]` — Print or override the
    /// display size.
    ///
    /// **Mutating** when `size` is set.
    ///
    /// - Parameters:
    ///   - size: The override to set; `nil` prints the size.
    ///   - display: Pass `-d` to target a display.
    public func wmSize(_ size: AdbDisplaySize? = nil, display: Int? = nil) -> Self {
        shellOperation(["wm", "size"] + (size.map { [$0.rawValue] } ?? []) + option("-d", display))
    }

    /// `adb shell wm density [reset | <dpi>] [-d <display>] [-u <unique-id>]` — Print or override the
    /// display density.
    ///
    /// **Mutating** when `density` is set.
    ///
    /// - Parameters:
    ///   - density: The override to set; `nil` prints the density.
    ///   - display: Pass `-d` to target a display.
    ///   - uniqueID: Pass `-u` to target a display by unique id.
    public func wmDensity(_ density: AdbDisplayDensity? = nil, display: Int? = nil, uniqueID: String? = nil) -> Self {
        shellOperation(["wm", "density"] + (density.map { [$0.rawValue] } ?? []) + option("-d", display) + option("-u", uniqueID))
    }

    /// **Mutating**: `adb shell wm scaling off|auto [-d <display>]` — Set the display scaling mode.
    public func wmScaling(_ mode: AdbDisplayScaling, display: Int? = nil) -> Self {
        shellOperation(["wm", "scaling", mode.rawValue] + option("-d", display))
    }

    /// **Mutating**: `adb shell wm dismiss-keyguard` — Dismiss the keyguard, prompting for
    /// authentication if the device needs it.
    public func wmDismissKeyguard() -> Self {
        shellOperation(["wm", "dismiss-keyguard"])
    }

    /// `adb shell wm user-rotation [-d <display>] [free | lock [<rotation>]]` — Print or set the user
    /// rotation.
    ///
    /// **Mutating** when `setting` is set.
    ///
    /// - Parameters:
    ///   - setting: The rotation setting; `nil` prints it.
    ///   - display: Pass `-d` to target a display.
    public func wmUserRotation(_ setting: AdbUserRotation? = nil, display: Int? = nil) -> Self {
        shellOperation(["wm", "user-rotation"] + option("-d", display) + (setting?.arguments ?? []))
    }

    /// `adb shell wm fixed-to-user-rotation [-d <display>] [<mode>]` — Print or set whether the
    /// display rotates for app-requested orientations.
    ///
    /// **Mutating** when `mode` is set.
    public func wmFixedToUserRotation(_ mode: AdbFixedToUserRotation? = nil, display: Int? = nil) -> Self {
        shellOperation(["wm", "fixed-to-user-rotation"] + option("-d", display) + (mode.map { [$0.rawValue] } ?? []))
    }

    /// **Mutating**: `adb shell wm set-ignore-orientation-request [-d <display>] true|false` — Set
    /// whether app-requested orientations are ignored.
    public func wmSetIgnoreOrientationRequest(_ ignore: Bool, display: Int? = nil) -> Self {
        shellOperation(["wm", "set-ignore-orientation-request"] + option("-d", display) + [ignore ? "true" : "false"])
    }

    /// `adb shell wm get-ignore-orientation-request [-d <display>]` — Print whether app-requested
    /// orientations are ignored.
    public func wmGetIgnoreOrientationRequest(display: Int? = nil) -> Self {
        shellOperation(["wm", "get-ignore-orientation-request"] + option("-d", display))
    }

    /// **Mutating**: `adb shell wm reset [-d <display>]` — Reset every window manager override.
    public func wmReset(display: Int? = nil) -> Self {
        shellOperation(["wm", "reset"] + option("-d", display))
    }

    // MARK: - dumpsys

    /// `adb shell dumpsys [-t <s> | -T <ms>] [--priority <level>] [<mode>] [--proto] [-l | --skip <services> | <service> [<argument>...]]`
    /// — Dump system service state.
    ///
    /// ```swift
    /// let activities = adb.dumpsys(.service("activity", arguments: ["activities"]))
    /// let gfxinfo = adb.dumpsys(.service("gfxinfo", arguments: ["com.example.app", "reset"]))
    /// let services = adb.dumpsys(.list)
    /// ```
    ///
    /// - Parameters:
    ///   - target: What to dump; every service by default.
    ///   - timeout: How long to wait for each service; `nil` leaves `dumpsys`'s default, 10 seconds.
    ///   - priority: Pass `--priority` to dump only services of that priority.
    ///   - mode: What to print instead of the usual dump.
    ///   - proto: Pass `--proto` to dump only services that support protobuf, in protobuf.
    public func dumpsys(
        _ target: AdbDumpsysTarget = .all,
        timeout: AdbDumpsysTimeout? = nil,
        priority: AdbDumpsysPriority? = nil,
        mode: AdbDumpsysMode? = nil,
        proto: Bool = false
    ) -> Self {
        var args = ArgumentList(["dumpsys"])
        args.append(contentsOf: timeout?.arguments ?? [])
        args.option("--priority", priority?.rawValue)
        args.append(contentsOf: mode.map { [$0.rawValue] } ?? [])
        args.flag("--proto", proto)
        args.append(contentsOf: target.arguments)
        return shellOperation(args.arguments)
    }

    // MARK: - Capture

    /// **Mutating**: `adb shell screencap [-a] [-p] [-d <display>] [--hint-for-seamless] <path>` —
    /// Capture a screenshot to a path on the device.
    ///
    /// - Parameters:
    ///   - path: Path on the device. `screencap` writes a PNG when it ends in `.png`.
    ///   - png: Pass `-p` to force PNG output whatever the file name.
    ///   - allDisplays: Pass `-a` to capture every active display, appending `_<n>` to the name.
    ///     `screencap` ignores `display` then.
    ///   - display: Pass `-d` with the physical display id (`dumpsys SurfaceFlinger --display-id`).
    ///   - hintForSeamless: Pass `--hint-for-seamless`.
    public func screencap(
        path: String,
        png: Bool = false,
        allDisplays: Bool = false,
        display: UInt64? = nil,
        hintForSeamless: Bool = false
    ) -> Self {
        var args = ArgumentList(["screencap"])
        args.flag("-a", allDisplays)
        args.flag("-p", png)
        args.option("-d", display.map { String($0) })
        args.flag("--hint-for-seamless", hintForSeamless)
        args.append(path)
        return shellOperation(args.arguments)
    }

    /// `adb exec-out screencap [-p] [-d <display>] [--hint-for-seamless]` — Stream a screenshot to
    /// stdout without a device-side file.
    ///
    /// - Parameters:
    ///   - png: Pass `-p` for PNG output; without it `screencap` writes the raw frame buffer.
    ///   - display: Pass `-d` with the physical display id.
    ///   - hintForSeamless: Pass `--hint-for-seamless`.
    public func execOutScreencap(png: Bool = false, display: UInt64? = nil, hintForSeamless: Bool = false) -> Self {
        var args = ArgumentList(["exec-out", "screencap"])
        args.flag("-p", png)
        args.option("-d", display.map { String($0) })
        args.flag("--hint-for-seamless", hintForSeamless)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb shell screenrecord [--size <w>x<h>] [--bit-rate <rate>] [--bugreport] [--time-limit <s>] [--display-id <id>] [--verbose] <path>`
    /// — Record the display to an MP4 file on the device.
    ///
    /// The command runs until interrupted (`SIGINT`) or until the time limit (180 seconds unless
    /// set), so it does not exit within a useful time on its own: spawn it and stop it with
    /// `SIGINT`, or bound it with a timeout, instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - path: The MP4 file on the device.
    ///   - size: Pass `--size` with the video size in pixels.
    ///   - bitRate: Pass `--bit-rate` in bits per second.
    ///   - bugreport: Pass `--bugreport` to add a timestamp overlay and other bug report details.
    ///   - timeLimit: Pass `--time-limit` in seconds; `0` removes the limit.
    ///   - displayID: Pass `--display-id` with the physical display id.
    ///   - verbose: Pass `--verbose`.
    public func screenrecord(
        path: String,
        size: (width: Int, height: Int)? = nil,
        bitRate: Int? = nil,
        bugreport: Bool = false,
        timeLimit: Int? = nil,
        displayID: UInt64? = nil,
        verbose: Bool = false
    ) -> Self {
        var args = ArgumentList(["screenrecord"])
        args.option("--size", size.map { "\($0.width)x\($0.height)" })
        args.option("--bit-rate", bitRate)
        args.flag("--bugreport", bugreport)
        args.option("--time-limit", timeLimit)
        args.option("--display-id", displayID.map { String($0) })
        args.flag("--verbose", verbose)
        args.append(path)
        return shellOperation(args.arguments)
    }

    // MARK: - cmd

    /// `adb shell cmd [-w] <service> [<argument>...]` — Run a system service's shell command, e.g.
    /// `cmd("jobscheduler", arguments: ["run", "-f", "com.example.app", "1"])`.
    ///
    /// The service's own arguments are passed in order and quoted for the device shell. Prefer a
    /// typed helper (`am…`, `pm…`, `cmdUimode…`) when one exists.
    ///
    /// **Mutating** for services and arguments that change device state.
    ///
    /// - Parameters:
    ///   - service: The service name, as ``cmdListServices()`` prints it.
    ///   - arguments: The service command and its arguments.
    ///   - waitForService: Pass `-w` to start the service and wait for it.
    public func cmd(_ service: String, arguments: [String] = [], waitForService: Bool = false) -> Self {
        shellOperation(["cmd"] + flag("-w", waitForService) + [service] + arguments)
    }

    /// `adb shell cmd -l` — List the running services that accept `cmd`.
    public func cmdListServices() -> Self {
        shellOperation(["cmd", "-l"])
    }

    /// `adb shell cmd uimode night [<mode>]` — Print or set the device's dark/light appearance
    /// mode.
    ///
    /// **Mutating** when `value` is set.
    public func cmdUimodeNight(_ value: AdbUimodeNight? = nil) -> Self {
        shellOperation(["cmd", "uimode", "night"] + (value.map { [$0.rawValue] } ?? []))
    }

    /// `adb shell cmd uimode car [yes|no]` — Print or set car mode.
    ///
    /// **Mutating** when `enabled` is set.
    public func cmdUimodeCar(_ enabled: Bool? = nil) -> Self {
        shellOperation(["cmd", "uimode", "car"] + (enabled.map { [$0 ? "yes" : "no"] } ?? []))
    }

    /// **Mutating**: `adb shell cmd uimode time start|end <time>` — Set the custom dark mode schedule;
    /// it applies once night mode is ``AdbUimodeNight/customSchedule``.
    ///
    /// - Parameters:
    ///   - boundary: Whether `time` starts or ends the schedule.
    ///   - time: An ISO time, e.g. `22:00`.
    public func cmdUimodeTime(_ boundary: AdbUimodeTimeBoundary, time: String) -> Self {
        shellOperation(["cmd", "uimode", "time", boundary.rawValue, time])
    }

    // MARK: - Processes and files

    /// **Mutating**: `adb shell pkill [-l <signal>] -- <process>` — Signal a process on the device by
    /// name.
    ///
    /// The signal goes through `-l`, because toybox reads `-USR1` as its `-U` option. `--` keeps a
    /// pattern that starts with `-` from being read as an option, but without `-l` toybox still
    /// reads the first operand that starts with `-` as the signal, so a pattern like that also
    /// needs a `signal`.
    ///
    /// - Parameters:
    ///   - signal: The signal to send. `nil` passes none, so `pkill` sends its default, `SIGTERM`.
    ///   - process: The process name pattern, an extended regular expression.
    public func shellPkill(signal: AdbSignal? = nil, process: String) -> Self {
        shellOperation(["pkill"] + (signal.map { ["-l", $0.rawValue] } ?? []) + ["--", process])
    }

    /// **Mutating**: `adb shell rm [-f] -- <path>` — Remove a file on the device.
    ///
    /// `--` keeps a path that starts with `-` from being read as an option.
    ///
    /// - Parameters:
    ///   - path: Path on the device.
    ///   - force: Pass `-f` to ignore a missing file.
    public func removeFile(path: String, force: Bool = false) -> Self {
        shellOperation(["rm"] + flag("-f", force) + ["--", path])
    }

    // MARK: - Private

    private func inputOperation(_ command: [String], source: AdbInputSource?, display: Int?, sensitive: [String] = []) -> Self {
        shellOperation(["input"] + (source.map { [$0.rawValue] } ?? []) + option("-d", display) + command, sensitive: sensitive)
    }
}
