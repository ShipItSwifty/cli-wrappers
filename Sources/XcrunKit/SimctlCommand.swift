import Foundation
internal import WrapperSupport

/// A typed `simctl` subcommand and its arguments.
///
/// Every factory here has a method of the same name on ``Simctl``; build a `SimctlCommand` when the
/// operation is chosen apart from the place that runs it, and select it with ``Simctl/command(_:)``.
///
/// A `device` is a device UDID, a device name, or `booted`.
public struct SimctlCommand: Sendable, Equatable, Hashable {
    /// The arguments after `simctl`: the subcommand and its arguments.
    public var arguments: [String] { leadingArguments + operands }
    /// The subcommand and its options; ``Simctl/trailingArguments(_:)`` go right after these.
    let leadingArguments: [String]
    /// The operands of `launch` and `spawn`: the device, the app or executable, and the arguments
    /// passed to it. They follow the trailing arguments so those reach simctl, not the app.
    let operands: [String]
    let childEnvironment: [String: String]

    /// Creates a `simctl` command the factories below do not model.
    public init(_ subcommand: String, _ arguments: String...) {
        self.init(arguments: [subcommand] + arguments)
    }

    init(arguments: [String], operands: [String] = [], childEnvironment: [String: String] = [:]) {
        self.leadingArguments = arguments
        self.operands = operands
        self.childEnvironment = childEnvironment
    }

    // MARK: - Inventory

    /// `help [subcommand]`.
    public static func help(_ subcommand: String? = nil) -> Self {
        Self(arguments: ["help"] + (subcommand.map { [$0] } ?? []))
    }

    /// `list [--json] [--json-fd=<fd> | --json-output=<path>] [-e] [-v] [target] [search term]`.
    ///
    /// - Parameters:
    ///   - target: Limits the list to devices, device types, runtimes, or pairs.
    ///   - searchTerm: A case-insensitive filter on each item's description, or `available`. simctl
    ///     only applies it together with a `target`.
    ///   - json: Pass `--json` for machine-readable output.
    ///   - jsonOutput: Writes the JSON to a file descriptor or a file instead of stdout. simctl
    ///     ignores these flags without `--json`, so setting one passes `--json` as well.
    ///   - noEscapeSlashes: Pass `-e` to write `/` in JSON strings without a backslash escape. Only
    ///     JSON output is affected.
    ///   - verbose: Pass `-v` for more verbose output.
    public static func list(
        _ target: SimctlListTarget? = nil,
        searchTerm: String? = nil,
        json: Bool = false,
        jsonOutput: SimctlJSONDestination? = nil,
        noEscapeSlashes: Bool = false,
        verbose: Bool = false
    ) -> Self {
        var args = ArgumentList(["list"])
        args.flag("--json", json || jsonOutput != nil)
        args.append(contentsOf: jsonOutput?.arguments ?? [])
        args.flag("-e", noEscapeSlashes)
        args.flag("-v", verbose)
        if let target {
            args.append(target.rawValue)
        }
        if let searchTerm {
            args.append(searchTerm)
        }
        return Self(arguments: args.arguments)
    }

    // MARK: - Device lifecycle

    /// **Mutating**: `create <name> <device type> [<runtime>]`. simctl picks the newest runtime
    /// compatible with the device type when `runtime` is `nil`.
    public static func create(name: String, deviceType: String, runtime: String? = nil) -> Self {
        Self(arguments: ["create", name, deviceType] + (runtime.map { [$0] } ?? []))
    }

    /// **Mutating**: `clone <device> <new name> [<destination device set>]`.
    ///
    /// - Parameters:
    ///   - device: The device to clone: a device UDID, a device name, or `booted`.
    ///   - name: The new device's name.
    ///   - destinationDeviceSet: The device set path to create the clone in; `nil` uses the
    ///     source device's set.
    public static func clone(device: String, to name: String, destinationDeviceSet: String? = nil) -> Self {
        Self(arguments: ["clone", device, name] + (destinationDeviceSet.map { [$0] } ?? []))
    }

