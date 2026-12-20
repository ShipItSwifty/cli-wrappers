import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `simctl`, the simulator control tool: `simctl [--set <path>] [--profiles <path>]
/// <subcommand> …`.
///
/// `deviceSet(_:)` and `profiles(_:)` are options that persist; each subcommand is an operation, and
/// selecting another replaces it with its arguments, environment, and trailing arguments. Each
/// operation has a ``SimctlCommand`` factory of the same name. A `device` is a device UDID, a device
/// name, or `booted`.
///
/// ```swift
/// let boot = try await Simctl(context: shell).boot(device: udid).run()
/// let launch = try await Simctl(context: shell)
///     .launch(device: "booted", bundleID: "com.example.app", environment: ["MODE": "test"])
///     .run()
/// ```
public struct Simctl: RunnableCommandFamily {
    private var spec: CommandSpec
    private var childEnvironment: [String: String] = [:]
    private var operands: [String] = []
    private var deviceSetPath: String?
    private var profilesPath: String?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `simctl` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `simctl` is started; by default `xcrun simctl`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "simctl"), context: context)
    }

    init(spec: CommandSpec) {
        self.spec = spec
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `simctl` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `simctl` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--set <path>`: the device set to use instead of the default one; `nil` removes it.
    ///
    /// The path renders as a separate argument, which simctl reads as the value even when it starts
    /// with a dash; simctl rejects the `--set=<path>` form.
    public func deviceSet(_ path: String?) -> Self {
        modified(self) { $0.deviceSetPath = path }
    }

    /// `--profiles <path>`: the directory to load device type and runtime profiles from; `nil`
    /// removes it.
    ///
    /// Like ``deviceSet(_:)``, the path renders as a separate argument, the only form simctl accepts.
    public func profiles(_ path: String?) -> Self {
        modified(self) { $0.profilesPath = path }
    }

    // MARK: - Operations

    /// Selects a typed `simctl` operation, replacing the current one.
    public func command(_ value: SimctlCommand) -> Self {
        modified(self) {
            $0.spec.select(value.leadingArguments)
            $0.operands = value.operands
            $0.childEnvironment = value.childEnvironment
        }
    }

    /// See ``SimctlCommand/help(_:)``.
    public func help(_ subcommand: String? = nil) -> Self {
        command(.help(subcommand))
    }

    /// See ``SimctlCommand/list(_:searchTerm:json:jsonOutput:noEscapeSlashes:verbose:)``.
    public func list(
        _ target: SimctlListTarget? = nil,
        searchTerm: String? = nil,
        json: Bool = false,
        jsonOutput: SimctlJSONDestination? = nil,
        noEscapeSlashes: Bool = false,
        verbose: Bool = false
    ) -> Self {
        command(
            .list(
                target,
                searchTerm: searchTerm,
                json: json,
                jsonOutput: jsonOutput,
                noEscapeSlashes: noEscapeSlashes,
                verbose: verbose
            ))
    }

    /// **Mutating**: see ``SimctlCommand/create(name:deviceType:runtime:)``.
    public func create(name: String, deviceType: String, runtime: String? = nil) -> Self {
        command(.create(name: name, deviceType: deviceType, runtime: runtime))
    }

    /// **Mutating**: see ``SimctlCommand/clone(device:to:destinationDeviceSet:)``.
    public func clone(device: String, to name: String, destinationDeviceSet: String? = nil) -> Self {
        command(.clone(device: device, to: name, destinationDeviceSet: destinationDeviceSet))
    }

    /// **Mutating**: see ``SimctlCommand/delete(devices:)``.
    public func delete(devices: [String]) -> Self {
        command(.delete(devices: devices))
    }

    /// **Mutating**: see ``SimctlCommand/boot(device:arch:disabledJobs:enabledJobs:checkedAllocations:environment:)``.
    public func boot(
        device: String,
        arch: SimctlArchitecture? = nil,
        disabledJobs: [String] = [],
        enabledJobs: [String] = [],
        checkedAllocations: Bool = false,
        environment: [String: String] = [:]
    ) -> Self {
        command(
            .boot(
                device: device,
                arch: arch,
                disabledJobs: disabledJobs,
                enabledJobs: enabledJobs,
                checkedAllocations: checkedAllocations,
                environment: environment
            ))
    }

    /// **Mutating**: see ``SimctlCommand/reboot(device:environment:)``.
    public func reboot(device: String, environment: [String: String] = [:]) -> Self {
        command(.reboot(device: device, environment: environment))
    }

    /// See ``SimctlCommand/bootStatus(device:boot:continuous:dataMigration:)``.
    public func bootStatus(device: String, boot: Bool = false, continuous: Bool = false, dataMigration: Bool = false) -> Self {
        command(.bootStatus(device: device, boot: boot, continuous: continuous, dataMigration: dataMigration))
    }

    /// **Mutating**: see ``SimctlCommand/shutdown(device:)``.
    public func shutdown(device: String) -> Self {
        command(.shutdown(device: device))
    }

    /// **Mutating**: see ``SimctlCommand/erase(devices:)``.
    public func erase(devices: [String]) -> Self {
        command(.erase(devices: devices))
    }

    /// **Mutating**: see ``SimctlCommand/rename(device:to:)``.
    public func rename(device: String, to name: String) -> Self {
        command(.rename(device: device, to: name))
    }

    /// **Mutating**: see ``SimctlCommand/upgrade(device:runtime:)``.
    public func upgrade(device: String, runtime: String) -> Self {
        command(.upgrade(device: device, runtime: runtime))
    }

    /// **Mutating**: see ``SimctlCommand/pair(watch:phone:)``.
    public func pair(watch: String, phone: String) -> Self {
        command(.pair(watch: watch, phone: phone))
    }

    /// **Mutating**: see ``SimctlCommand/unpair(pair:)``.
    public func unpair(pair: String) -> Self {
        command(.unpair(pair: pair))
    }

    /// **Mutating**: see ``SimctlCommand/pairActivate(pair:)``.
    public func pairActivate(pair: String) -> Self {
        command(.pairActivate(pair: pair))
    }

    /// **Mutating**: see ``SimctlCommand/install(device:path:)``.
    public func install(device: String, path: String) -> Self {
        command(.install(device: device, path: path))
    }

    /// **Mutating**: see ``SimctlCommand/installAppData(device:path:)``.
    public func installAppData(device: String, path: String) -> Self {
        command(.installAppData(device: device, path: path))
    }

    /// **Mutating**: see ``SimctlCommand/uninstall(device:bundleID:)``.
    public func uninstall(device: String, bundleID: String) -> Self {
        command(.uninstall(device: device, bundleID: bundleID))
    }

    /// **Mutating**: see ``SimctlCommand/launch(device:bundleID:arguments:environment:terminateRunning:waitForDebugger:output:arch:checkedAllocations:)``.
    public func launch(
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
        command(
            .launch(
                device: device,
                bundleID: bundleID,
                arguments: arguments,
                environment: environment,
                terminateRunning: terminateRunning,
                waitForDebugger: waitForDebugger,
                output: output,
                arch: arch,
                checkedAllocations: checkedAllocations
            ))
    }

    /// **Mutating**: see ``SimctlCommand/terminate(device:bundleID:)``.
    public func terminate(device: String, bundleID: String) -> Self {
        command(.terminate(device: device, bundleID: bundleID))
    }

    /// See ``SimctlCommand/spawnProcess(device:executable:arguments:environment:waitForDebugger:arch:checkedAllocations:)``.
    public func spawnProcess(
        device: String,
        executable: String,
        arguments: [String] = [],
        environment: [String: String] = [:],
        waitForDebugger: Bool = false,
        arch: SimctlArchitecture? = nil,
        checkedAllocations: Bool = false
    ) -> Self {
        command(
            .spawnProcess(
                device: device,
                executable: executable,
                arguments: arguments,
                environment: environment,
                waitForDebugger: waitForDebugger,
                arch: arch,
                checkedAllocations: checkedAllocations
            ))
    }

    /// **Mutating**: see ``SimctlCommand/openURL(device:url:)``.
    public func openURL(device: String, url: String) -> Self {
        command(.openURL(device: device, url: url))
    }

    /// See ``SimctlCommand/getAppContainer(device:bundleID:container:)``.
    public func getAppContainer(device: String, bundleID: String, container: SimctlAppContainer? = nil) -> Self {
        command(.getAppContainer(device: device, bundleID: bundleID, container: container))
    }

    /// See ``SimctlCommand/getenv(device:variable:)``.
    public func getenv(device: String, variable: String) -> Self {
        command(.getenv(device: device, variable: variable))
    }

    /// See ``SimctlCommand/listApps(device:)``.
    public func listApps(device: String) -> Self {
        command(.listApps(device: device))
    }

    /// See ``SimctlCommand/appInfo(device:bundleID:)``.
    public func appInfo(device: String, bundleID: String) -> Self {
        command(.appInfo(device: device, bundleID: bundleID))
    }

    /// **Mutating**: see ``SimctlCommand/addMedia(device:paths:)``.
    public func addMedia(device: String, paths: [String]) -> Self {
        command(.addMedia(device: device, paths: paths))
    }

    /// **Mutating**: see ``SimctlCommand/pbcopy(device:verbose:)``.
    public func pbcopy(device: String, verbose: Bool = false) -> Self {
        command(.pbcopy(device: device, verbose: verbose))
    }

    /// See ``SimctlCommand/pbpaste(device:verbose:)``.
    public func pbpaste(device: String, verbose: Bool = false) -> Self {
        command(.pbpaste(device: device, verbose: verbose))
    }

    /// **Mutating**: see ``SimctlCommand/pbsync(source:destination:promise:verbose:)``.
    public func pbsync(source: String, destination: String, promise: Bool = false, verbose: Bool = false) -> Self {
        command(.pbsync(source: source, destination: destination, promise: promise, verbose: verbose))
    }

    /// See ``SimctlCommand/io(device:_:)``.
    public func io(device: String, _ operation: SimctlIOOperation) -> Self {
        command(.io(device: device, operation))
    }

    /// **Mutating**: see ``SimctlCommand/push(device:bundleID:path:)``.
    public func push(device: String, bundleID: String? = nil, path: String) -> Self {
        command(.push(device: device, bundleID: bundleID, path: path))
    }

    /// **Mutating**: see ``SimctlCommand/notifyPost(device:notification:)``.
    public func notifyPost(device: String, notification: String) -> Self {
        command(.notifyPost(device: device, notification: notification))
    }

    /// **Mutating**: see ``SimctlCommand/privacy(device:action:service:)``.
    public func privacy(device: String, action: SimctlPrivacyAction, service: SimctlPrivacyService) -> Self {
        command(.privacy(device: device, action: action, service: service))
    }

    /// See ``SimctlCommand/statusBar(device:_:)``.
    public func statusBar(device: String, _ action: SimctlStatusBarAction) -> Self {
        command(.statusBar(device: device, action))
    }

    /// See ``SimctlCommand/ui(device:_:)``.
    public func ui(device: String, _ option: SimctlUIOption) -> Self {
        command(.ui(device: device, option))
    }

    /// See ``SimctlCommand/location(device:_:)``.
    public func location(device: String, _ action: SimctlLocationAction) -> Self {
        command(.location(device: device, action))
    }

    /// **Mutating**: see ``SimctlCommand/keychain(device:_:)``.
    public func keychain(device: String, _ action: SimctlKeychainAction) -> Self {
        command(.keychain(device: device, action))
    }

    /// **Mutating**: see ``SimctlCommand/icloudSync(device:)``.
    public func icloudSync(device: String) -> Self {
        command(.icloudSync(device: device))
    }

    /// **Mutating**: see ``SimctlCommand/logVerbose(device:enabled:)``.
    public func logVerbose(device: String? = nil, enabled: Bool) -> Self {
        command(.logVerbose(device: device, enabled: enabled))
    }

    /// See ``SimctlCommand/runtime(_:)``.
    public func runtime(_ operation: SimctlRuntimeOperation) -> Self {
        command(.runtime(operation))
    }

    /// **Mutating**: see ``SimctlCommand/personalization(_:)``.
    public func personalization(_ action: SimctlPersonalizationAction) -> Self {
        command(.personalization(action))
    }

    /// See ``SimctlCommand/diagnose(devices:output:timeout:noTimeout:noArchive:allLogs:dataContainer:revealInFinder:)``.
    public func diagnose(
        devices: [String] = [],
        output: String? = nil,
        timeout: Int? = nil,
        noTimeout: Bool = false,
        noArchive: Bool = false,
        allLogs: Bool = false,
        dataContainer: Bool = false,
        revealInFinder: Bool = true
    ) -> Self {
        command(
            .diagnose(
                devices: devices,
                output: output,
                timeout: timeout,
                noTimeout: noTimeout,
                noArchive: noArchive,
                allLogs: allLogs,
                dataContainer: dataContainer,
                revealInFinder: revealInFinder
            ))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation
    /// and its environment; configured options are kept.
    public func custom(_ arguments: [String]) -> Self {
        command(SimctlCommand(arguments: arguments))
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// For `launch` and `spawn` they go before the device, so a flag reaches simctl rather than the
    /// app: `simctl launch <options> <trailing arguments> <device> <bundle id> [app arguments]`.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `simctl` command. Pure: launches nothing.
    ///
    /// The selected operation's environment is set as `SIMCTL_CHILD_<name>` variables, except where
    /// the tool configuration already sets or unsets that name.
    public func command() -> Command {
        var options = ArgumentList()
        options.option("--set", deviceSetPath)
        options.option("--profiles", profilesPath)
        let command = modified(spec) {
            $0.globalArguments = options.arguments
            $0.trailingArguments += operands
        }
        .command()
        guard !childEnvironment.isEmpty else { return command }

        var overrides: [String: String] = [:]
        for (name, value) in childEnvironment {
            let key = "SIMCTL_CHILD_\(name)"
            if command.environmentOverrides[key] == nil && !command.unsetEnvironmentVariables.contains(key) {
                overrides[key] = value
            }
        }
        return command.env(overrides)
    }
}
