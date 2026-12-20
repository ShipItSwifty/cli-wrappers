import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `xcode-select` command.
public struct XcodeSelect: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `xcode-select` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "xcode-select") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcode-select` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcode-select` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    /// Uses `xcode-select -p` to print the selected developer directory.
    public func printPath() -> Self {
        operation(["-p"])
    }

    /// **Mutating**: Uses `xcode-select --install` to open the macOS command-line developer tools installer.
    public func install() -> Self {
        operation(["--install"])
    }

    /// **Mutating**: Uses `xcode-select --switch <path>` to change the active developer directory.
    public func switchPath(_ path: String) -> Self {
        operation(["--switch", path])
    }

    /// Uses `xcode-select --version` to print the tool's version.
    public func version() -> Self {
        operation(["--version"])
    }

    /// **Mutating**: Uses `xcode-select --reset` to return to the default developer directory.
    public func reset() -> Self {
        operation(["--reset"])
    }

    /// Uses `xcode-select --help` to print the usage message.
    public func help() -> Self {
        operation(["--help"])
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcode-select` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