    /// **Mutating**: `delete <devices>`. A value may also be `unavailable`, `unused-default`, or `all`.
    public static func delete(devices: [String]) -> Self {
        Self(arguments: ["delete"] + devices)
    }

    /// **Mutating**: `boot <device> [--arch=<arch>] [--disabledJob=<job>…] [--enabledJob=<job>…]
    /// [--checked-allocations]`.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - arch: The architecture to boot the simulator as.
    ///   - disabledJobs: launchd jobs to disable, one `--disabledJob` each.
    ///   - enabledJobs: launchd jobs to enable that would normally be disabled, one `--enabledJob` each.
    ///   - checkedAllocations: Spawn every process of this boot session with checked allocations.
    ///   - environment: Variables for the booted device's environment, set as `SIMCTL_CHILD_<name>`
    ///     on the command (see ``launch(device:bundleID:arguments:environment:terminateRunning:waitForDebugger:output:arch:checkedAllocations:)``).
    public static func boot(
        device: String,
        arch: SimctlArchitecture? = nil,
        disabledJobs: [String] = [],
        enabledJobs: [String] = [],
        checkedAllocations: Bool = false,
        environment: [String: String] = [:]
    ) -> Self {
        var args = ArgumentList(["boot", device])
        args.equalsOption("--arch", arch?.rawValue)
        args.append(contentsOf: disabledJobs.map { "--disabledJob=\($0)" })
        args.append(contentsOf: enabledJobs.map { "--enabledJob=\($0)" })
        args.flag("--checked-allocations", checkedAllocations)
        return Self(arguments: args.arguments, childEnvironment: environment)
    }

    /// **Mutating**: `reboot <device>`: shuts the device down and boots it again. Xcode 27 or later.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - environment: Variables for the rebooted device's environment, set as
    ///     `SIMCTL_CHILD_<name>` on the command.
    public static func reboot(device: String, environment: [String: String] = [:]) -> Self {
        Self(arguments: ["reboot", device], childEnvironment: environment)
    }

    /// `bootstatus <device> [-b] [-c] [-d]`: prints boot status until the device finishes booting.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - boot: Pass `-b` to boot the device if it is not already booted, which mutates it.
    ///   - continuous: Pass `-c` to keep monitoring through boot and shutdown cycles. The command then
    ///     never ends on its own.
    ///   - dataMigration: Pass `-d` to print data migration information when it is available.
    public static func bootStatus(device: String, boot: Bool = false, continuous: Bool = false, dataMigration: Bool = false) -> Self {
        var args = ArgumentList(["bootstatus", device])
        args.flag("-b", boot)
        args.flag("-c", continuous)
        args.flag("-d", dataMigration)
        return Self(arguments: args.arguments)
    }

    /// **Mutating**: `shutdown <device>`. `all` shuts down every running device.
    public static func shutdown(device: String) -> Self {
        Self(arguments: ["shutdown", device])
    }

    /// **Mutating**: `erase <devices>`: erases contents and settings. `all` erases every device.
    public static func erase(devices: [String]) -> Self {
        Self(arguments: ["erase"] + devices)
    }

    /// **Mutating**: `rename <device> <name>`.
    public static func rename(device: String, to name: String) -> Self {
        Self(arguments: ["rename", device, name])
    }

    /// **Mutating**: `upgrade <device> <runtime>`: moves a device to a newer runtime.
    public static func upgrade(device: String, runtime: String) -> Self {
        Self(arguments: ["upgrade", device, runtime])
    }

    /// **Mutating**: `pair <watch> <phone>`: creates a watch and phone pair from two devices.
    public static func pair(watch: String, phone: String) -> Self {
        Self(arguments: ["pair", watch, phone])
    }

    /// **Mutating**: `unpair <pair>`, by the pair's UUID from `list pairs`.
    public static func unpair(pair: String) -> Self {
        Self(arguments: ["unpair", pair])
    }

    /// **Mutating**: `pair_activate <pair>`: makes a pair the active one, by the pair's UUID.
    public static func pairActivate(pair: String) -> Self {
        Self(arguments: ["pair_activate", pair])
    }

    // MARK: - Apps

