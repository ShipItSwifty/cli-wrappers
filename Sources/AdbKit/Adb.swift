import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the Android Debug Bridge (`adb`) command.
///
/// Provides typed methods for `adb` operations. All execution goes through the injected
/// `ShellContext`. Device targeting, the adb server, networking, file transfer, app installation,
/// debugging, scripting, and the on-device tools reached through `adb shell` (`am`, `pm`,
/// `settings`, `input`, `wm`, `dumpsys`, `screencap`, `screenrecord`, `getprop`, `cmd`) are all
/// modelled as fluent methods so consumers do not have to compose raw shell strings.
///
/// Global options (``device(_:)``, ``device(selector:)``, ``serverHost(_:)``, ``serverPort(_:)``,
/// ``serverSocket(_:)``, ``listenOnAllInterfaces(_:)``, ``exitOnWriteError(_:)``) persist across
/// operations; selecting an operation replaces the previous one.
///
/// ## Usage
/// ```swift
/// // Install an APK on a specific device
/// try await Adb(context: context)
///     .device("emulator-5554")
///     .install(path: "./build/app-release.apk", replace: true)
///     .run()
///
/// // Launch an activity
/// try await Adb(context: context)
///     .device("emulator-5554")
///     .amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.string("mode", "test")]))
///     .run()
///
/// // List installed packages
/// let output = try await Adb(context: context).pmListPackages().run()
/// ```
public struct Adb: RunnableCommandFamily {
    private var spec: CommandSpec
    private var deviceSelector: AdbDeviceSelector?
    private var listensOnAllInterfaces = false
    private var serverHostName: String?
    private var serverPortNumber: Int?
    private var serverSocketSpec: String?
    private var exitsOnWriteError = false

    /// The shell context used when running this command family.
    public var context: ShellContext {
        spec.config.context
    }

    // MARK: - Init

    /// Creates an `Adb` command family bound to a shell context.
    ///
    /// The new client targets no device and has no operation selected. Chain an operation
    /// (e.g. ``devices(long:)``, ``install(path:replace:allowTestPackages:allowDowngrade:grantAllPermissions:instant:abi:streaming:)``)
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

    /// Builds the raw `adb` command: the global options (server, then device selection), then the
    /// selected operation. Pure: launches nothing.
    public func command() -> Command {
        var options = ArgumentList()
        options.flag("-a", listensOnAllInterfaces)
        options.option("-H", serverHostName)
        options.option("-P", serverPortNumber)
        options.option("-L", serverSocketSpec)
        options.append(contentsOf: deviceSelector?.arguments ?? [])
        options.flag("--exit-on-write-error", exitsOnWriteError)
        return modified(spec) { $0.globalArguments = options.arguments }.command()
    }

    // MARK: - Global options

    /// Targets the device with the given serial (`-s <serial>`), for every operation selected
    /// before or after this call. Shorthand for `device(selector: .serial(serial))`.
    ///
    /// - Parameter serial: The ADB serial of the target device, e.g. `"emulator-5554"`. `nil`
    ///   removes the device selection, so `adb` targets whichever single device is connected. An
    ///   empty string is passed through as `-s ""` for `adb` to reject; it does not clear the device.
    public func device(_ serial: String?) -> Self {
        device(selector: serial.map(AdbDeviceSelector.serial))
    }

    /// Selects the target device by serial (`-s`), transport id (`-t`), or the only USB (`-d`) or
    /// TCP/IP (`-e`) device, for every operation selected before or after this call. A later call
    /// replaces the selection; `nil` removes it.
    public func device(selector: AdbDeviceSelector?) -> Self {
        modified(self) { $0.deviceSelector = selector }
    }

    /// `-a`: has a server started by this command listen on all network interfaces, not just
    /// localhost.
    public func listenOnAllInterfaces(_ enabled: Bool = true) -> Self {
        modified(self) { $0.listensOnAllInterfaces = enabled }
    }

    /// `-H <host>`: the adb server's host name; `nil` removes it (`adb` defaults to `localhost`).
    public func serverHost(_ host: String?) -> Self {
        modified(self) { $0.serverHostName = host }
    }

    /// `-P <port>`: the adb server's port; `nil` removes it (`adb` defaults to `5037`).
    public func serverPort(_ port: Int?) -> Self {
        modified(self) { $0.serverPortNumber = port }
    }

