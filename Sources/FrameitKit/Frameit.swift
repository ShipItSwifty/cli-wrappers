import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `frameit` command, which puts device frames around screenshots.
public struct Frameit: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `frameit` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "frameit") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `frameit` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `frameit` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// **Mutating**: `frameit --path <path> --output <output>`: frames the screenshots found under
    /// `path` and writes the results to `output`.
    ///
    /// - Parameters:
    ///   - path: The directory holding the screenshots.
    ///   - output: The directory the framed screenshots are written to.
    public func render(path: String, output: String) -> Self {
        operation(["--path", path, "--output", output])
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

    /// Builds the raw `frameit` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