    /// **Mutating**: `install <device> <path>`: installs an `.app` bundle.
    public static func install(device: String, path: String) -> Self {
        Self(arguments: ["install", device, path])
    }

    /// **Mutating**: `install_app_data <device> <path>`: replaces an app's container with an
    /// `.xcappdata` package, terminating the app first if it is running.
    public static func installAppData(device: String, path: String) -> Self {
        Self(arguments: ["install_app_data", device, path])
    }

    /// **Mutating**: `uninstall <device> <bundle id>`.
    public static func uninstall(device: String, bundleID: String) -> Self {
        Self(arguments: ["uninstall", device, bundleID])
    }

    /// **Mutating**: `launch [options] <device> <bundle id> [arguments...]`.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - bundleID: The app's bundle identifier.
    ///   - arguments: Arguments passed to the app, after the bundle identifier.
    ///   - environment: Variables for the launched app. simctl only forwards variables carrying the
    ///     `SIMCTL_CHILD_` prefix, so each `name` is set as `SIMCTL_CHILD_<name>` on the command.
    ///     Explicit tool configuration overrides or unsets take precedence for the prefixed name.
    ///   - terminateRunning: Pass `--terminate-running-process` to relaunch an already-running app.
    ///   - waitForDebugger: Pass `--wait-for-debugger` to start the app suspended.
    ///   - output: Attach the app's output to the command, which then runs until the app exits, or
    ///     redirect it to files.
    ///   - arch: The architecture to run a universal app as. Requires runtime 26 or newer.
    ///   - checkedAllocations: Launch the app with checked allocations enabled.
    public static func launch(
        device: String,
        bundleID: String,
        arguments: [String] = [],
        environment: [String: String] = [:],
        terminateRunning: Bool = false,
        waitForDebugger: Bool = false,
        output: SimctlLaunchOutput? = nil,
        arch: SimctlArchitecture? = nil,
        checkedAllocations: Bool = false
    ) -> Self {
        var args = ArgumentList(["launch"])
        args.flag("--wait-for-debugger", waitForDebugger)
        args.equalsOption("--arch", arch?.rawValue)
        args.append(contentsOf: output?.arguments ?? [])
        args.flag("--terminate-running-process", terminateRunning)
        args.flag("--checked-allocations", checkedAllocations)
        return Self(arguments: args.arguments, operands: [device, bundleID] + arguments, childEnvironment: environment)
    }

    /// **Mutating**: `terminate <device> <bundle id>`.
    public static func terminate(device: String, bundleID: String) -> Self {
        Self(arguments: ["terminate", device, bundleID])
    }

    /// `spawn [options] <device> <executable> [arguments...]`: runs an executable inside the
    /// device. Whether it mutates the device depends on the executable.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - executable: A name searched in the device's `PATH`, or a path.
    ///   - arguments: Arguments passed to the executable.
    ///   - environment: Variables for the spawned process, set as `SIMCTL_CHILD_<name>` on the
    ///     command (see ``launch(device:bundleID:arguments:environment:terminateRunning:waitForDebugger:output:arch:checkedAllocations:)``).
    ///   - waitForDebugger: Pass `--wait-for-debugger` to start the process suspended.
    ///   - arch: The architecture to run a universal binary as.
    ///   - checkedAllocations: Spawn the process with checked allocations enabled.
    public static func spawnProcess(
        device: String,
        executable: String,
        arguments: [String] = [],
        environment: [String: String] = [:],
        waitForDebugger: Bool = false,
        arch: SimctlArchitecture? = nil,
        checkedAllocations: Bool = false
    ) -> Self {
        var args = ArgumentList(["spawn"])
        args.flag("--wait-for-debugger", waitForDebugger)
        args.equalsOption("--arch", arch?.rawValue)
        args.flag("--checked-allocations", checkedAllocations)
        return Self(arguments: args.arguments, operands: [device, executable] + arguments, childEnvironment: environment)
    }

    /// **Mutating**: `openurl <device> <url>`.
    public static func openURL(device: String, url: String) -> Self {
        Self(arguments: ["openurl", device, url])
    }