    /// `-L <socket>`: the socket the adb server listens on, e.g. `tcp:localhost:5037`; `nil`
    /// removes it.
    public func serverSocket(_ socket: String?) -> Self {
        modified(self) { $0.serverSocketSpec = socket }
    }

    /// `--exit-on-write-error`: exit when stdout is closed.
    public func exitOnWriteError(_ enabled: Bool = true) -> Self {
        modified(self) { $0.exitsOnWriteError = enabled }
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the global options are kept.
    ///
    /// - Parameter arguments: Arguments passed after the `adb` executable and its global options.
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

    // MARK: - General

    /// `adb help` — Print the `adb` usage text.
    public func help() -> Self {
        operation(["help"])
    }

    /// `adb version` — Report the adb client version.
    public func version() -> Self {
        operation(["version"])
    }

    /// `adb devices [-l]` — List connected devices.
    ///
    /// - Parameter long: Pass `-l` to include the device transport id and product
    ///   metadata.
    public func devices(long: Bool = false) -> Self {
        operation(["devices"] + flag("-l", long))
    }

    // MARK: - Server lifecycle

    /// **Mutating**: `adb [--one-device <device>] start-server` — Ensure the local adb server is
    /// running.
    ///
    /// - Parameter oneDevice: Pass `--one-device` so the server only connects to this USB device,
    ///   named by serial number or USB device address.
    public func startServer(oneDevice: String? = nil) -> Self {
        operation(option("--one-device", oneDevice) + ["start-server"])
    }

    /// **Mutating**: `adb kill-server` — Stop the local adb server.
    public func killServer() -> Self {
        operation(["kill-server"])
    }

    /// **Mutating**: `adb reconnect [device|offline]` — Force a reconnect.
    ///
    /// - Parameter target: `nil` kicks the connection from the host side;
    ///   ``AdbReconnectTarget/device`` kicks it from the device side, and
    ///   ``AdbReconnectTarget/offline`` resets offline or unauthorized devices.
    public func reconnect(_ target: AdbReconnectTarget? = nil) -> Self {
        operation(["reconnect"] + (target.map { [$0.rawValue] } ?? []))
    }

    // MARK: - Networking

    /// **Mutating**: `adb connect <host>[:<port>]` — Connect to a device over TCP/IP.
    ///
    /// - Parameter host: The device's host, optionally followed by `:<port>` (`adb` defaults the
    ///   port to `5555`).
    public func connect(host: String) -> Self {
        operation(["connect", host])
    }

    /// **Mutating**: `adb disconnect [<host>[:<port>]]` — Disconnect from a TCP/IP device.
    ///
    /// - Parameter host: The device's host, optionally followed by `:<port>`; `nil` disconnects
    ///   every TCP/IP device.
    public func disconnect(host: String? = nil) -> Self {
        operation(["disconnect"] + (host.map { [$0] } ?? []))
    }

    /// **Mutating**: `adb pair --qr` or `adb pair <host>[:<port>] [<code>]` — Pair with a device
    /// for secure TCP/IP (wireless debugging) connections.
    ///
    /// A pairing code passed here is visible to other local users in `ps` while `adb` runs;
    /// leave it out to have `adb` prompt for it.
    public func pair(_ target: AdbPairTarget) -> Self {
        operation(["pair"] + target.arguments)
    }

    /// `adb mdns check` — Check whether mDNS discovery is available.
    public func mdnsCheck() -> Self {
        operation(["mdns", "check"])
    }

    /// `adb mdns services` — List every service discovered over mDNS.
    public func mdnsServices() -> Self {
        operation(["mdns", "services"])
    }

    // MARK: - Port forwarding

    /// `adb forward --list` — List every device's forwarded sockets.
    public func listForwards() -> Self {
        operation(["forward", "--list"])
    }

    /// **Mutating**: `adb forward [--no-rebind] <local> <remote>` — Forward a host socket to the
    /// device.
    ///
    /// ```swift
    /// adb.forward(local: .tcp(8080), remote: .tcp(8080))
    /// adb.forward(local: .tcp(0), remote: .localAbstract("chrome_devtools_remote"))
    /// ```
    ///
    /// - Parameters:
    ///   - local: The host socket; ``AdbSocket/tcp(_:)`` with port `0` picks any open port.
    ///   - remote: The device socket.
    ///   - noRebind: Pass `--no-rebind` to fail if `local` is already forwarded.
    public func forward(local: AdbSocket, remote: AdbSocket, noRebind: Bool = false) -> Self {
        operation(["forward"] + flag("--no-rebind", noRebind) + [local.rawValue, remote.rawValue])
    }

    /// **Mutating**: `adb forward --remove <local>` — Remove one forward.
    public func removeForward(local: AdbSocket) -> Self {
        operation(["forward", "--remove", local.rawValue])
    }

    /// **Mutating**: `adb forward --remove-all` — Remove every forward.
    public func removeAllForwards() -> Self {
        operation(["forward", "--remove-all"])
    }

    /// `adb reverse --list` — List the device's reverse socket connections.
    public func listReverses() -> Self {
        operation(["reverse", "--list"])
    }

    /// **Mutating**: `adb reverse [--no-rebind] <remote> <local>` — Expose a host socket to the
    /// device.
    ///
    /// - Parameters:
    ///   - remote: The device socket (`tcp`, `localabstract`, `localreserved`, or
    ///     `localfilesystem`); ``AdbSocket/tcp(_:)`` with port `0` picks any open port.
    ///   - local: The host socket.
    ///   - noRebind: Pass `--no-rebind` to fail if `remote` is already reversed.
    public func reverse(remote: AdbSocket, local: AdbSocket, noRebind: Bool = false) -> Self {
        operation(["reverse"] + flag("--no-rebind", noRebind) + [remote.rawValue, local.rawValue])
    }

    /// **Mutating**: `adb reverse --remove <remote>` — Remove one reverse socket connection.
    public func removeReverse(remote: AdbSocket) -> Self {
        operation(["reverse", "--remove", remote.rawValue])
    }

    /// **Mutating**: `adb reverse --remove-all` — Remove every reverse socket connection.
    public func removeAllReverses() -> Self {
        operation(["reverse", "--remove-all"])
    }

    // MARK: - File transfer

    /// **Mutating**: `adb push [--sync] [-n] [-q] [-z <algorithm> | -Z] <local>... <remote>` — Copy
    /// local files or directories to the device.
    ///
    /// - Parameters:
    ///   - local: The host files or directories to copy.
    ///   - remote: The destination on the device.
    ///   - sync: Pass `--sync` to push only files whose timestamps differ from the device's.
    ///   - dryRun: Pass `-n` to push without storing to the file system.
    ///   - quiet: Pass `-q` to suppress progress messages.
    ///   - compression: The transfer compression; `nil` leaves `adb`'s default.
    public func push(
        local: [String],
        remote: String,
        sync: Bool = false,
        dryRun: Bool = false,
        quiet: Bool = false,
        compression: AdbCompression? = nil
    ) -> Self {
        var args = ArgumentList(["push"])
        args.flag("--sync", sync)
        args.flag("-n", dryRun)
        args.flag("-q", quiet)
        args.append(contentsOf: compression?.arguments ?? [])
        args.append(contentsOf: local)
        args.append(remote)
        return operation(args.arguments)
    }

    /// `adb pull [-a] [-q] [-z <algorithm> | -Z] <remote>... <local>` — Copy files or directories
    /// from the device.
    ///
    /// - Parameters:
    ///   - remote: The device files or directories to copy.
    ///   - local: The destination on the host.
    ///   - preserveAttributes: Pass `-a` to preserve file timestamps and mode.
    ///   - quiet: Pass `-q` to suppress progress messages.
    ///   - compression: The transfer compression; `nil` leaves `adb`'s default.
    public func pull(
        remote: [String],
        local: String,
        preserveAttributes: Bool = false,
        quiet: Bool = false,
        compression: AdbCompression? = nil
    ) -> Self {
        var args = ArgumentList(["pull"])
        args.flag("-a", preserveAttributes)
        args.flag("-q", quiet)
        args.append(contentsOf: compression?.arguments ?? [])
        args.append(contentsOf: remote)
        args.append(local)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb sync [-l] [-n] [-q] [-z <algorithm> | -Z] [<partition>]` — Sync a local
    /// platform build from `$ANDROID_PRODUCT_OUT` to the device.
    ///
    /// - Parameters:
    ///   - partition: The partition to sync; `nil` leaves `adb`'s default, `all`.
    ///   - listOnly: Pass `-l` to list the files that would be copied without copying them.
    ///   - dryRun: Pass `-n` to push without storing to the file system.
    ///   - quiet: Pass `-q` to suppress progress messages.
    ///   - compression: The transfer compression; `nil` leaves `adb`'s default.
    public func sync(
        _ partition: AdbSyncPartition? = nil,
        listOnly: Bool = false,
        dryRun: Bool = false,
        quiet: Bool = false,
        compression: AdbCompression? = nil
    ) -> Self {
        var args = ArgumentList(["sync"])
        args.flag("-l", listOnly)
        args.flag("-n", dryRun)
        args.flag("-q", quiet)
        args.append(contentsOf: compression?.arguments ?? [])
        if let partition {
            args.append(partition.rawValue)
        }
        return operation(args.arguments)
    }

    // MARK: - Shell

    /// `adb shell [-e <escape>] [-n] [-T | -t | -tt] [-x] <command>` — Execute a free-form shell
    /// command on the device.
    ///
    /// Prefer the typed helpers (`amStartActivity`, `pmGrantPermission`, etc.)
    /// when one fits; this method exists as an escape hatch for commands that
    /// are not yet modelled. The command is passed verbatim to the on-device
    /// shell, which will tokenise on whitespace and metacharacters.
    ///
    /// - Parameters:
    ///   - command: The command line to run on the device.
    ///   - escapeCharacter: Pass `-e` with the escape character for an interactive session, or
    ///     `"none"`; `nil` leaves `adb`'s default, `~`.
    ///   - noStdin: Pass `-n` so the remote command does not read stdin.
    ///   - pty: Pass `-T`, `-t`, or `-tt` to control pseudo-terminal allocation.
    ///   - disableExitCodes: Pass `-x` to disable remote exit codes and stdout/stderr separation.
    public func shell(
        _ command: String,
        escapeCharacter: String? = nil,
        noStdin: Bool = false,
        pty: AdbShellPTY? = nil,
        disableExitCodes: Bool = false
    ) -> Self {
        var args = ArgumentList(["shell"])
        args.option("-e", escapeCharacter)
        args.flag("-n", noStdin)
        args.append(contentsOf: pty.map { [$0.rawValue] } ?? [])
        args.flag("-x", disableExitCodes)
        args.append(command)
        return operation(args.arguments)
    }

    // MARK: - App installation

    /// **Mutating**: `adb install [-r] [-t] [-d] [-g] [--instant] [--abi <abi>] [--streaming | --no-streaming] <apk>`
    /// — Install an APK on the device.
    ///
    /// - Parameters:
    ///   - path: Path to the APK file.
    ///   - replace: Pass `-r` to replace an existing installation.
    ///   - allowTestPackages: Pass `-t` to allow `android:testOnly` APKs (e.g. debug or
    ///     instrumentation test APKs built by Android Studio).
    ///   - allowDowngrade: Pass `-d` to allow a version code downgrade (debuggable packages only).
    ///   - grantAllPermissions: Pass `-g` to grant every runtime permission listed in the manifest,
    ///     so UI tests do not stall on permission dialogs.
    ///   - instant: Pass `--instant` to install the app as an ephemeral (instant) app.
    ///   - abi: Pass `--abi` to override the platform's default ABI.
    ///   - streaming: `true` passes `--streaming` (stream the APK straight into the package
    ///     manager), `false` passes `--no-streaming` (push, then install); `nil` leaves `adb`'s
    ///     choice.
    public func install(
        path: String,
        replace: Bool = false,
        allowTestPackages: Bool = false,
        allowDowngrade: Bool = false,
        grantAllPermissions: Bool = false,
        instant: Bool = false,
        abi: String? = nil,
        streaming: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["install"])
        args.append(
            contentsOf: Self.installOptions(
                replace: replace, allowTestPackages: allowTestPackages, allowDowngrade: allowDowngrade, partial: false,
                grantAllPermissions: grantAllPermissions, instant: instant, abi: abi, streaming: streaming))
        args.append(path)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb install-multiple [-r] [-t] [-d] [-p] [-g] [--instant] [--abi <abi>] [--streaming | --no-streaming] <apk>...`
    /// — Install the APKs of one package (a base APK and its splits) in one session.
    ///
    /// - Parameters:
    ///   - paths: The base APK and its splits.
    ///   - partial: Pass `-p` for a partial install: new splits on top of the installed package.
    ///   - Other parameters: As in
    ///     ``install(path:replace:allowTestPackages:allowDowngrade:grantAllPermissions:instant:abi:streaming:)``.
    public func installMultiple(
        paths: [String],
        replace: Bool = false,
        allowTestPackages: Bool = false,
        allowDowngrade: Bool = false,
        partial: Bool = false,
        grantAllPermissions: Bool = false,
        instant: Bool = false,
        abi: String? = nil,
        streaming: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["install-multiple"])
        args.append(
            contentsOf: Self.installOptions(
                replace: replace, allowTestPackages: allowTestPackages, allowDowngrade: allowDowngrade, partial: partial,
                grantAllPermissions: grantAllPermissions, instant: instant, abi: abi, streaming: streaming))
        args.append(contentsOf: paths)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb install-multi-package [-r] [-t] [-d] [-p] [-g] [--instant] [--abi <abi>] [--streaming | --no-streaming] <apk>...`
    /// — Install one or more packages atomically.
    ///
    /// - Parameters:
    ///   - paths: The packages' APKs.
    ///   - partial: Pass `-p` for a partial install.
    ///   - Other parameters: As in
    ///     ``install(path:replace:allowTestPackages:allowDowngrade:grantAllPermissions:instant:abi:streaming:)``.
    public func installMultiPackage(
        paths: [String],
        replace: Bool = false,
        allowTestPackages: Bool = false,
        allowDowngrade: Bool = false,
        partial: Bool = false,
        grantAllPermissions: Bool = false,
        instant: Bool = false,
        abi: String? = nil,
        streaming: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["install-multi-package"])
        args.append(
            contentsOf: Self.installOptions(
                replace: replace, allowTestPackages: allowTestPackages, allowDowngrade: allowDowngrade, partial: partial,
                grantAllPermissions: grantAllPermissions, instant: instant, abi: abi, streaming: streaming))
        args.append(contentsOf: paths)
        return operation(args.arguments)
    }

    /// **Mutating**: `adb uninstall [-k] <package>` — Uninstall the given package.
    ///
    /// - Parameter keepData: Pass `-k` to keep the app's data and cache directories.
    public func uninstall(package: String, keepData: Bool = false) -> Self {
        operation(["uninstall"] + flag("-k", keepData) + [package])
    }

    // MARK: - Debugging

    /// `adb bugreport [<path>]` — Write a bug report.
    ///
    /// - Parameter path: The zip file or directory to write to; `nil` leaves `adb`'s default,
    ///   `bugreport.zip`. Devices without zipped bug reports write to stdout.
    public func bugreport(path: String? = nil) -> Self {
        operation(["bugreport"] + (path.map { [$0] } ?? []))
    }

    /// `adb jdwp` — List the pids of processes hosting a JDWP transport. The command keeps
    /// tracking new processes until interrupted: spawn it or bound it with a timeout.
    public func jdwp() -> Self {
        operation(["jdwp"])
    }

    /// `adb logcat [-c] [-d] [<option>...] [<filter>...]` — Read or clear logcat output.
    ///
    /// `adb` escapes these arguments for the device shell itself, so they are passed unquoted.
    ///
    /// ```swift
    /// adb.logcat(dump: true, filters: ["ExampleApp:D", "*:S"], options: [.format(.time), .buffer(.crash)])
    /// ```
    ///
    /// - Parameters:
    ///   - clear: Pass `-c` to clear the buffer and exit. Clearing mutates device state.
    ///   - dump: Pass `-d` to dump the current buffer and exit instead of streaming. Without
    ///     `-d` (and without `-c` or an option that exits), logcat never exits on its own: spawn it
    ///     and read the live stream, or bound it with a timeout, instead of awaiting `run()`.
    ///   - filters: Filter specifications, `<tag>[:priority]` (e.g. `["*:E"]` for errors only).
    ///   - options: The other `logcat` options, rendered in the order given.
    public func logcat(
        clear: Bool = false,
        dump: Bool = false,
        filters: [String] = [],
        options: [AdbLogcatOption] = []
    ) -> Self {
        var args = ArgumentList(["logcat"])
        args.flag("-c", clear)
        args.flag("-d", dump)
        args.append(contentsOf: options.flatMap(\.arguments))
        args.append(contentsOf: filters)
        return operation(args.arguments)
    }

    // MARK: - Security

    /// **Mutating**: `adb disable-verity` — Disable dm-verity checking on userdebug builds.
    public func disableVerity() -> Self {
        operation(["disable-verity"])
    }

    /// **Mutating**: `adb enable-verity` — Re-enable dm-verity checking on userdebug builds.
    public func enableVerity() -> Self {
        operation(["enable-verity"])
    }

    /// **Mutating**: `adb keygen <path>` — Generate an adb key pair; the private key is written to
    /// `path` and the public key next to it.
    public func keygen(path: String) -> Self {
        operation(["keygen", path])
    }

    // MARK: - Scripting

    /// `adb wait-for[-<transport>]-<state>` — Block until a device reaches `state`.
    ///
    /// ```swift
    /// adb.waitFor(.device)
    /// adb.waitFor(.bootloader, transport: .usb)
    /// ```
    ///
    /// - Parameters:
    ///   - state: The state to wait for.
    ///   - transport: The transport to wait on; `nil` leaves `adb`'s default, `any`.
    public func waitFor(_ state: AdbWaitState, transport: AdbWaitTransport? = nil) -> Self {
        let transportPart = transport.map { "-\($0.rawValue)" } ?? ""
        return operation(["wait-for\(transportPart)-\(state.rawValue)"])
    }

    /// `adb get-state` — Print `offline`, `bootloader`, or `device`.
    public func getState() -> Self {
        operation(["get-state"])
    }

    /// `adb get-serialno` — Print the device's serial number.
    public func getSerialNumber() -> Self {
        operation(["get-serialno"])
    }

    /// `adb get-devpath` — Print the device path.
    public func getDevicePath() -> Self {
        operation(["get-devpath"])
    }

    /// **Mutating**: `adb remount [-R]` — Remount the device's partitions read-write.
    ///
    /// - Parameter rebootIfRequired: Pass `-R` to reboot the device automatically when the remount
    ///   needs it.
    public func remount(rebootIfRequired: Bool = false) -> Self {
        operation(["remount"] + flag("-R", rebootIfRequired))
    }

    /// **Mutating**: `adb reboot [<target>]` — Reboot the device.
    ///
    /// - Parameter target: The mode to reboot into; `nil` boots the system image.
    public func reboot(_ target: AdbRebootTarget? = nil) -> Self {
        operation(["reboot"] + (target.map { [$0.rawValue] } ?? []))
    }

    /// **Mutating**: `adb sideload <path>` — Sideload a full OTA package.
    public func sideload(path: String) -> Self {
        operation(["sideload", path])
    }

    /// **Mutating**: `adb root` — Restart adbd on the device with root permissions.
    public func root() -> Self {
        operation(["root"])
    }

    /// **Mutating**: `adb unroot` — Restart adbd on the device without root permissions.
    public func unroot() -> Self {
        operation(["unroot"])
    }

    /// **Mutating**: `adb usb` — Restart adbd on the device listening on USB.
    public func usb() -> Self {
        operation(["usb"])
    }

    /// **Mutating**: `adb tcpip <port>` — Restart adbd on the device listening on TCP `port`.
    public func tcpip(port: Int) -> Self {
        operation(["tcpip", String(port)])
    }

    // MARK: - USB

    /// **Mutating**: `adb attach` — Attach a detached USB device.
    public func attach() -> Self {
        operation(["attach"])
    }

    /// **Mutating**: `adb detach` — Detach from a USB device so other processes can use it.
    public func detach() -> Self {
        operation(["detach"])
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
    /// adb.amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.bool("debug", true)]), wait: true)
    ///
    /// // Open a URL or deep link
    /// adb.amStartActivity(.view(url: "https://example.com/item/1"))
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

    // MARK: - File removal

    /// **Mutating**: `adb shell rm [-f] <path>` — Remove a file on the device.
    ///
    /// - Parameters:
    ///   - path: Path on the device.
    ///   - force: Pass `-f` to ignore a missing file.
    public func removeFile(path: String, force: Bool = false) -> Self {
        shellOperation(["rm"] + flag("-f", force) + [path])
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

    // MARK: - Internal

    func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }

    /// Selects `adb shell <arguments>`, quoting each argument so the device shell reads it as one word.
    func shellOperation(_ arguments: [String]) -> Self {
        operation(["shell"] + arguments.map(quoteShellArgument))
    }

    private static func installOptions(
        replace: Bool,
        allowTestPackages: Bool,
        allowDowngrade: Bool,
        partial: Bool,
        grantAllPermissions: Bool,
        instant: Bool,
        abi: String?,
        streaming: Bool?
    ) -> [String] {
        var args = ArgumentList()
        args.flag("-r", replace)
        args.flag("-t", allowTestPackages)
        args.flag("-d", allowDowngrade)
        args.flag("-p", partial)
        args.flag("-g", grantAllPermissions)
        args.flag("--instant", instant)
        args.option("--abi", abi)
        args.toggle("streaming", streaming)
        return args.arguments
    }
}
