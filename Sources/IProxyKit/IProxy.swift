import Foundation
import SwiftyShell
internal import WrapperSupport

/// A port `iproxy` forwards: a TCP port on the host and the port on the device it reaches.
public struct IProxyPortMapping: Sendable, Equatable, Hashable {
    /// The host TCP port to listen on.
    public var localPort: Int
    /// The TCP port on the device.
    public var devicePort: Int

    /// Creates a port mapping.
    ///
    /// - Parameters:
    ///   - localPort: The host TCP port to listen on.
    ///   - devicePort: The TCP port on the device.
    public init(localPort: Int, devicePort: Int) {
        self.localPort = localPort
        self.devicePort = devicePort
    }

    /// The `<localPort>:<devicePort>` argument `iproxy` expects.
    public var argumentValue: String {
        "\(localPort):\(devicePort)"
    }
}

/// A typed wrapper for libusbmuxd's `iproxy`, which forwards host TCP ports to ports on a USB- or
/// network-attached iOS device. `devicectl` has no port forwarding, so this is how a host reaches
/// a server running on a physical device. Long-lived: `spawn` it and stop it when done.
///
/// `command()` renders the options, then the ``trailingArguments(_:)``, then the port mappings, as
/// `iproxy [OPTIONS] LOCAL_PORT:DEVICE_PORT…` lists them.
///
/// ```swift
/// let tunnel = try await IProxy(context: shell)
///     .forward([IProxyPortMapping(localPort: 22087, devicePort: 22087)], device: udid)
///     .spawn()
/// ```
public struct IProxy: RunnableCommandFamily {
    private var spec: CommandSpec
    /// The `<local>:<device>` port mappings, rendered after every option.
    private var mappings: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `iproxy` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "iproxy") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `iproxy` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `iproxy` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `iproxy [-u <device>] [-n] [-s <address>] <localPort>:<devicePort>…`: forwards each host port
    /// to its port on a device. Never exits on its own.
    ///
    /// - Parameters:
    ///   - mappings: The ports to forward, one `<localPort>:<devicePort>` argument each. `iproxy`
    ///     needs at least one and prints its usage for an empty list.
    ///   - device: The device's UDID (`-u`). `nil` lets `iproxy` pick the first device it finds.
    ///   - network: Reach the device over the network instead of USB (`-n`).
    ///   - source: The host address to listen on (`-s`); `iproxy` binds `127.0.0.1` by default.
    public func forward(
        _ mappings: [IProxyPortMapping],
        device: String? = nil,
        network: Bool = false,
        source: String? = nil
    ) -> Self {
        var args = ArgumentList()
        args.option("-u", device)
        args.flag("-n", network)
        args.option("-s", source)
        return operation(args.arguments, mappings: mappings.map(\.argumentValue))
    }

    /// `iproxy --version`, for availability probes.
    public func version() -> Self {
        operation(["--version"], mappings: [])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments, mappings: [])
    }

    /// Sets raw arguments placed after the selected operation's options and before its port
    /// mappings, replacing earlier ones, for a flag this wrapper does not model (`-d`). Selecting
    /// another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `iproxy` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            built.trailingArguments += mappings
        }.command()
    }

    private func operation(_ values: [String], mappings: [String]) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.mappings = mappings
        }
    }
}
