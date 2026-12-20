import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `swiftlint`, which enforces Swift style and conventions.
///
/// Configure ``SwiftLintOption`` values and select ``lint(_:)``. Options stay configured when
/// another subcommand is selected, in either call order, and render before the paths of `lint`
/// (and after the arguments of ``custom(_:)``), never for ``version()``. Paths, `--config` files and
/// the default `.swiftlint.yml` resolve against the process working directory, so set that
/// (`workingDirectory(_:)` from `CommandFamily`) to lint another directory.
///
/// ```swift
/// let output = try await SwiftLint(context: shell)
///     .options([.config(".swiftlint.yml"), .strict, .reporter(.json)])
///     .lint(["Sources"])
///     .run()
/// ```
public struct SwiftLint: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var options: [SwiftLintOption] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `swiftlint` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "swiftlint") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `swiftlint` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `swiftlint` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Appends a typed `swiftlint lint` option. Options render in the order they were added; an
    /// option added twice renders twice, as `--config` chains need.
    public func option(_ option: SwiftLintOption) -> Self {
        modified(self) { $0.options.append(option) }
    }

    /// Appends several typed `swiftlint lint` options, in order.
    public func options(_ values: [SwiftLintOption]) -> Self {
        modified(self) { $0.options += values }
    }

    // MARK: - Operations

    /// `swiftlint lint [<options>] [<paths>…]`: lints files and prints violations.
    ///
    /// - Parameter paths: The files or directories to lint; the configuration's `included` paths
    ///   when empty.
    public func lint(_ paths: [String] = []) -> Self {
        select(.lint(paths))
    }

    /// `swiftlint version`: prints the installed SwiftLint version. Takes none of the configured
    /// options.
    public func version() -> Self {
        select(.version)
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; the configured options are kept and render after them.
    public func custom(_ arguments: [String]) -> Self {
        select(.custom(arguments))
    }

    /// Sets raw arguments placed after the subcommand, its options, and its paths, replacing earlier
    /// ones, for a flag this wrapper does not model. Selecting another subcommand drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `swiftlint` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var args = ArgumentList()
            switch operation {
            case .lint(let paths):
                args.append("lint")
                args.append(contentsOf: options.flatMap(\.arguments))
                args.append(contentsOf: paths)
            case .version:
                args.append("version")
            case .custom(let arguments):
                args.append(contentsOf: arguments)
                args.append(contentsOf: options.flatMap(\.arguments))
            case nil:
                args.append(contentsOf: options.flatMap(\.arguments))
            }
            built.arguments = args.arguments
        }.command()
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension SwiftLint {
    private enum Operation: Sendable {
        case lint([String])
        case version
        case custom([String])
    }
}
