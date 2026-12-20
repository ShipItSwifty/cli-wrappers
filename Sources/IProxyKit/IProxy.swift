import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for libusbmuxd's `iproxy`, which forwards a host TCP port to a port on a USB- or
/// network-attached iOS device. `devicectl` has no port forwarding, so this is how a host reaches
/// a server running on a physical device. Long-lived: `spawn` it and stop it when done.
///
/// ```swift
/// let tunnel = try await IProxy(context: shell).forward(localPort: 22087, devicePort: 22087, device: udid).spawn()
/// ```
public struct IProxy: RunnableCommandFamily {
    private var spec: CommandSpec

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

    /// `iproxy <localPort>:<devicePort> [-u <device>] [-n] [-s <address>]`: forwards `localPort` on
    /// the host to `devicePort` on a device. Never exits on its own.
    ///
    /// - Parameters:
    ///   - localPort: The host TCP port to listen on.
    ///   - devicePort: The TCP port on the device.
    ///   - device: The device's UDID (`-u`). `nil` lets `iproxy` pick the first device it finds.
    ///   - network: Reach the device over the network instead of USB (`-n`).
    ///   - listenAddress: Host address to bind (`-s`); `iproxy` binds `127.0.0.1` by default.
    public func forward(
        localPort: Int,
        devicePort: Int,
        device: String? = nil,
        network: Bool = false,
        listenAddress: String? = nil
    ) -> Self {
        var args = ArgumentList(["\(localPort):\(devicePort)"])
        args.option("-u", device)
        args.flag("-n", network)
        args.option("-s", listenAddress)
        return operation(args.arguments)
    }

    /// `iproxy --version`, for availability probes.
    public func version() -> Self {
        operation(["--version"])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `iproxy` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
