import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `mcp-server`, which manages Xcode's MCP service: headless mode, the
/// workspaces it serves, and the permissions granted to agents and folders.
///
/// ```swift
/// let status = MCPServer(context: shell)
///     .format(.json)
///     .status()
///     .command()
/// // status.arguments == ["mcp-server", "status", "--format", "json"]
/// ```
///
/// Several operations must run as root through `sudo` (``requiresSudo`` reports which). The wrapper
/// never adds `sudo`: how to elevate is the caller's decision.
public struct MCPServer: RunnableCommandFamily {
    private var spec: CommandSpec
    private var outputFormat: MCPServerOutputFormat?
    private var selected: Operation?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `mcp-server` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `mcp-server` is started; by default `xcrun mcp-server`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "mcp-server"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `mcp-server` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `mcp-server` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    /// Whether the selected operation must run as root through `sudo`, as the tool's help states:
    /// `enable`, `disable`, `approve`, `allow-folder`, `clear-permissions`, `reset-all`, and `deny`.
    ///
    /// `mcp-server` reads `SUDO_USER`, `SUDO_UID`, and `SUDO_GID` to find the invoking user, so a
    /// plain root shell is not enough. `false` when no operation or a ``custom(_:)`` one is selected.
    public var requiresSudo: Bool {
        selected?.requiresSudo ?? false
    }

    // MARK: - Options

    /// `--format text|json`, placed after the operation; every subcommand accepts it. `nil` removes it
    /// and leaves the tool's default, `text`.
    public func format(_ format: MCPServerOutputFormat?) -> Self {
        modified(self) { $0.outputFormat = format }
    }

    // MARK: - Operations

    /// `mcp-server open <path>…`: launches headless Xcode if needed, then opens the workspaces or
    /// projects.
    ///
    /// **Mutating**: may launch Xcode.
    ///
    /// - Parameter paths: `.xcodeproj` or `.xcworkspace` paths. The tool requires at least one.
    public func open(_ paths: [String]) -> Self {
        operation(.open, ["open"] + paths)
    }

    /// `mcp-server stop`: terminates the running MCP server; a no-op when it is not running.
    ///
    /// **Mutating**.
    public func stop() -> Self {
        operation(.stop, ["stop"])
    }

    /// `mcp-server status`: permissions, pending requests with their ids, and, when the server runs,
    /// its open workspaces.
    public func status() -> Self {
        operation(.status, ["status"])
    }

    /// `mcp-server show-logs`: writes the agent activity log to a file and prints the file's path.
    public func showLogs() -> Self {
        operation(.showLogs, ["show-logs"])
    }

    /// `mcp-server enable [--unsafe-always-allow-all-agents]`: turns headless mode on.
    ///
    /// **Mutating**; requires `sudo`.
    ///
    /// - Parameter unsafeAlwaysAllowAllAgents: Pass `--unsafe-always-allow-all-agents` to always allow
    ///   every agent without asking.
    public func enable(unsafeAlwaysAllowAllAgents: Bool = false) -> Self {
        var args = ArgumentList(["enable"])
        args.flag("--unsafe-always-allow-all-agents", unsafeAlwaysAllowAllAgents)
        return operation(.enable, args.arguments)
    }

    /// `mcp-server disable`: turns headless mode off and stops the running server.
    ///
    /// **Mutating**; requires `sudo`.
    public func disable() -> Self {
        operation(.disable, ["disable"])
    }

    /// `mcp-server approve <id> --always|--for-24-hours`: approves a pending agent or folder request.
    ///
    /// **Mutating**; requires `sudo`. Unsigned agents can only be approved for 24 hours.
    ///
    /// - Parameters:
    ///   - id: The request id that ``status()`` reports.
    ///   - timeframe: How long the approval lasts.
    public func approve(_ id: String, timeframe: MCPServerTimeframe) -> Self {
        operation(.approve, ["approve", id] + timeframe.arguments)
    }

    /// `mcp-server allow-folder <path> --always|--for-24-hours`: lets headless Xcode serve workspaces
    /// from a folder and its subfolders without waiting for an agent to ask.
    ///
    /// **Mutating**; requires `sudo`.
    ///
    /// - Parameters:
    ///   - path: The folder to permit.
    ///   - timeframe: How long the permission lasts.
    public func allowFolder(_ path: String, timeframe: MCPServerTimeframe) -> Self {
        operation(.allowFolder, ["allow-folder", path] + timeframe.arguments)
    }

    /// `mcp-server clear-permissions`: removes every granted agent and folder permission. It does not
    /// turn access back on if it was disabled.
    ///
    /// **Mutating**; requires `sudo`.
    public func clearPermissions() -> Self {
        operation(.clearPermissions, ["clear-permissions"])
    }

    /// `mcp-server reset-all`: deletes all stored permission state and kills the running server; the
    /// next use shows the onboarding experience again.
    ///
    /// **Mutating**; requires `sudo`.
    public func resetAll() -> Self {
        operation(.resetAll, ["reset-all"])
    }

    /// `mcp-server deny <id>`: denies a pending request, a permitted agent, or a permitted folder.
    ///
    /// **Mutating**; requires `sudo`.
    ///
    /// - Parameter id: The id that ``status()`` reports.
    public func deny(_ id: String) -> Self {
        operation(.deny, ["deny", id])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// ``format(_:)`` is kept and rendered after them.
    public func custom(_ arguments: [String]) -> Self {
        operation(nil, arguments)
    }

    /// Sets raw arguments placed after the selected operation and `--format`, replacing earlier ones,
    /// for a flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `mcp-server` command. Pure: launches nothing.
    public func command() -> Command {
        var options = ArgumentList()
        options.option("--format", outputFormat?.rawValue)
        return modified(spec) { $0.arguments += options.arguments }.command()
    }

    private func operation(_ kind: Operation?, _ values: [String]) -> Self {
        modified(self) {
            $0.selected = kind
            $0.spec.select(values)
        }
    }

    private enum Operation: Sendable {
        case open, stop, status, showLogs, enable, disable, approve, allowFolder, clearPermissions, resetAll, deny

        var requiresSudo: Bool {
            switch self {
            case .enable, .disable, .approve, .allowFolder, .clearPermissions, .resetAll, .deny: true
            case .open, .stop, .status, .showLogs: false
            }
        }
    }
}

/// An output format of `mcp-server --format`.
public enum MCPServerOutputFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text`: human-readable output (the tool's default).
    case text
    /// `json`: machine-readable output.
    case json
}

/// How long an `mcp-server approve` or `allow-folder` grant lasts. The tool requires exactly one.
public enum MCPServerTimeframe: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--always`: durable trust (signed agents and folders only).
    case always = "--always"
    /// `--for-24-hours`: trust for 24 hours.
    case for24Hours = "--for-24-hours"

    /// The arguments this timeframe renders.
    public var arguments: [String] { [rawValue] }
}