    /// `get_app_container <device> <bundle id> [container]`: prints the path of an installed app's
    /// container. simctl prints the `.app` bundle when `container` is `nil`.
    public static func getAppContainer(device: String, bundleID: String, container: SimctlAppContainer? = nil) -> Self {
        Self(arguments: ["get_app_container", device, bundleID] + (container.map { [$0.argument] } ?? []))
    }

    /// `getenv <device> <variable>`: reads an environment variable inside the booted device.
    public static func getenv(device: String, variable: String) -> Self {
        Self(arguments: ["getenv", device, variable])
    }

    /// `listapps <device>`: an old-style plist of the installed apps on stdout.
    public static func listApps(device: String) -> Self {
        Self(arguments: ["listapps", device])
    }

    /// `appinfo <device> <bundle id>`.
    public static func appInfo(device: String, bundleID: String) -> Self {
        Self(arguments: ["appinfo", device, bundleID])
    }

    // MARK: - Content and input

    /// **Mutating**: `addmedia <device> <paths>`: adds photos, live photos, videos, or contacts.
    public static func addMedia(device: String, paths: [String]) -> Self {
        Self(arguments: ["addmedia", device] + paths)
    }

    /// **Mutating**: `pbcopy [-v] <device>`: copies standard input onto the device pasteboard.
    public static func pbcopy(device: String, verbose: Bool = false) -> Self {
        Self(arguments: ["pbcopy"] + flag("-v", verbose) + [device])
    }

    /// `pbpaste [-v] <device>`: prints the device pasteboard.
    public static func pbpaste(device: String, verbose: Bool = false) -> Self {
        Self(arguments: ["pbpaste"] + flag("-v", verbose) + [device])
    }

    /// **Mutating**: `pbsync [-p] [-v] <source> <destination>`: copies one pasteboard onto another.
    ///
    /// - Parameters:
    ///   - source: A device, or `host` for the Mac pasteboard.
    ///   - destination: A device, or `host` for the Mac pasteboard.
    ///   - promise: Pass `-p` to provide secondary types as promised data. The command then keeps
    ///     running until something else replaces the pasteboard contents.
    ///   - verbose: Pass `-v` for verbose output.
    public static func pbsync(source: String, destination: String, promise: Bool = false, verbose: Bool = false) -> Self {
        var args = ArgumentList(["pbsync"])
        args.flag("-p", promise)
        args.flag("-v", verbose)
        args.append(contentsOf: [source, destination])
        return Self(arguments: args.arguments)
    }

    /// `io <device> <operation>`: screenshots, video recording, IO port inspection, and screen
    /// configuration. Recording and saving a screenshot write a host file;
    /// ``SimctlIOOperation/screenConfig(_:display:)`` is **Mutating**.
    public static func io(device: String, _ operation: SimctlIOOperation) -> Self {
        Self(arguments: ["io", device] + operation.arguments)
    }

    /// **Mutating**: `push <device> [bundle id] <path>`: sends a simulated push notification.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - bundleID: The target app. May be `nil` when the payload has a `Simulator Target Bundle` key.
    ///   - path: A JSON payload file, or `-` to read it from stdin.
    public static func push(device: String, bundleID: String? = nil, path: String) -> Self {
        Self(arguments: ["push", device] + (bundleID.map { [$0] } ?? []) + [path])
    }

    /// **Mutating**: `notify_post <device> <notification>`: posts a Darwin notification.
    public static func notifyPost(device: String, notification: String) -> Self {
        Self(arguments: ["notify_post", device, notification])
    }

    // MARK: - Device state

    /// **Mutating**: `privacy <device> <action> <service> [bundle id]`.
    ///
    /// - Parameters:
    ///   - device: A device UDID, a device name, or `booted`.
    ///   - action: Whether to grant, revoke, or reset the permission.
    ///   - service: The protected service.
    ///   - bundleID: Required by simctl for `grant` and `revoke`; optional for `reset`.
    public static func privacy(
        device: String,
        action: SimctlPrivacyAction,
        service: SimctlPrivacyService,
        bundleID: String? = nil
    ) -> Self {
        Self(arguments: ["privacy", device, action.rawValue, service.rawValue] + (bundleID.map { [$0] } ?? []))
    }

