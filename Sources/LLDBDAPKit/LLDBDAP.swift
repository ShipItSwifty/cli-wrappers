import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `lldb-dap`, LLDB's Debug Adapter Protocol server.
///
/// With no operation selected the command starts a session over stdio (``stdio()``); ``listen(_:)``
/// starts one that waits for a client connection instead. Both are long-running: start them with
/// `spawn()` or a transport of your own, and tear them down yourself. SwiftyShell has no writer for
/// a child's stdin, so a stdio session needs a transport that owns the pipes (Foundation `Process`,
/// swift-subprocess), fed with `command().executable` and `command().arguments`.
///
/// The session options (``preInitCommands(_:)``, ``replMode(_:)``, ``waitForDebugger(_:)``) persist
/// across operations and render only for ``stdio()`` and ``listen(_:)``.
///
/// ```swift
/// let server = LLDBDAP(context: shell)
///     .replMode(.command)
///     .listen(.listen(host: "localhost", port: 4711))
/// // server.command().arguments == ["lldb-dap", "--connection", "listen://localhost:4711",
/// //     "--repl-mode", "command"]
/// ```
///
/// The DAP messages themselves are out of scope; this wrapper only builds the launch command.
public struct LLDBDAP: RunnableCommandFamily {
    private var spec: CommandSpec
    private var preInitCommandValues: [String] = []
    private var replModeValue: LLDBDAPReplMode?
    private var waitForDebuggerEnabled = false
    /// Whether the selected operation starts a session and so takes the session options.
    private var startsSession = true

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `lldb-dap` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `lldb-dap` is started; by default `xcrun lldb-dap`. Use `.direct(path:)` on
    ///     a host without `xcrun`, such as Linux, where swift.org toolchains ship `lldb-dap`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "lldb-dap"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `lldb-dap` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `lldb-dap` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Session options

    /// `--pre-init-command <command>` once per command: LLDB commands to run after the debugger is
    /// created and before the DAP `initialize` request. Replaces earlier commands; an empty list
    /// removes them.
    public func preInitCommands(_ commands: [String]) -> Self {
        modified(self) { $0.preInitCommandValues = commands }
    }

    /// `--repl-mode <mode>`: how REPL evaluation requests are handled; `nil` removes it.
    public func replMode(_ mode: LLDBDAPReplMode?) -> Self {
        modified(self) { $0.replModeValue = mode }
    }

    /// `--wait-for-debugger`: pauses `lldb-dap` at startup until a debugger attaches to it.
    public func waitForDebugger(_ enabled: Bool = true) -> Self {
        modified(self) { $0.waitForDebuggerEnabled = enabled }
    }

    // MARK: - Operations

    /// `lldb-dap [<session options>]`: a debug session with the parent process over stdio. This is
    /// the operation a new value starts with. Long-running.
    public func stdio() -> Self {
        select([], startsSession: true)
    }

    /// `lldb-dap --connection <connection> [<session options>]`: waits for a client on a socket and
    /// serves debug sessions over it. Long-running.
    ///
    /// - Parameter connection: Where to listen.
    public func listen(_ connection: LLDBDAPConnection) -> Self {
        select(["--connection", connection.argumentValue], startsSession: true)
    }

    /// `lldb-dap --list-processes [--platform <name> [--platform-url <url>]]`: prints the processes
    /// LLDB's platform can see as a JSON array, then exits. ``decodeProcesses(_:)`` reads it.
    ///
    /// - Parameter platform: A non-host platform to list; `nil` lists the host's processes.
    public func listProcesses(platform: LLDBDAPPlatform? = nil) -> Self {
        select(["--list-processes"] + (platform?.arguments ?? []), startsSession: false)
    }

    /// `lldb-dap --version`.
    public func version() -> Self {
        select(["--version"], startsSession: false)
    }

    // MARK: - Decoders

    /// Decodes the JSON array that ``listProcesses(platform:)`` prints.
    ///
    /// - Parameter output: The standard output of `lldb-dap --list-processes`.
    /// - Returns: One entry per process, in the order printed.
    /// - Throws: `DecodingError` when `output` is not that array.
    public static func decodeProcesses(_ output: String) throws -> [LLDBDAPProcess] {
        try JSONDecoder().decode([LLDBDAPProcess].self, from: Data(output.utf8))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation
    /// and are passed as given; the session options are not rendered, so arguments that must come
    /// last (`--launch-target <target> <args>…`) stay last.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments, startsSession: false)
    }

    /// Sets raw arguments placed after the selected operation's own and its session options,
    /// replacing earlier ones, for a flag this wrapper does not model. Selecting another operation
    /// drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `lldb-dap` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            if startsSession {
                arguments.repeated("--pre-init-command", preInitCommandValues)
                arguments.option("--repl-mode", replModeValue?.rawValue)
                arguments.flag("--wait-for-debugger", waitForDebuggerEnabled)
            }
            built.arguments = arguments.arguments
        }.command()
    }

    private func select(_ arguments: [String], startsSession: Bool) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.startsSession = startsSession
        }
    }
}
