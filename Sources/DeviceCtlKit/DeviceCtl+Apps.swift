import Foundation
internal import WrapperSupport

// App installation and `device process`: launching, signalling, and watching processes.
extension DeviceCtl {
    // MARK: - Install

    /// `device install app --device <device> [<columns>] -- <path>`: installs an `.app` bundle. The
    /// JSON result carries the installed app's `launchServicesIdentifier`, which
    /// ``DeviceCtlLaunchOptions/launchPersistentIdentifier`` accepts.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - path: The app bundle on the host.
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - columns: Table columns for the human-readable result.
    public func install(path: String, device: String, columns: DeviceCtlColumnOptions = DeviceCtlColumnOptions()) -> Self {
        deviceOperation(["device", "install", "app"], device: device, columns.arguments, positionals: [path])
    }

    /// `device uninstall app --device <device> -- <bundleID>`.
    ///
    /// **Mutating**.
    public func uninstall(bundleID: String, device: String) -> Self {
        deviceOperation(["device", "uninstall", "app"], device: device, positionals: [bundleID])
    }

    // MARK: - Launch

    /// `device process launch --device <device> [<options>] -- <bundleID> [<arguments>]`.
    ///
    /// Every devicectl option precedes a `--`, so an app argument such as `-v` or `--timeout` reaches
    /// the app and is never claimed by devicectl.
    ///
    /// > Important: `environment` is passed in argv as `--environment-variables <json>`, which every
    /// > local user can read from the process list while devicectl runs. For a secret, set it in the
    /// > shell context's environment with a `DEVICECTL_CHILD_` prefix instead, which devicectl
    /// > passes to the app's environment. A non-empty `environment` overrides every
    /// > `DEVICECTL_CHILD_` variable.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - bundleID: The bundle identifier of, or path on the device to, the app.
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - terminateExisting: Terminate a running instance first (`--terminate-existing`).
    ///   - console: Attach to the app's stdout and wait for it to exit (`--console`). devicectl
    ///     rejects `--json-output -` with this; pass a file path.
    ///   - startStopped: Launch suspended, waiting for a debugger (`--start-stopped`).
    ///   - environment: Encoded as the JSON object `--environment-variables` expects, keys sorted.
    ///   - payloadURL: A URL for the app to open during launch (`--payload-url`).
    ///   - options: User, working directory, architecture, activation, display, sanitizers, and the
    ///     persistent identifier.
    ///   - arguments: Passed to the app after its bundle identifier.
    public func launch(
        bundleID: String,
        device: String,
        terminateExisting: Bool = false,
        console: Bool = false,
        startStopped: Bool = false,
        environment: [String: String] = [:],
        payloadURL: String? = nil,
        options: DeviceCtlLaunchOptions = DeviceCtlLaunchOptions(),
        arguments: [String] = []
    ) -> Self {
        var values = ArgumentList(options.arguments)
        values.flag("--terminate-existing", terminateExisting)
        values.flag("--console", console)
        values.flag("--start-stopped", startStopped)
        if !environment.isEmpty {
            values.option("--environment-variables", Self.jsonObject(environment))
        }
        values.option("--payload-url", payloadURL)
        return deviceOperation(["device", "process", "launch"], device: device, values.arguments, positionals: [bundleID] + arguments)
    }

    /// `device process openURL --device <device> [<options>] -- <url>`: opens `url` in the app
    /// registered for it.
    ///
    /// **Mutating**.
    public func openURL(_ url: String, device: String, options: DeviceCtlOpenURLOptions = DeviceCtlOpenURLOptions()) -> Self {
        deviceOperation(["device", "process", "openURL"], device: device, options.arguments, positionals: [url])
    }

    // MARK: - Process control

    /// `device process signal --device <device> --pid <pid> --signal <signal>`.
    ///
    /// **Mutating**.
    public func signal(_ signal: DeviceCtlSignal, pid: Int32, device: String) -> Self {
        deviceOperation(["device", "process", "signal"], device: device, ["--pid", String(pid), "--signal", signal.rawValue])
    }

    /// `device process terminate --device <device> --pid <pid>`.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - pid: The process identifier (`--pid`).
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - kill: Send SIGKILL, which the process cannot catch, instead of SIGTERM (`--kill`).
    ///   - wait: Wait for the process to exit and report its status (`--wait`).
    ///   - waitTimeout: Wait at most this many seconds, counted from when the device confirms the
    ///     signal (`--wait-timeout`); devicectl treats it as implying `--wait`.
    public func terminate(pid: Int32, device: String, kill: Bool = false, wait: Bool = false, waitTimeout: Int? = nil) -> Self {
        var values = ArgumentList(["--pid", String(pid)])
        values.flag("--kill", kill)
        values.flag("--wait", wait)
        values.option("--wait-timeout", waitTimeout)
        return deviceOperation(["device", "process", "terminate"], device: device, values.arguments)
    }

    /// `device process suspend --device <device> --pid <pid>`.
    ///
    /// **Mutating**.
    public func suspend(pid: Int32, device: String) -> Self {
        deviceOperation(["device", "process", "suspend"], device: device, ["--pid", String(pid)])
    }

    /// `device process resume --device <device> --pid <pid>`.
    ///
    /// **Mutating**.
    public func resume(pid: Int32, device: String) -> Self {
        deviceOperation(["device", "process", "resume"], device: device, ["--pid", String(pid)])
    }

    /// `device process sendMemoryWarning --device <device> --pid <pid>`.
    ///
    /// **Mutating**.
    public func sendMemoryWarning(pid: Int32, device: String) -> Self {
        deviceOperation(["device", "process", "sendMemoryWarning"], device: device, ["--pid", String(pid)])
    }

    /// `device process awaitTermination --device <device> --pid <pid>`: blocks until the process
    /// exits and reports its exit status.
    public func awaitTermination(pid: Int32, device: String) -> Self {
        deviceOperation(["device", "process", "awaitTermination"], device: device, ["--pid", String(pid)])
    }
}
