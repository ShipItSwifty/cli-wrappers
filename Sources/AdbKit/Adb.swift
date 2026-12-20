import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the Android Debug Bridge (`adb`) command.
///
/// Provides typed methods for common `adb` operations. All execution goes through
/// the injected `ShellContext`. Device targeting, daemon lifecycle, app management,
/// activity manager (`am`), package manager (`pm`), capture (`screencap`,
/// `screenrecord`), input events, port forwarding, and emulator control are all
/// modelled as fluent methods so consumers do not have to compose raw shell strings.
///
/// The device chosen with ``device(_:)`` persists across operations; selecting an operation
/// replaces the previous one.
///
/// ## Usage
/// ```swift
/// // Install an APK on a specific device
/// let install = try await Adb(context: shell)
///     .device("emulator-5554")
///     .install(path: "./build/app-release.apk", replace: true)
///     .run()
///
/// // Launch an activity
/// let launch = try await Adb(context: shell)
///     .device("emulator-5554")
///     .amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.string("mode", "test")]))
///     .run()
///
/// // List installed packages
/// let packages = try await Adb(context: shell).pmListPackages().run()
/// ```
public struct Adb: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext {
        spec.config.context
    }

    // MARK: - Init

    /// Creates an `Adb` command family bound to a shell context.
    ///
    /// The new client targets no device and has no operation selected. Chain an operation
    /// (e.g. ``devices(long:)``, ``install(path:replace:allowTestPackages:grantAllPermissions:)``)
    /// before calling ``run()``.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `adb` executable. The bare name `adb` (the default) is looked up as
    ///     `$ANDROID_HOME/platform-tools/adb` (or `$ANDROID_SDK_ROOT/…`) from the shell context's
    ///     environment and otherwise left to `PATH`; any other value is used unchanged.
    public init(context: ShellContext = ShellContext(), executablePath: String = "adb") {
        self.spec = CommandSpec(
            executable: Self.resolveExecutable(executablePath, environment: context.environment),
            context: context
        )
    }

    /// Resolves the SDK's `adb` binary from `ANDROID_HOME` / `ANDROID_SDK_ROOT` when
    /// `executablePath` is the bare tool name, falling back to `adb` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "adb",
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "adb",
            relativePaths: ["platform-tools/adb"],
            environment: environment,
            fileExists: fileExists
        )
    }

    // MARK: - RunnableCommandFamily

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `adb` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `adb` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    /// Builds the raw `adb` command, prefixing `-s <serial>` when a device is set. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    // MARK: - Device targeting

    /// Targets the device with the given serial (`-s <serial>`), for every operation selected
    /// before or after this call.
    ///
    /// - Parameter serial: The ADB serial of the target device, e.g. `"emulator-5554"`. `nil`
    ///   removes the option, so `adb` targets whichever single device is connected. An empty
    ///   string is passed through as `-s ""` for `adb` to reject; it does not clear the device.
    public func device(_ serial: String?) -> Self {
        modified(self) { $0.spec.globalArguments = serial.map { ["-s", $0] } ?? [] }
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the device set with ``device(_:)`` is kept.
    ///
    /// - Parameter arguments: Arguments passed after the `adb` executable and any `-s <serial>`.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// The arguments are passed to `adb` verbatim; after a typed `shell` operation, quote them for
    /// the device shell yourself.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    // MARK: - Daemon lifecycle

    /// **Mutating**: `adb start-server` — Ensure the local adb daemon is running.
    public func startServer() -> Self {
        operation(["start-server"])
    }

    /// **Mutating**: `adb kill-server` — Stop the local adb daemon.
    public func killServer() -> Self {
        operation(["kill-server"])
    }

    /// `adb version` — Report the adb client version.
    public func version() -> Self {
        operation(["version"])
    }

    /// **Mutating**: `adb reconnect` — Drop and re-establish the connection to the device.
    public func reconnect() -> Self {
        operation(["reconnect"])
    }

    // MARK: - Device discovery

    /// `adb devices [-l]` — List connected devices.
    ///
    /// - Parameter long: Pass `-l` to include the device transport id and product
    ///   metadata.
    public func devices(long: Bool = false) -> Self {
        operation(["devices"] + flag("-l", long))
    }

    /// `adb wait-for-device` — Block until a device is connected and available.
    public func waitForDevice() -> Self {
        operation(["wait-for-device"])
    }

    // MARK: - App lifecycle

    /// **Mutating**: `adb install [-r] [-t] [-g] <apk>` — Install an APK on the device.
    ///
    /// - Parameters:
    ///   - path: Path to the APK file.
    ///   - replace: Pass `-r` to replace an existing installation.
    ///   - allowTestPackages: Pass `-t` to allow `android:testOnly` APKs (e.g. debug or
    ///     instrumentation test APKs built by Android Studio).
    ///   - grantAllPermissions: Pass `-g` to grant every runtime permission listed in the manifest,
    ///     so UI tests do not stall on permission dialogs.
    public func install(
        path: String,
        replace: Bool = false,
        allowTestPackages: Bool = false,
        grantAllPermissions: Bool = false
    ) -> Self {
        var args = ArgumentList(["install"])
        args.flag("-r", replace)
        args.flag("-t", allowTestPackages)
        args.flag("-g", grantAllPermissions)
        args.append(path)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb install-multiple [-r] [-t] [-g] <apk>...` — Install split APKs as one package.
    ///
    /// - Parameters:
    ///   - paths: The base APK and its splits.
    ///   - replace: Pass `-r` to replace an existing installation.
    ///   - allowTestPackages: Pass `-t` to allow `android:testOnly` APKs.
    ///   - grantAllPermissions: Pass `-g` to grant every runtime permission listed in the manifest.
    public func installMultiple(
        paths: [String],
        replace: Bool = false,
        allowTestPackages: Bool = false,
        grantAllPermissions: Bool = false
    ) -> Self {
        var args = ArgumentList(["install-multiple"])
        args.flag("-r", replace)
        args.flag("-t", allowTestPackages)
        args.flag("-g", grantAllPermissions)
        args.append(contentsOf: paths)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb uninstall <package>` — Uninstall the given package.
    public func uninstall(package: String) -> Self {
        operation(["uninstall", package])
    }

    // MARK: - Activity manager

    /// **Mutating**: `adb shell am force-stop <package>` — Terminate the given app on the device.
    public func amForceStop(package: String) -> Self {
        shellOperation(["am", "force-stop", package])
    }

    /// **Mutating**: `adb shell am start [-W] [-S] [--user <id>] <intent>` — Start an activity.
    ///
    /// ```swift
    /// // Launch a component with extras and wait for it to draw
    /// let launch = adb.amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.bool("debug", true)]), wait: true)
    ///
    /// // Open a URL or deep link
    /// let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
    /// ```
    ///
    /// - Parameters:
    ///   - intent: The component, action, data, categories, flags, and extras to start.
    ///   - wait: Pass `-W` to block until the launch completes.
    ///   - forceStop: Pass `-S` to force-stop the target app before launching.
    ///   - user: Pass `--user <id>` to launch for a specific user id, or `current`.
    public func amStartActivity(
        _ intent: AdbIntent,
        wait: Bool = false,
        forceStop: Bool = false,
        user: String? = nil
    ) -> Self {
        var args = ArgumentList(["am", "start"])
        args.flag("-W", wait)
        args.flag("-S", forceStop)
        args.option("--user", user)
        args.append(contentsOf: intent.arguments)
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell am instrument [-w] [-r] [-e <key> <value>]... <runner>` — Run instrumentation tests.
    ///
    /// - Parameters:
    ///   - runner: The `package/runner` instrumentation component.
    ///   - wait: Pass `-w` to wait for the run to finish. Test runners need it: without it `am`
    ///     returns as soon as the instrumentation starts.
    ///   - raw: Pass `-r` for raw, machine-readable output.
    ///   - arguments: Instrumentation arguments passed as `-e key value`, sorted by key.
    public func amInstrument(
        runner: String,
        wait: Bool = false,
        raw: Bool = false,
        arguments: [String: String] = [:]
    ) -> Self {
        var args = ArgumentList(["am", "instrument"])
        args.flag("-w", wait)
        args.flag("-r", raw)
        for (key, value) in sortedByKey(arguments) {
            args.append(contentsOf: ["-e", key, value])
        }
        args.append(runner)
        return shellOperation(args.arguments)
    }

    // MARK: - Package manager

    /// `adb shell getprop <property>` — Read a system property, e.g. `sys.boot_completed`
    /// (`"1"` once an emulator has finished booting) or `ro.build.version.sdk`.
    public func getprop(_ property: String) -> Self {
        shellOperation(["getprop", property])
    }

    /// `adb shell pm list packages` — List installed packages on the device.
    public func pmListPackages() -> Self {
        shellOperation(["pm", "list", "packages"])
    }

    /// `adb shell pm path <package>` — Reports the installed APK path.
    public func pmPath(package: String) -> Self {
        shellOperation(["pm", "path", package])
    }

    /// **Mutating**: `adb shell pm grant <package> <permission>` — Grant a runtime permission.
    public func pmGrantPermission(package: String, permission: String) -> Self {
        shellOperation(["pm", "grant", package, permission])
    }

    /// **Mutating**: `adb shell pm revoke <package> <permission>` — Revoke a runtime permission.
    public func pmRevokePermission(package: String, permission: String) -> Self {
        shellOperation(["pm", "revoke", package, permission])
    }

    /// **Mutating**: `adb shell pm clear <package>` — Delete a package's data and cache.
    public func pmClear(package: String) -> Self {
        shellOperation(["pm", "clear", package])
    }

    /// `adb shell cmd package resolve-activity [--brief] [-a <action>] [-c <category>] <package>` —
    /// Resolve the activity an intent would launch.
    ///
    /// - Parameters:
    ///   - package: Package (or component) to resolve against.
    ///   - action: Intent action, for example `android.intent.action.MAIN`.
    ///   - category: Intent category, for example `android.intent.category.LAUNCHER`.
    ///   - brief: Pass `--brief` to print only the priority line and the `package/activity` component.
    public func resolveActivity(
        package: String,
        action: String? = nil,
        category: String? = nil,
        brief: Bool = false
    ) -> Self {
        var args = ArgumentList(["cmd", "package", "resolve-activity"])
        args.flag("--brief", brief)
        args.option("-a", action)
        args.option("-c", category)
        args.append(package)
        return shellOperation(args.arguments)
    }

    // MARK: - Capture

    /// **Mutating**: `adb shell screencap [-p] <path>` — Capture a screenshot to a path on the
    /// device.
    ///
    /// - Parameters:
    ///   - path: Path on the device. `screencap` writes a PNG when it ends in `.png`.
    ///   - png: Pass `-p` to force PNG output whatever the file name.
    public func screencap(path: String, png: Bool = false) -> Self {
        shellOperation(["screencap"] + flag("-p", png) + [path])
    }

    /// `adb exec-out screencap [-p]` — Stream a screenshot to stdout without a device-side file.
    ///
    /// - Parameter png: Pass `-p` for PNG output; without it `screencap` writes the raw frame buffer.
    public func execOutScreencap(png: Bool = false) -> Self {
        operation(["exec-out", "screencap"] + flag("-p", png))
    }

    /// **Mutating**: `adb shell screenrecord <path>` — Start recording the device display to an
    /// MP4 file at `path` on the device. The command runs until interrupted (`SIGINT`) or
    /// the recording reaches the device-imposed maximum duration, so it never exits on its own
    /// within a useful time: spawn it and stop it with `SIGINT`, or bound it with a timeout,
    /// instead of awaiting `run()`.
    public func screenrecord(path: String) -> Self {
        shellOperation(["screenrecord", path])
    }

    /// **Mutating**: `adb shell pkill [-<signal>] <process>` — Signal a process on the device by name.
    ///
    /// - Parameters:
    ///   - signal: The signal to send. `nil` passes none, so `pkill` sends its default, `SIGTERM`.
    ///   - process: The process name pattern.
    public func shellPkill(signal: AdbSignal? = nil, process: String) -> Self {
        shellOperation(["pkill"] + (signal.map { ["-\($0.rawValue)"] } ?? []) + [process])
    }

    // MARK: - Input

    /// **Mutating**: `adb shell input keyevent <keycode>` — Synthesize a hardware key event.
    public func inputKeyevent(_ keycode: AdbKeycode) -> Self {
        shellOperation(["input", "keyevent", keycode.rawValue])
    }

    /// **Mutating**: `adb shell input tap <x> <y>`.
    public func inputTap(x: Int, y: Int) -> Self {
        shellOperation(["input", "tap", String(x), String(y)])
    }

    /// **Mutating**: `adb shell input text <text>`.
    ///
    /// The device's input command also interprets `%s` as a space.
    public func inputText(_ text: String) -> Self {
        shellOperation(["input", "text", text])
    }

    /// **Mutating**: `adb shell input swipe <x1> <y1> <x2> <y2> [<duration>]`.
    public func inputSwipe(
        fromX: Int,
        fromY: Int,
        toX: Int,
        toY: Int,
        durationMilliseconds: Int? = nil
    ) -> Self {
        var args = ArgumentList(["input", "swipe", String(fromX), String(fromY), String(toX), String(toY)])
        if let durationMilliseconds {
            args.append(String(durationMilliseconds))
        }
        return shellOperation(args.arguments)
    }

    // MARK: - Display configuration

    /// **Mutating**: `adb shell cmd uimode night <mode>` — Set the device's dark/light
    /// appearance mode.
    public func cmdUimodeNight(_ value: UimodeNight) -> Self {
        shellOperation(["cmd", "uimode", "night", value.rawValue])
    }

    /// Values accepted by ``cmdUimodeNight(_:)``.
    public enum UimodeNight: String, Sendable, Equatable, Hashable, CaseIterable {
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

    // MARK: - Port forwarding

    /// `adb forward --list` — Lists every device's forwarded ports.
    public func listForwards() -> Self {
        operation(["forward", "--list"])
    }

    /// **Mutating**: `adb forward tcp:<local> tcp:<remote>` — Forward a host TCP port to the
    /// device.
    public func forwardTCP(localPort: Int, remotePort: Int) -> Self {
        operation(["forward", "tcp:\(localPort)", "tcp:\(remotePort)"])
    }

    /// **Mutating**: `adb forward --remove tcp:<local>` — Remove a previously installed TCP
    /// port forward.
    public func removeForwardTCP(localPort: Int) -> Self {
        operation(["forward", "--remove", "tcp:\(localPort)"])
    }

    /// **Mutating**: `adb reverse tcp:<remote> tcp:<local>` — Expose a host TCP port to the device.
    public func reverseTCP(remotePort: Int, localPort: Int) -> Self {
        operation(["reverse", "tcp:\(remotePort)", "tcp:\(localPort)"])
    }

    /// **Mutating**: `adb reverse --remove tcp:<remote>` — Remove a reverse port mapping.
    public func removeReverse(remotePort: Int) -> Self {
        operation(["reverse", "--remove", "tcp:\(remotePort)"])
    }

    // MARK: - File transfer

    /// **Mutating**: `adb push <local> <remote>` — Push a local file to the device.
    public func push(local: String, remote: String) -> Self {
        operation(["push", local, remote])
    }

    /// `adb pull <remote> <local>` — Pull a file from the device.
    public func pull(remote: String, local: String) -> Self {
        operation(["pull", remote, local])
    }

    /// **Mutating**: `adb shell rm [-f] <path>` — Remove a file on the device.
    ///
    /// - Parameters:
    ///   - path: Path on the device.
    ///   - force: Pass `-f` to ignore a missing file.
    public func removeFile(path: String, force: Bool = false) -> Self {
        shellOperation(["rm"] + flag("-f", force) + [path])
    }

    // MARK: - Shell

    /// `adb shell <command>` — Execute a free-form shell command on the device.
    ///
    /// Prefer the typed helpers (`amStartActivity`, `pmGrantPermission`, etc.)
    /// when one fits; this method exists as an escape hatch for commands that
    /// are not yet modelled. The argument is passed verbatim to the on-device
    /// shell, which will tokenise on whitespace and metacharacters.
    public func shell(_ command: String) -> Self {
        operation(["shell", command])
    }

    // MARK: - Emulator control

    /// **Mutating**: `adb emu kill` — Shut down the connected emulator.
    public func emuKill() -> Self {
        operation(["emu", "kill"])
    }

    /// `adb emu avd name` — Report the AVD name of the connected emulator.
    public func emuAVDName() -> Self {
        operation(["emu", "avd", "name"])
    }

    /// **Mutating**: `adb emu geo fix <longitude> <latitude>` — Set the simulated GPS
    /// location on the connected emulator.
    ///
    /// Both values are rendered as plain decimals, never in scientific notation.
    ///
    /// > Important: The emulator console expects **longitude first**, then
    /// > latitude — the same order this method accepts.
    public func emuGeoFix(longitude: Double, latitude: Double) -> Self {
        operation(["emu", "geo", "fix", fixedNotation(longitude), fixedNotation(latitude)])
    }

    // MARK: - Logcat

    /// `adb logcat [-c] [-d] [filters]` — Read or clear logcat output.
    ///
    /// - Parameters:
    ///   - clear: Pass `-c` to clear the buffer and exit. Clearing mutates device state.
    ///   - dump: Pass `-d` to dump the current buffer and exit instead of streaming. Without
    ///     `-d` (and without `-c`), logcat never exits on its own: spawn it and read the live
    ///     stream, or bound it with a timeout, instead of awaiting `run()`.
    ///   - filters: Optional filter specifications (e.g. `["*:E"]` for errors only).
    public func logcat(clear: Bool = false, dump: Bool = false, filters: [String] = []) -> Self {
        operation(["logcat"] + flag("-c", clear) + flag("-d", dump) + filters)
    }

    // MARK: - Private

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }

    /// Selects `adb shell <arguments>`, quoting each argument so the device shell reads it as one word.
    private func shellOperation(_ arguments: [String]) -> Self {
        operation(["shell"] + arguments.map(quoteShellArgument))
    }
}
