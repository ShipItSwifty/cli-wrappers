import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `devicectl`, Apple's CLI for CoreDevice: physical devices and, from Xcode 27,
/// simulators.
///
/// `devicectl` is not `simctl` for hardware: it addresses devices by CoreDevice identifier, UDID,
/// ECID, serial number, name, or DNS name, reports through `--json-output`, and has no port
/// forwarding (use `IProxyKit`).
///
/// Every leaf command of `devicectl device`, `list`, `manage`, and `diagnose` is modelled across
/// the `DeviceCtl+*.swift` extensions, grouped the way devicectl groups them:
///
/// | Group | Operations |
/// | --- | --- |
/// | Inventory | `listDevices`, `listAudioDevices`, `listPlugins`, `listPreferredDDI` |
/// | `device info` | `details`, `apps`, `processes`, `displays`, `files`, `appIcon`, `appearanceInfo`, `audioInfo`, `ddiServices`, `lockState`, `mountpoint`, `standbyInfo`, `voiceOverInfo`, `authListing`, `appResizeInfo` |
/// | Apps and processes | `install`, `uninstall`, `launch`, `openURL`, `signal`, `terminate`, `suspend`, `resume`, `sendMemoryWarning`, `awaitTermination` |
/// | Files | `copyToDevice`, `copyFromDevice` |
/// | Capture | `screenshot`, `screenRecord` |
/// | Settings | `appearance`, `audio`, `biometrics`, `standby`, `voiceOver`, `resetDevice` |
/// | Orientation and resizing | `orientation`, `setOrientation`, `rotate`, `observeAppResize`, `setAppResize`, `startAppResize` |
/// | Simulation | `simulateLocation…`, `overrideStatusBar`, `applyStatusBarPreset`, `showStatusBar`, `clearStatusBar`, `simulateBiometrics`, `simulateShake` |
/// | Pasteboard and notifications | `pasteboard…`, `postNotifications`, `observeNotifications` |
/// | Profiles, pairing, host | `profile…`, `pairings…`, `pairDevice`, `unpairDevice`, `manageDDIs…`, `diagnose`, `sysdiagnose`, `reboot`, `rename` |
///
/// ```swift
/// let output = try await DeviceCtl(context: shell)
///     .jsonOutput("-")
///     .launch(device: udid, bundleID: "com.example.app", terminateExisting: true)
///     .run()
/// ```
///
/// The output options (``jsonOutput(_:)``, ``deviceTimeout(seconds:)``, ``quiet(_:)``,
/// ``verbose(_:)``, ``omitDeprecatedFieldsInJSON(_:)``, ``logOutput(_:)``) are configuration: every
/// devicectl command accepts them, and they stay in place when another operation is selected, in
/// either call order. Selecting an operation replaces the previous operation together with its
/// positionals and ``trailingArguments(_:)``.
///
/// `command()` renders the operation and its options, the output options, the trailing arguments,
/// and then, after a `--` that ends devicectl's options, the operation's positionals (an app path,
/// a bundle identifier and the app's arguments, a URL, profile paths). The `--` keeps a positional
/// that starts with a dash from being read as an option.
///
/// Every option value is attached to its option as one `--name=value` argument
/// (`--device=<device>`, `--latitude=-33.8`, `--name=-Lab`): devicectl reads a separate value that
/// starts with a dash as the next option and rejects the command with "Missing value".
///
/// Operations that never end on their own (`--console`, `observe`, `monitor`, `sync-with-host`,
/// `screenrecording` without a duration, `appResize start`) are still plain argv; the caller decides
/// whether to run them with a timeout or spawn and tear them down.
public struct DeviceCtl: RunnableCommandFamily {
    private var spec: CommandSpec
    private var jsonOutputPath: String?
    private var timeoutSeconds: Int?
    private var quietEnabled = false
    private var verboseEnabled = false
    private var omitDeprecatedFields = false
    private var logOutputPath: String?
    /// Positional values that follow every option, after a `--`: a launched app's bundle id and its
    /// arguments, an installed app's path, a URL, profile paths or identifiers.
    private var positionals: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `devicectl` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `devicectl` is started. `.xcrun()` runs `xcrun devicectl …`;
    ///     `.direct(path:)` runs the `devicectl` executable that `xcrun --find devicectl` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "devicectl"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `devicectl` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `devicectl` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Output options

