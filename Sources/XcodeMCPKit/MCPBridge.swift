import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `mcpbridge`, the stdio bridge between an MCP client and Xcode's MCP tool
/// service, and its `run-agent` subcommands (which `xcrun agent` runs).
///
/// Without an operation, `mcpbridge` reads JSON-RPC 2.0 messages from stdin and writes responses to
/// stdout until stdin closes. This wrapper only builds that command: start it with a transport that can
/// write to the child's stdin, feeding it `command().executable`, `.arguments`, and
/// `.environmentOverrides`.
///
/// ```swift
/// let bridge = MCPBridge(context: shell)
///     .xcodePID(12345)
///     .command()
/// // bridge.arguments == ["mcpbridge"], bridge.environmentOverrides == ["MCP_XCODE_PID": "12345"]
///
/// let dryRun = MCPBridge(context: shell)
///     .runAgent(.claude, dryRun: true, agentArguments: ["--model", "opus"])
///     .command()
/// // dryRun.arguments == ["mcpbridge", "run-agent", "--dry-run", "claude", "--model", "opus"]
/// ```
///
/// The bridge fails when MCP access is off in Xcode (Settings > Intelligence > Model Context
/// Protocol, or `sudo xcrun mcp-server enable` for headless mode), when no workspace is open, and when
/// `MCP_XCODE_PID` does not name a running Xcode.
public struct MCPBridge: RunnableCommandFamily {
    private var spec: CommandSpec
    private var xcodePIDValue: Int32?
    private var sessionIDValue: UUID?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `mcpbridge` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `mcpbridge` is started; by default `xcrun mcpbridge`.
    ///   `.direct(path:)` must name the `mcpbridge` executable itself, not the `agent` script, which
    ///   already adds `run-agent`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "mcpbridge"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `mcpbridge` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `mcpbridge` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Sets `MCP_XCODE_PID` in the command's environment: the process ID of the Xcode to connect to,
    /// instead of the Xcode that `xcode-select` selects. `nil` removes the override.
    ///
    /// The value is an environment override, not an argument; it persists across operations and wins
    /// over an `env("MCP_XCODE_PID", _:)` set on the family.
    public func xcodePID(_ pid: Int32?) -> Self {
        modified(self) { $0.xcodePIDValue = pid }
    }

    /// Sets `MCP_XCODE_SESSION_ID` in the command's environment: a UUID identifying an Xcode tool
    /// session, rendered as `uuidString`. `nil` removes the override.
    ///
    /// The value is an environment override, not an argument; it persists across operations and wins
    /// over an `env("MCP_XCODE_SESSION_ID", _:)` set on the family.
    public func sessionID(_ id: UUID?) -> Self {
        modified(self) { $0.sessionIDValue = id }
    }

    // MARK: - Operations

    /// `mcpbridge` with no arguments: the stdio JSON-RPC bridge to Xcode's MCP tools. This is the
    /// initial operation; call it to drop a previously selected one.
    ///
    /// Long-running: it serves until its stdin closes.
    public func bridge() -> Self {
        operation([])
    }

    /// `mcpbridge run-agent [--dry-run] [--no-xcode-tools] <agent> [<agent arguments>…]`: launches a
    /// coding agent with the configuration Xcode provides.
    ///
    /// **Mutating** unless `dryRun` is set: it starts the agent, which can change the workspace.
    ///
    /// - Parameters:
    ///   - agent: The agent to launch.
    ///   - dryRun: Pass `--dry-run` to print the resolved command without executing it.
    ///   - xcodeTools: Pass `false` for `--no-xcode-tools`, which leaves Xcode's MCP tools out of the
    ///     agent's configuration.
    ///   - agentArguments: Arguments passed to the agent verbatim after its name, including ones that
    ///     start with a dash. `trailingArguments(_:)` lands after these, so it reaches the agent too.
    public func runAgent(
        _ agent: XcodeAgentName,
        dryRun: Bool = false,
        xcodeTools: Bool = true,
        agentArguments: [String] = []
    ) -> Self {
        var args = ArgumentList(["run-agent"])
        args.flag("--dry-run", dryRun)
        args.flag("--no-xcode-tools", !xcodeTools)
        args.append(agent.rawValue)
        args.append(contentsOf: agentArguments)
        return operation(args.arguments)
    }

    /// `mcpbridge run-agent skills export [--output-dir <path>] [--replace-existing]`: writes the skills
    /// Xcode provides to disk, one subdirectory per skill. It connects to the running Xcode.
    ///
    /// **Mutating**: writes files.
    ///
    /// - Parameters:
    ///   - outputDir: The directory to write skill subdirectories into; `nil` uses the tool's default.
    ///   - replaceExisting: Pass `--replace-existing` to overwrite existing skill directories.
    public func exportSkills(outputDir: String? = nil, replaceExisting: Bool = false) -> Self {
        var args = ArgumentList(["run-agent", "skills", "export"])
        args.option("--output-dir", outputDir)
        args.flag("--replace-existing", replaceExisting)
        return operation(args.arguments)
    }

    /// `mcpbridge run-agent plugin path --plugin-format <format>`: materializes Xcode's packaged agent
    /// plugin content if needed and prints its path. It connects to the running Xcode.
    ///
    /// - Parameter pluginFormat: The plugin format to export. Xcode decides which formats it supports
    ///   at run time and rejects others.
    public func pluginPath(pluginFormat: XcodeAgentPluginFormat) -> Self {
        operation(["run-agent", "plugin", "path", "--plugin-format", pluginFormat.rawValue])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the environment options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `mcpbridge` command with its environment overrides. Pure: launches nothing.
    public func command() -> Command {
        var command = spec.command()
        if let xcodePIDValue {
            command = command.env("MCP_XCODE_PID", String(xcodePIDValue))
        }
        if let sessionIDValue {
            command = command.env("MCP_XCODE_SESSION_ID", sessionIDValue.uuidString)
        }
        return command
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// A coding agent that `mcpbridge run-agent` can launch.
///
/// The set is open: Xcode resolves the name at run time. ``claude`` is the agent the tool's help
/// uses in its examples; ``init(_:)`` takes any other name.
public struct XcodeAgentName: Sendable, Equatable, Hashable {
    /// The agent name passed to `run-agent`.
    public let rawValue: String

    /// Creates an agent name the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `claude`.
    public static let claude = Self("claude")
}

/// A plugin format for `mcpbridge run-agent plugin path --plugin-format`.
///
/// Xcode reports the formats it supports at run time and rejects others, so this type has no
/// predefined members.
public struct XcodeAgentPluginFormat: Sendable, Equatable, Hashable {
    /// The format name passed to `--plugin-format`.
    public let rawValue: String

    /// Creates a plugin format from its name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }
}
