import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the `swiftlint` command.
///
/// SwiftLint enforces Swift style and conventions. This wrapper builds the `lint` and `version`
/// subcommands; options always precede the paths to lint. Paths, `--config` files and the default
/// `.swiftlint.yml` resolve against the process working directory, so set that
/// (`workingDirectory(_:)` from `CommandFamily`) to lint another directory.
///
/// ## Usage
/// ```swift
/// // Lint with a configuration, failing on warnings too
/// let output = try await SwiftLint(context: shell)
///     .lint()
///     .config(".swiftlint.yml")
///     .strict()
///     .paths(["Sources"])
///     .run()
/// ```
public struct SwiftLint: RunnableCommandFamily {
    private var commandSpec: CommandSpec
    private var subcommand: String?
    private var options: [SwiftLintOption] = []
    private var paths: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { commandSpec.config.context }

    // MARK: - Init

    /// Creates a `swiftlint` command family bound to a shell context.
    ///
    /// - Parameter executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = .init(), executablePath: String = "swiftlint") {
        self.commandSpec = CommandSpec(executable: executablePath, context: context)
    }

    // MARK: - RunnableCommandFamily

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.commandSpec.config = update($0.commandSpec.config) }
    }

    /// Redirects stdout for the built `swiftlint` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.commandSpec.stdout = destination }
    }

    /// Redirects stderr for the built `swiftlint` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.commandSpec.stderr = destination }
    }

    // MARK: - Subcommands

    /// `swiftlint lint` — Lint files, printing violations.
    public func lint() -> Self {
        selecting("lint")
    }

    /// `swiftlint version` — Print the installed SwiftLint version.
    public func version() -> Self {
        selecting("version")
    }

    // MARK: - Options

    /// Appends a typed `swiftlint` option.
    public func option(_ option: SwiftLintOption) -> Self {
        modified(self) { $0.options.append(option) }
    }

    /// Adds a configuration file (`--config <path>`). Several are evaluated as a parent-child chain.
    public func config(_ path: String) -> Self {
        option(.config(path))
    }

    /// Fails on warnings as well as errors (`--strict`).
    public func strict() -> Self {
        option(.strict)
    }

    /// Prints only violations, without status logs (`--quiet`).
    public func quiet() -> Self {
        option(.quiet)
    }

    /// Selects the report format, such as `xcode`, `json` or `github-actions-logging` (`--reporter <name>`).
    public func reporter(_ name: String) -> Self {
        option(.reporter(name))
    }

    /// Writes the report to a file instead of stdout (`--output <path>`).
    public func output(_ path: String) -> Self {
        option(.output(path))
    }

    /// Sets the files or directories to lint, replacing earlier ones. With none, the configuration's
    /// `included` paths are linted.
    public func paths(_ paths: [String]) -> Self {
        modified(self) { $0.paths = paths }
    }

    // MARK: - Command Builder

    /// Builds the raw `swiftlint` command.
    public func command() -> Command {
        var arguments: [String] = subcommand.map { [$0] } ?? []
        arguments += options.flatMap(\.arguments)
        arguments += paths
        return modified(commandSpec) { $0.arguments = arguments }.command()
    }

    private func selecting(_ name: String) -> Self {
        modified(self) {
            $0.subcommand = name
            $0.options = []
            $0.paths = []
        }
    }
}