    /// `--json-output=<path>`: writes the machine-readable result to `path`; `-` writes it to stdout.
    /// `nil` removes it.
    ///
    /// A failed command still writes its JSON, including an `error` object with the CoreDevice
    /// error code. Commands that write payloads to stdout (`pasteboard paste`, `launch --console`,
    /// `sysdiagnose`, `diagnose`) reject `-`; pass a file path to those.
    public func jsonOutput(_ path: String? = "-") -> Self {
        modified(self) { $0.jsonOutputPath = path }
    }

    /// `--timeout=<seconds>`: fails the command once it runs longer than `seconds`. `nil` removes it.
    ///
    /// Named apart from SwiftyShell's `timeout(_:)`, which limits how long the process may run on the
    /// host side.
    public func deviceTimeout(seconds: Int?) -> Self {
        modified(self) { $0.timeoutSeconds = seconds }
    }

    /// `--quiet`: limits output to errors.
    public func quiet(_ enabled: Bool = true) -> Self {
        modified(self) { $0.quietEnabled = enabled }
    }

    /// `--verbose`: requests more logging output than normal.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.verboseEnabled = enabled }
    }

    /// `--omit-deprecated-fields-in-json`: drops fields devicectl has deprecated from the JSON output.
    public func omitDeprecatedFieldsInJSON(_ enabled: Bool = true) -> Self {
        modified(self) { $0.omitDeprecatedFields = enabled }
    }

    /// `--log-output=<path>`: writes everything otherwise sent to stdout and stderr to `path`. `nil`
    /// removes it.
    public func logOutput(_ path: String?) -> Self {
        modified(self) { $0.logOutputPath = path }
    }

    // MARK: - Escape hatches

    /// Selects a `devicectl` subcommand this wrapper does not model, such as one a future Xcode adds.
    /// `arguments` replace the current operation and are passed as given, with no `--` added; the
    /// output options are kept.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own options, replacing earlier ones,
    /// for a flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// They go before the `--` that precedes an operation's positionals, so they are read as
    /// devicectl options and never as an app path, bundle identifier, or app argument.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `devicectl` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            arguments.attach("--json-output", jsonOutputPath)
            arguments.attach("--timeout", timeoutSeconds)
            arguments.flag("--quiet", quietEnabled)
            arguments.flag("--verbose", verboseEnabled)
            arguments.flag("--omit-deprecated-fields-in-json", omitDeprecatedFields)
            arguments.attach("--log-output", logOutputPath)
            arguments.append(contentsOf: built.trailingArguments)
            if !positionals.isEmpty {
                arguments.append("--")
                arguments.append(contentsOf: positionals)
            }
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    // MARK: - Builders shared by the operation extensions

    /// Selects `arguments` as the operation, with `positionals` rendered last after a `--`. Drops the
    /// previous operation's arguments, positionals, and trailing arguments.
    func select(_ arguments: [String], positionals: [String] = []) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.positionals = positionals
        }
    }

    /// Selects an operation on one device: `<path> --device=<device> <options> [-- <positionals>]`.
    func deviceOperation(_ path: [String], device: String, _ options: [String] = [], positionals: [String] = []) -> Self {
        var arguments = ArgumentList(path)
        arguments.attach("--device", device)
        arguments.append(contentsOf: options)
        return select(arguments.arguments, positionals: positionals)
    }

    static func jsonObject(_ values: [String: String]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: values, options: [.sortedKeys]),
            let text = String(bytes: data, encoding: .utf8)
        else { return "{}" }
        return text
    }
}