    /// `status_bar <device> <action>`. **Mutating** unless the action is ``SimctlStatusBarAction/list``.
    public static func statusBar(device: String, _ action: SimctlStatusBarAction) -> Self {
        Self(arguments: ["status_bar", device] + action.arguments)
    }

    /// `ui <device> <option>`. **Mutating** when the option carries a value to set.
    public static func ui(device: String, _ option: SimctlUIOption) -> Self {
        Self(arguments: ["ui", device] + option.arguments)
    }

    /// `location <device> <action>`. **Mutating** unless the action is ``SimctlLocationAction/list``.
    public static func location(device: String, _ action: SimctlLocationAction) -> Self {
        Self(arguments: ["location", device] + action.arguments)
    }

    /// **Mutating**: `keychain <device> <action>`.
    public static func keychain(device: String, _ action: SimctlKeychainAction) -> Self {
        Self(arguments: ["keychain", device] + action.arguments)
    }

    /// **Mutating**: `icloud_sync <device>`: triggers an iCloud sync.
    public static func icloudSync(device: String) -> Self {
        Self(arguments: ["icloud_sync", device])
    }

    /// **Mutating**: `logverbose [<device>] enable|disable`: turns verbose logging on or off. The
    /// device may need a reboot before the change takes effect.
    ///
    /// - Parameters:
    ///   - device: The device; `nil` affects every booted device.
    ///   - enabled: `enable` when `true`, `disable` when `false`.
    public static func logVerbose(device: String? = nil, enabled: Bool) -> Self {
        Self(arguments: ["logverbose"] + (device.map { [$0] } ?? []) + [enabled ? "enable" : "disable"])
    }

    // MARK: - Host

    /// `runtime <operation>`. **Mutating** for every operation but the two lists and `verify`.
    public static func runtime(_ operation: SimctlRuntimeOperation) -> Self {
        Self(arguments: ["runtime"] + operation.arguments)
    }

    /// **Mutating**: `personalization <action>`: manages the personalization manifests of
    /// simulator runtimes, which is host-wide state.
    public static func personalization(_ action: SimctlPersonalizationAction) -> Self {
        Self(arguments: ["personalization"] + action.arguments)
    }

    /// `diagnose [options]`: collects diagnostic information and logs into an archive.
    ///
    /// - Parameters:
    ///   - devices: Collect only from these devices, one `--udid=<device>` each. simctl collects from
    ///     every booted device when the list is empty.
    ///   - output: The output directory (`--output=<path>`); simctl uses a temporary directory when
    ///     `nil`.
    ///   - timeout: Seconds to wait for log collection (`--timeout=<seconds>`).
    ///   - noTimeout: Pass `-X` to run every diagnostic with no timeout, ignoring `timeout`.
    ///   - noArchive: Pass `--no-archive` to leave the collected files uncompressed.
    ///   - allLogs: Pass `--all-logs` to include logs of devices that are not booted. simctl then
    ///     ignores `devices`.
    ///   - dataContainer: Pass `--data-container` to include the booted devices' data directories.
    ///     The archive can then hold private information and app data containers, and grows larger.
    ///   - revealInFinder: Pass `false` for `-b`, which stops simctl from opening the archive in a
    ///     Finder window. simctl opens it by default.
    public static func diagnose(
        devices: [String] = [],
        output: String? = nil,
        timeout: Int? = nil,
        noTimeout: Bool = false,
        noArchive: Bool = false,
        allLogs: Bool = false,
        dataContainer: Bool = false,
        revealInFinder: Bool = true
    ) -> Self {
        var args = ArgumentList(["diagnose"])
        args.flag("-b", !revealInFinder)
        args.flag("-X", noTimeout)
        args.equalsOption("--timeout", timeout)
        args.equalsOption("--output", output)
        args.flag("--no-archive", noArchive)
        args.flag("--all-logs", allLogs)
        args.flag("--data-container", dataContainer)
        args.append(contentsOf: devices.map { "--udid=\($0)" })
        return Self(arguments: args.arguments)
    }
}
