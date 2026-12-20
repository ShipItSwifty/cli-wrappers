import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `bazel` (or `bazelisk`):
/// `bazel [startup options] <command> [options] [targets] [-- args]`.
///
/// Startup options (``startupOption(_:)``) render before the command for every command. Command
/// options (``option(_:)``, ``options(_:)``) render after the command and before its targets for
/// every command but ``version()`` and ``shutdown()``, which take none of them. Both stay
/// configured when another command is selected, in either call order.
///
/// ```swift
/// let output = try await Bazel(context: shell)
///     .options([.config("ci"), .testOutput(.errors), .buildEventJSONFile("bep.json")])
///     .test(["//app:unit_tests"])
///     .run()
/// ```
public struct Bazel: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var startupOptions: [BazelStartupOption] = []
    private var commandOptions: [BazelOption] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `bazel` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: `bazel`, `bazelisk`, or a workspace-local wrapper such as
    ///     `./tools/bazel`, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "bazel") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `bazel` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `bazel` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Appends a startup option, placed before the command. Startup options render in the order
    /// they were added; one added twice renders twice.
    public func startupOption(_ value: BazelStartupOption) -> Self {
        modified(self) { $0.startupOptions.append(value) }
    }

    /// Appends a command option, placed after the command and before its targets. Options render
    /// in the order they were added; one added twice renders twice, as Bazel's repeatable options
    /// need.
    public func option(_ value: BazelOption) -> Self {
        modified(self) { $0.commandOptions.append(value) }
    }

    /// Appends several command options, in order.
    public func options(_ values: [BazelOption]) -> Self {
        modified(self) { $0.commandOptions += values }
    }

    // MARK: - Operations

    /// `bazel build <targets>`.
    public func build(_ targets: [String]) -> Self {
        select(Operation(command: ["build"], targets: targets))
    }

    /// `bazel test <targets>`.
    public func test(_ targets: [String]) -> Self {
        select(Operation(command: ["test"], targets: targets))
    }

    /// `bazel run <target> [-- <arguments>]`: builds and runs one target, passing `arguments` to
    /// it after `--`. Named `runTarget` because `run()` executes the command.
    public func runTarget(_ target: String, arguments: [String] = []) -> Self {
        modified(select(Operation(command: ["run"], targets: [target]))) {
            $0.spec.passthroughArguments = arguments
        }
    }

    /// `bazel coverage <targets>`.
    public func coverage(_ targets: [String]) -> Self {
        select(Operation(command: ["coverage"], targets: targets))
    }

    /// `bazel query [--output=<format>] <expression>`.
    ///
    /// - Parameters:
    ///   - expression: The query expression.
    ///   - output: The output format; `nil` keeps the tool's default, labels.
    public func query(_ expression: String, output: BazelQueryOutput? = nil) -> Self {
        select(Operation(command: ["query"] + equalsOption("--output", output?.rawValue), targets: [expression]))
    }

    /// `bazel cquery [--output=<format>] <expression>`: queries with the build configuration applied.
    ///
    /// - Parameters:
    ///   - expression: The query expression.
    ///   - output: The output format; `nil` keeps the tool's default, labels.
    public func cquery(_ expression: String, output: BazelCQueryOutput? = nil) -> Self {
        select(Operation(command: ["cquery"] + equalsOption("--output", output?.rawValue), targets: [expression]))
    }

    /// `bazel aquery [--output=<format>] <expression>`: queries the action graph.
    ///
    /// - Parameters:
    ///   - expression: The query expression.
    ///   - output: The output format; `nil` keeps the tool's default, text.
    public func aquery(_ expression: String, output: BazelAQueryOutput? = nil) -> Self {
        select(Operation(command: ["aquery"] + equalsOption("--output", output?.rawValue), targets: [expression]))
    }

    /// `bazel info [<key>]`, such as `bazel-bin` or `output_base`; every key when `nil`.
    public func info(_ key: String? = nil) -> Self {
        select(Operation(command: ["info"], targets: key.map { [$0] } ?? []))
    }

    /// **Mutating**: `bazel clean [--expunge]`; `expunge` removes the whole output base.
    public func clean(expunge: Bool = false) -> Self {
        select(Operation(command: ["clean"] + flag("--expunge", expunge), targets: []))
    }

    /// `bazel mod <subcommand> [<arguments>…]`: queries the Bzlmod external dependency graph.
    ///
    /// - Parameters:
    ///   - subcommand: The `mod` subcommand.
    ///   - arguments: The subcommand's own arguments, such as module names, placed after the options.
    public func mod(_ subcommand: BazelModSubcommand, arguments: [String] = []) -> Self {
        select(Operation(command: ["mod", subcommand.rawValue], targets: arguments))
    }

    /// `bazel fetch [<targets>…]`; every external repository when empty.
    public func fetch(_ targets: [String] = []) -> Self {
        select(Operation(command: ["fetch"], targets: targets))
    }

    /// **Mutating**: `bazel shutdown`: stops the Bazel server. Takes none of the command options.
    public func shutdown() -> Self {
        select(Operation(command: ["shutdown"], targets: [], takesCommandOptions: false))
    }

    /// `bazel version`: prints the Bazel version. Takes none of the command options.
    public func version() -> Self {
        select(Operation(command: ["version"], targets: [], takesCommandOptions: false))
    }

    // MARK: - Escape hatches

    /// Selects a command this wrapper does not model. `arguments` replace the current command and
    /// its targets; the configured startup options render before them and the command options
    /// after them.
    public func custom(_ arguments: [String]) -> Self {
        select(Operation(command: arguments, targets: []))
    }

    /// Sets raw arguments placed after the targets and before any `--` run arguments, replacing
    /// earlier ones, for a flag this wrapper does not model. Selecting another command drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `bazel` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            built.globalArguments = startupOptions.flatMap(\.arguments)
            guard let operation else {
                built.arguments = []
                return
            }
            var args = ArgumentList(operation.command)
            if operation.takesCommandOptions {
                args.append(contentsOf: commandOptions.flatMap(\.arguments))
            }
            args.append(contentsOf: operation.targets)
            built.arguments = args.arguments
        }
        .command()
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension Bazel {
    private struct Operation: Sendable {
        /// The command and its own options.
        var command: [String]
        /// The targets or other positionals, rendered after the command options.
        var targets: [String]
        /// Whether the command accepts the configured command options.
        var takesCommandOptions = true
    }
}
