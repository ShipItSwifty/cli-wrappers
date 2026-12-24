import Foundation
import SwiftyShell

/// The state every command family carries: which executable to run, the argv built so far,
/// output handling, and shared tool configuration.
///
/// Wrappers hold one privately and forward the `RunnableCommandFamily` requirements to it, so
/// each wrapper only declares the operations of its tool.
package struct CommandSpec: Sendable {
    /// Executable name or path, resolved through `PATH` when it has no slash.
    package var executable: String
    /// Arguments placed before everything else (for example `exec pod` under `bundle`, or the
    /// tool name under `xcrun`).
    package var prefix: [String]
    /// Global options that precede the operation, such as Bazel startup options.
    package var globalArguments: [String]
    /// The selected operation and its arguments.
    package var arguments: [String]
    /// Raw arguments the caller placed after the operation with `trailingArguments(_:)`.
    package var trailingArguments: [String]
    /// Arguments appended after a `--` separator, when present.
    package var passthroughArguments: [String]
    /// Where standard output goes.
    package var stdout: OutputDestination
    /// Where standard error goes.
    package var stderr: OutputDestination
    /// Executable, environment, working directory, timeout, and output limit overrides. Its context
    /// hides credentials in the errors a run throws.
    package var config: ToolConfiguration

    package init(executable: String, prefix: [String] = [], context: ShellContext) {
        self.executable = executable
        self.prefix = prefix
        self.globalArguments = []
        self.arguments = []
        self.trailingArguments = []
        self.passthroughArguments = []
        self.stdout = .capture
        self.stderr = .capture
        self.config = ToolConfiguration(context: context.redactingErrors)
    }

    /// The full argv after the executable.
    package var argv: [String] {
        var values = prefix
        values += globalArguments
        values += arguments
        values += trailingArguments
        if !passthroughArguments.isEmpty {
            values.append("--")
            values += passthroughArguments
        }
        return values
    }

    /// Selects `operation`, dropping the previous operation's arguments, trailing arguments, and
    /// passthrough arguments. The prefix and global options are kept.
    package mutating func select(_ operation: [String]) {
        arguments = operation
        trailingArguments = []
        passthroughArguments = []
    }

    /// Builds the command with configuration overrides applied.
    package func command() -> Command {
        config.apply(to: Command(executable, arguments: argv).stdout(stdout).stderr(stderr))
    }
}

/// Returns a copy of `value` with `update` applied, for fluent `-> Self` builders.
package func modified<Value>(_ value: Value, _ update: (inout Value) -> Void) -> Value {
    var copy = value
    update(&copy)
    return copy
}
