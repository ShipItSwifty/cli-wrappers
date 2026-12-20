import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `lldb-mcp`, Xcode's stdio bridge to LLDB's MCP server.
///
/// `lldb-mcp` takes no arguments. It connects to an LLDB MCP server that is already running, found
/// through the registry under `~/.lldb`, and otherwise starts `lldb` with `protocol start MCP`. It
/// fails when more than one LLDB MCP server runs. Like ``MCPBridge``, it serves JSON-RPC over stdio
/// until stdin closes, so start ``command()`` with a transport that writes to the child's stdin.
///
/// ```swift
/// let command = LLDBMCP(context: shell)
///     .lldbExecutablePath("/usr/bin/lldb")
///     .command()
/// // command.arguments == ["lldb-mcp"], command.environmentOverrides == ["LLDB_EXE_PATH": "/usr/bin/lldb"]
/// ```
public struct LLDBMCP: RunnableCommandFamily {
    private var spec: CommandSpec
    private var lldbExecutablePathValue: String?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `lldb-mcp` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `lldb-mcp` is started; by default `xcrun lldb-mcp`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "lldb-mcp"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `lldb-mcp` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `lldb-mcp` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Sets `LLDB_EXE_PATH` in the command's environment: the `lldb` that `lldb-mcp` starts when no
    /// LLDB MCP server is running. `nil` removes the override.
    ///
    /// The value is an environment override, not an argument; it persists across operations and wins
    /// over an `env("LLDB_EXE_PATH", _:)` set on the family.
    public func lldbExecutablePath(_ path: String?) -> Self {
        modified(self) { $0.lldbExecutablePathValue = path }
    }

    // MARK: - Operations

    /// `lldb-mcp` with no arguments: the stdio bridge. This is the initial operation; call it to drop
    /// a previously selected one.
    ///
    /// Long-running: it serves until its stdin closes.
    public func bridge() -> Self {
        modified(self) { $0.spec.select([]) }
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// ``lldbExecutablePath(_:)`` is kept.
    public func custom(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.select(arguments) }
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones. Selecting
    /// another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `lldb-mcp` command with its environment overrides. Pure: launches nothing.
    public func command() -> Command {
        var command = spec.command()
        if let lldbExecutablePathValue {
            command = command.env("LLDB_EXE_PATH", lldbExecutablePathValue)
        }
        return command
    }
}
