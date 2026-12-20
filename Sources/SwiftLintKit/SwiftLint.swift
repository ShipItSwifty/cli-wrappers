import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `swiftlint`, which enforces Swift style and conventions.
///
/// Configure ``SwiftLintOption`` values and select ``lint(_:useStdin:cachePath:noCache:enableAllRules:disableSourceKit:silenceDeprecationWarnings:)``
/// or ``analyze(_:compilerLogPath:compileCommands:)``. Options stay configured when another
/// subcommand is selected, in either call order, and render after `lint` or `analyze` (and after
/// the arguments of ``custom(_:)``), never for the other subcommands. Options only one subcommand
/// takes are parameters of its method. Every option value is attached to its option as one
/// `--name=value` argument (`--config=<path>`), because `swiftlint` reads a separate value that
/// starts with a dash as the next option. The paths of `lint` and `analyze`, and the baseline file
/// of `baseline report` and `baseline compare`, render last, after a `--`, so a path that starts
/// with `-` stays a path. Paths, `--config` files and the default
/// `.swiftlint.yml` resolve against the process working directory, so set that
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

    /// Appends a typed option shared by `swiftlint lint` and `swiftlint analyze`. Options render in
    /// the order they were added; an option added twice renders twice, as `--config` chains and
    /// repeated `--only-rule` need.
    public func option(_ option: SwiftLintOption) -> Self {
        modified(self) { $0.options.append(option) }
    }

    /// Appends several typed options shared by `swiftlint lint` and `swiftlint analyze`, in order.
    public func options(_ values: [SwiftLintOption]) -> Self {
        modified(self) { $0.options += values }
    }

    // MARK: - Operations

    /// `swiftlint lint [<options>] [-- <paths>…]`: lints files and prints violations. With
    /// ``SwiftLintOption/fix(format:)`` configured it also corrects them, so the run then
    /// **mutates** the linted files.
    ///
    /// - Parameters:
    ///   - paths: The files or directories to lint; the configuration's `included` paths when empty.
    ///   - useStdin: Lint standard input instead of files (`--use-stdin`).
    ///   - cachePath: The directory of the lint cache (`--cache-path`).
    ///   - noCache: Ignore the lint cache (`--no-cache`).
    ///   - enableAllRules: Run every rule, opt-in and disabled ones included, ignoring `only_rules`
    ///     (`--enable-all-rules`).
    ///   - disableSourceKit: Do not load SourceKit; rules that need it are skipped and reported
    ///     (`--disable-sourcekit`).
    ///   - silenceDeprecationWarnings: Do not print deprecation warnings
    ///     (`--silence-deprecation-warnings`).
    public func lint(
        _ paths: [String] = [],
        useStdin: Bool = false,
        cachePath: String? = nil,
        noCache: Bool = false,
        enableAllRules: Bool = false,
        disableSourceKit: Bool = false,
        silenceDeprecationWarnings: Bool = false
    ) -> Self {
        var args = ArgumentList()
        args.flag("--use-stdin", useStdin)
        args.flag("--silence-deprecation-warnings", silenceDeprecationWarnings)
        args.equalsOption("--cache-path", cachePath)
        args.flag("--no-cache", noCache)
        args.flag("--enable-all-rules", enableAllRules)
        args.flag("--disable-sourcekit", disableSourceKit)
        return select(.lintOrAnalyze(subcommand: "lint", ownOptions: args.arguments, paths: paths))
    }

    /// `swiftlint analyze [<options>] [-- <paths>…]`: runs the analyzer rules, which need the compiler
    /// invocations from a full `xcodebuild` log or a compilation database. With
    /// ``SwiftLintOption/fix(format:)`` configured it also corrects violations, so the run then
    /// **mutates** the analyzed files.
    ///
    /// - Parameters:
    ///   - paths: The files or directories to analyze; the configuration's `included` paths when
    ///     empty.
    ///   - compilerLogPath: The full `xcodebuild` log to read compiler arguments from
    ///     (`--compiler-log-path`).
    ///   - compileCommands: A compilation database to read compiler arguments from
    ///     (`--compile-commands`).
    public func analyze(_ paths: [String] = [], compilerLogPath: String? = nil, compileCommands: String? = nil) -> Self {
        var args = ArgumentList()
        args.equalsOption("--compiler-log-path", compilerLogPath)
        args.equalsOption("--compile-commands", compileCommands)
        return select(.lintOrAnalyze(subcommand: "analyze", ownOptions: args.arguments, paths: paths))
    }

    /// `swiftlint baseline report [--reporter <reporter>] [--output <output>] -- <baseline>`:
    /// reports the violations stored in a baseline file. Takes none of the configured options.
    ///
    /// - Parameters:
    ///   - path: The baseline file.
    ///   - reporter: The report format (`--reporter`); ``SwiftLintReporter/summary`` gives an
    ///     overview.
    ///   - output: Write the report to this file instead of stdout (`--output`).
    public func baselineReport(_ path: String, reporter: SwiftLintReporter? = nil, output: String? = nil) -> Self {
        var args = ArgumentList(["baseline", "report"])
        args.equalsOption("--reporter", reporter?.rawValue)
        args.equalsOption("--output", output)
        return select(.plain(args.arguments, path: path))
    }

    /// `swiftlint baseline compare --other-baseline <other> [--reporter <reporter>]
    /// [--output <output>] -- <baseline>`: reports the violations in `otherBaseline` that `path`
    /// does not have. Takes none of the configured options.
    ///
    /// - Parameters:
    ///   - path: The original baseline file.
    ///   - otherBaseline: The baseline compared against it (`--other-baseline`).
    ///   - reporter: The report format (`--reporter`).
    ///   - output: Write the report to this file instead of stdout (`--output`).
    public func baselineCompare(
        _ path: String,
        otherBaseline: String,
        reporter: SwiftLintReporter? = nil,
        output: String? = nil
    ) -> Self {
        var args = ArgumentList(["baseline", "compare"])
        args.equalsOption("--other-baseline", otherBaseline)
        args.equalsOption("--reporter", reporter?.rawValue)
        args.equalsOption("--output", output)
        return select(.plain(args.arguments, path: path))
    }

    /// `swiftlint docs [<rule-id>]`: opens the SwiftLint documentation, or one rule's page, in the
    /// default web browser. Takes none of the configured options.
    ///
    /// - Parameter ruleID: The rule whose page to open; the documentation home when `nil`.
    public func docs(_ ruleID: String? = nil) -> Self {
        select(.plain(["docs"] + (ruleID.map { [$0] } ?? [])))
    }

    /// **Mutating**: `swiftlint generate-docs [--path <path>] [--config <config>] [--enabled |
    /// --disabled] [--correctable]`: writes Markdown documentation for a group of rules. Takes
    /// none of the configured options.
    ///
    /// - Parameters:
    ///   - path: The directory the documentation is written to (`--path`); the tool defaults to
    ///     `rule_docs`.
    ///   - config: A configuration file that decides which rules are enabled (`--config`).
    ///   - enablement: Document only enabled or only disabled rules (`--enabled` / `--disabled`).
    ///   - correctable: Document only correctable rules (`--correctable`).
    public func generateDocs(
        path: String? = nil,
        config: String? = nil,
        enablement: SwiftLintRuleEnablement? = nil,
        correctable: Bool = false
    ) -> Self {
        var args = ArgumentList(["generate-docs"])
        args.equalsOption("--path", path)
        args.equalsOption("--config", config)
        args.append(contentsOf: enablement?.arguments ?? [])
        args.flag("--correctable", correctable)
        return select(.plain(args.arguments))
    }

    /// `swiftlint reporters`: lists the reporters and their identifiers. Takes none of the
    /// configured options.
    public func reporters() -> Self {
        select(.plain(["reporters"]))
    }

    /// `swiftlint rules [<options>] [<rule-id>]`: lists the rules and their identifiers, or
    /// describes one rule. Takes none of the configured options.
    ///
    /// - Parameters:
    ///   - ruleID: The rule to describe; every rule when `nil`.
    ///   - config: A configuration file that decides which rules are enabled (`--config`).
    ///   - enablement: List only enabled or only disabled rules (`--enabled` / `--disabled`).
    ///   - correctable: List only correctable rules (`--correctable`).
    ///   - verbose: Show the full configuration of each rule (`--verbose`).
    ///   - configOnly: Print only the YAML configuration (`--config-only`).
    ///   - defaultConfig: Print the default configuration (`--default-config`).
    public func rules(
        _ ruleID: String? = nil,
        config: String? = nil,
        enablement: SwiftLintRuleEnablement? = nil,
        correctable: Bool = false,
        verbose: Bool = false,
        configOnly: Bool = false,
        defaultConfig: Bool = false
    ) -> Self {
        var args = ArgumentList(["rules"])
        args.equalsOption("--config", config)
        args.append(contentsOf: enablement?.arguments ?? [])
        args.flag("--correctable", correctable)
        args.flag("--verbose", verbose)
        args.flag("--config-only", configOnly)
        args.flag("--default-config", defaultConfig)
        args.append(contentsOf: ruleID.map { [$0] } ?? [])
        return select(.plain(args.arguments))
    }

    /// `swiftlint version [--verbose] [--check-for-updates]`: prints the installed SwiftLint
    /// version. Takes none of the configured options.
    ///
    /// - Parameters:
    ///   - verbose: Print the full version information (`--verbose`).
    ///   - checkForUpdates: Also check whether a later version is available, which needs network
    ///     access (`--check-for-updates`).
    public func version(verbose: Bool = false, checkForUpdates: Bool = false) -> Self {
        var args = ArgumentList(["version"])
        args.flag("--verbose", verbose)
        args.flag("--check-for-updates", checkForUpdates)
        return select(.plain(args.arguments))
    }

    /// `swiftlint help [<subcommand>…]`: prints the subcommand list, or the usage of one
    /// subcommand such as `["baseline", "report"]`. Takes none of the configured options.
    public func help(_ subcommands: [String] = []) -> Self {
        select(.plain(["help"] + subcommands))
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; the configured options are kept and render after them.
    public func custom(_ arguments: [String]) -> Self {
        select(.custom(arguments))
    }

    /// Sets raw arguments placed after the subcommand and its options, and before the `--` that
    /// precedes the paths of `lint` and `analyze` and the baseline file of `baseline report` and
    /// `baseline compare`, replacing earlier ones, for a flag this wrapper does not model.
    /// Selecting another subcommand drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `swiftlint` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var args = ArgumentList()
            switch operation {
            case .lintOrAnalyze(let subcommand, let ownOptions, let paths):
                args.append(subcommand)
                args.append(contentsOf: options.flatMap(\.arguments))
                args.append(contentsOf: ownOptions)
                built.passthroughArguments = paths
            case .plain(let arguments, let path):
                args.append(contentsOf: arguments)
                built.passthroughArguments = path.map { [$0] } ?? []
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
        /// `lint` or `analyze`: takes the configured options, then its own options, then `--` and
        /// the paths.
        case lintOrAnalyze(subcommand: String, ownOptions: [String], paths: [String])
        /// A subcommand that takes none of the configured options, with its own arguments, then `--`
        /// and the file it acts on, if any.
        case plain([String], path: String? = nil)
        case custom([String])
    }
}
