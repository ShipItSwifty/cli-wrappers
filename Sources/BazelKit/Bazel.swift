import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `bazel` (or `bazelisk`):
/// `bazel [startup options] <command> [options] [targets] [-- args]`.
///
/// Startup options (``startupOption(_:)``) render before the command for every command. Command
/// options (``option(_:)``, ``options(_:)``) render after the command and its own options and
/// before its targets, for every command but `version`, `shutdown`, `dump`, `help`, and `license`,
/// which take none of them. Both stay configured when another command is selected, in either call
/// order. Options only one command takes are parameters of its method.
///
/// `query` and `mod` take the command options too, but accept only Bazel's common options (such
/// as `--config`, `--color`, and the build event options), the core and package-loading options,
/// and, for `query`, `--keep_going`. They reject build and test options such as `--test_output`,
/// so keep those off a value shared with ``query(_:output:orderOutput:options:)`` or
/// ``mod(_:arguments:output:)``.
///
/// ``trailingArguments(_:)`` render after the command options and before the targets. When a
/// target starts with `-`, such as the negative pattern `-//app/legacy/...`, a `--` precedes the
/// targets, because Bazel reads anything before it that starts with `-` as an option.
///
/// The flags target Bazel 8 and 9. Every flag is in the command-line reference of both, including
/// ones Bazel 9 deprecates (such as `--batch`); Bazel 7 is not targeted. A flag that a later
/// release introduced says so in its documentation, and the tool itself rejects a flag its version
/// does not know.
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

    /// `bazel build [--] <targets>`. A target that starts with `-` subtracts its pattern from
    /// the others.
    public func build(_ targets: [String]) -> Self {
        select(Operation(command: ["build"], targets: targets))
    }

    /// `bazel test [--] <targets>`. A target that starts with `-` subtracts its pattern from the
    /// others.
    public func test(_ targets: [String]) -> Self {
        select(Operation(command: ["test"], targets: targets))
    }

    /// `bazel run [<run options>] <target> [-- <arguments>]`: builds and runs one target, passing
    /// `arguments` to it after `--`. Named `runTarget` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - target: The target to build and run.
    ///   - arguments: The target's own arguments, placed after `--`.
    ///   - scriptPath: Write a shell script that runs the target to this file instead of running it
    ///     (`--script_path`).
    ///   - runInCWD: Run the target in the current working directory instead of its runfiles tree
    ///     (`--run_in_cwd`; Bazel 8.5 and later).
    public func runTarget(
        _ target: String,
        arguments: [String] = [],
        scriptPath: String? = nil,
        runInCWD: Bool = false
    ) -> Self {
        var command = ArgumentList(["run"])
        command.equalsOption("--script_path", scriptPath)
        command.flag("--run_in_cwd", runInCWD)
        return modified(select(Operation(command: command.arguments, targets: [target], separatesTargets: false))) {
            $0.spec.passthroughArguments = arguments
        }
    }

    /// `bazel coverage [--] <targets>`: runs the tests with coverage collection.
    public func coverage(_ targets: [String]) -> Self {
        select(Operation(command: ["coverage"], targets: targets))
    }

    /// `bazel query [<query options>] <expression>`.
    ///
    /// The configured command options render here too; `query` rejects the build and test ones
    /// (see ``Bazel``).
    ///
    /// - Parameters:
    ///   - expression: The query expression.
    ///   - output: The output format (`--output`); `nil` keeps the tool's default, labels.
    ///   - orderOutput: The result order (`--order_output`).
    ///   - options: Options shared by the query commands, rendered after these.
    public func query(
        _ expression: String,
        output: BazelQueryOutput? = nil,
        orderOutput: BazelQueryOrderOutput? = nil,
        options: [BazelQueryOption] = []
    ) -> Self {
        var command = ArgumentList(["query"])
        command.equalsOption("--output", output?.rawValue)
        command.equalsOption("--order_output", orderOutput?.rawValue)
        command.append(contentsOf: options.flatMap(\.arguments))
        return select(Operation(command: command.arguments, targets: [expression]))
    }

    /// `bazel cquery [<query options>] <expression>`: queries with the build configuration applied.
    ///
    /// - Parameters:
    ///   - expression: The query expression.
    ///   - output: The output format (`--output`); `nil` keeps the tool's default, labels.
    ///   - transitions: How much transition information to print (`--transitions`), which
    ///     ``BazelCQueryOutput/transitions`` output needs.
    ///   - starlarkExpr: The Starlark expression that formats each target for
    ///     ``BazelCQueryOutput/starlark`` output (`--starlark:expr`).
    ///   - starlarkFile: A file defining the `format` function for ``BazelCQueryOutput/starlark``
    ///     output (`--starlark:file`).
    ///   - options: Options shared by the query commands, rendered after these.
    public func cquery(
        _ expression: String,
        output: BazelCQueryOutput? = nil,
        transitions: BazelCQueryTransitions? = nil,
        starlarkExpr: String? = nil,
        starlarkFile: String? = nil,
        options: [BazelQueryOption] = []
    ) -> Self {
        var command = ArgumentList(["cquery"])
        command.equalsOption("--output", output?.rawValue)
        command.equalsOption("--transitions", transitions?.rawValue)
        command.equalsOption("--starlark:expr", starlarkExpr)
        command.equalsOption("--starlark:file", starlarkFile)
        command.append(contentsOf: options.flatMap(\.arguments))
        return select(Operation(command: command.arguments, targets: [expression]))
    }

    /// `bazel aquery [<query options>] <expression>`: queries the action graph.
    ///
    /// - Parameters:
    ///   - expression: The query expression.
    ///   - output: The output format (`--output`); `nil` keeps the tool's default, text.
    ///   - includeCommandline: Include each action's command line (`--include_commandline` /
    ///     `--noinclude_commandline`); `nil` keeps the tool's default, included.
    ///   - includeArtifacts: Include each action's input and output names (`--include_artifacts` /
    ///     `--noinclude_artifacts`); `nil` keeps the tool's default, included.
    ///   - includeParamFiles: Include the contents of the param files actions use
    ///     (`--include_param_files`).
    ///   - options: Options shared by the query commands, rendered after these.
    public func aquery(
        _ expression: String,
        output: BazelAQueryOutput? = nil,
        includeCommandline: Bool? = nil,
        includeArtifacts: Bool? = nil,
        includeParamFiles: Bool = false,
        options: [BazelQueryOption] = []
    ) -> Self {
        var command = ArgumentList(["aquery"])
        command.equalsOption("--output", output?.rawValue)
        command.append(contentsOf: Self.toggle("include_commandline", includeCommandline))
        command.append(contentsOf: Self.toggle("include_artifacts", includeArtifacts))
        command.flag("--include_param_files", includeParamFiles)
        command.append(contentsOf: options.flatMap(\.arguments))
        return select(Operation(command: command.arguments, targets: [expression]))
    }

    /// `bazel info [--show_make_env] [<keys>…]`, such as `bazel-bin` or `output_base`; every key
    /// when empty.
    ///
    /// - Parameters:
    ///   - keys: The keys to print.
    ///   - showMakeEnv: Also print the "Make" environment (`--show_make_env`).
    public func info(_ keys: [String] = [], showMakeEnv: Bool = false) -> Self {
        select(Operation(command: ["info"] + flag("--show_make_env", showMakeEnv), targets: keys))
    }

    /// **Mutating**: `bazel clean [--expunge] [--async]`: removes build outputs.
    ///
    /// - Parameters:
    ///   - expunge: Remove the whole output base and stop the server (`--expunge`).
    ///   - isAsync: Delete in the background, so the next command can start at once (`--async`).
    public func clean(expunge: Bool = false, async isAsync: Bool = false) -> Self {
        var command = ArgumentList(["clean"])
        command.flag("--expunge", expunge)
        command.flag("--async", isAsync)
        return select(Operation(command: command.arguments, targets: []))
    }

    /// `bazel mod <subcommand> [--output=<format>] [<arguments>…]`: queries the Bzlmod external
    /// dependency graph.
    ///
    /// The configured command options render here too; `mod` rejects the build and test ones and
    /// `--keep_going` (see ``Bazel``).
    ///
    /// - Parameters:
    ///   - subcommand: The `mod` subcommand.
    ///   - arguments: The subcommand's own arguments, such as module names, placed after the options.
    ///   - output: The output format (`--output`); `nil` keeps the tool's default, text.
    public func mod(_ subcommand: BazelModSubcommand, arguments: [String] = [], output: BazelModOutput? = nil) -> Self {
        select(Operation(command: ["mod", subcommand.rawValue] + equalsOption("--output", output?.rawValue), targets: arguments))
    }

    /// `bazel fetch [<fetch options>] [<targets>…]`: fetches external repositories; every one
    /// the targets need, or, with no targets and no options, every one.
    ///
    /// - Parameters:
    ///   - targets: Fetch only the repositories these targets need.
    ///   - all: Fetch every external repository (`--all`).
    ///   - configure: Fetch only repositories marked `configure` (`--configure`).
    ///   - repos: Fetch only these repositories, as `@apparent_name` or `@@canonical_name`
    ///     (`--repo`, once per repository).
    ///   - force: Fetch again even when a repository already exists (`--force`).
    public func fetch(
        _ targets: [String] = [],
        all: Bool = false,
        configure: Bool = false,
        repos: [String] = [],
        force: Bool = false
    ) -> Self {
        var command = ArgumentList(["fetch"])
        command.flag("--all", all)
        command.flag("--configure", configure)
        command.append(contentsOf: repos.map { "--repo=\($0)" })
        command.flag("--force", force)
        return select(Operation(command: command.arguments, targets: targets))
    }

    /// **Mutating**: `bazel vendor [--repo=<repo>…] [<targets>…]`: downloads external repositories
    /// into the directory ``BazelOption/vendorDir(_:)`` names.
    ///
    /// - Parameters:
    ///   - targets: Vendor only the repositories these targets need.
    ///   - repos: Vendor only these repositories, as `@apparent_name` or `@@canonical_name`
    ///     (`--repo`, once per repository).
    public func vendor(_ targets: [String] = [], repos: [String] = []) -> Self {
        select(Operation(command: ["vendor"] + repos.map { "--repo=\($0)" }, targets: targets))
    }

    /// `bazel config [--dump_all] [--output=<format>] [<id> [<id>]]`: prints the build
    /// configurations the last build left in the cache, or the difference between two. Bazel hides
    /// this command from `bazel help` and calls it experimental.
    ///
    /// - Parameters:
    ///   - configurationIDs: One configuration to print, or two to compare; every configuration's
    ///     id when empty.
    ///   - dumpAll: Print every configuration in full, not only the ids (`--dump_all`).
    ///   - output: The output format (`--output`); `nil` keeps the tool's default, text.
    public func config(_ configurationIDs: [String] = [], dumpAll: Bool = false, output: BazelConfigOutput? = nil) -> Self {
        var command = ArgumentList(["config"])
        command.flag("--dump_all", dumpAll)
        command.equalsOption("--output", output?.rawValue)
        return select(Operation(command: command.arguments, targets: configurationIDs))
    }

    /// `bazel canonicalize-flags [<options>] -- <flags>`: prints `flags` in canonical form, to tell
    /// whether two flag lists have the same effect.
    ///
    /// - Parameters:
    ///   - flags: The flags to canonicalize, placed after `--`.
    ///   - forCommand: The command the flags are for (`--for_command`); the tool defaults to `build`.
    ///   - invocationPolicy: An invocation policy applied to the flags first
    ///     (`--invocation_policy`).
    ///   - canonicalizePolicy: Print the canonical policy instead of the flags
    ///     (`--canonicalize_policy`).
    public func canonicalizeFlags(
        _ flags: [String],
        forCommand: String? = nil,
        invocationPolicy: String? = nil,
        canonicalizePolicy: Bool = false
    ) -> Self {
        var command = ArgumentList(["canonicalize-flags"])
        command.equalsOption("--for_command", forCommand)
        command.equalsOption("--invocation_policy", invocationPolicy)
        command.flag("--canonicalize_policy", canonicalizePolicy)
        return modified(select(Operation(command: command.arguments, targets: []))) {
            $0.spec.passthroughArguments = flags
        }
    }

    /// `bazel print_action [--print_action_mnemonics=<mnemonic>…] <targets>`: builds the targets and
    /// prints their actions. Bazel expects source files as targets, with
    /// ``BazelOption/compileOneDependency`` set.
    ///
    /// - Parameters:
    ///   - targets: The targets, usually source files.
    ///   - mnemonics: Print only actions with these mnemonics (`--print_action_mnemonics`, once per
    ///     mnemonic); every action when empty.
    public func printAction(_ targets: [String], mnemonics: [String] = []) -> Self {
        select(Operation(command: ["print_action"] + mnemonics.map { "--print_action_mnemonics=\($0)" }, targets: targets))
    }

    /// **Mutating**: `bazel mobile-install [<options>] <target>`: builds an Android app and installs
    /// it on a device through `adb`. Bazel calls this command experimental.
    ///
    /// - Parameters:
    ///   - target: The `android_binary` target.
    ///   - device: The `adb` serial of the device (`--device`); the first device when `nil`.
    ///   - adb: The `adb` executable (`--adb`); the Android SDK's when `nil`.
    ///   - adbArgs: Extra arguments for `adb` (`--adb_arg`, once per argument).
    ///   - start: How the app starts after installing (`--start`); the tool defaults to
    ///     ``BazelMobileInstallStart/no``.
    ///   - splitAPKs: Install with split APKs (`--split_apks`). Bazel 8 and 9 accept the flag,
    ///     but their mobile-install, which runs the `rules_android` aspect, no longer reads it.
    ///   - incremental: Skip work the device's current state makes unnecessary (`--incremental`).
    ///     Bazel 8 and 9 accept the flag, but their mobile-install, which runs the `rules_android`
    ///     aspect, no longer reads it.
    public func mobileInstall(
        _ target: String,
        device: String? = nil,
        adb: String? = nil,
        adbArgs: [String] = [],
        start: BazelMobileInstallStart? = nil,
        splitAPKs: Bool = false,
        incremental: Bool = false
    ) -> Self {
        var command = ArgumentList(["mobile-install"])
        command.equalsOption("--device", device)
        command.equalsOption("--adb", adb)
        command.append(contentsOf: adbArgs.map { "--adb_arg=\($0)" })
        command.equalsOption("--start", start?.rawValue)
        command.flag("--split_apks", splitAPKs)
        command.flag("--incremental", incremental)
        return select(Operation(command: command.arguments, targets: [target]))
    }

    /// `bazel dump [<options>]`: prints the server's internal state, as a debugging aid whose output
    /// is not a stable interface. Takes none of the command options.
    ///
    /// - Parameters:
    ///   - packages: The package cache (`--packages`).
    ///   - actionCache: The action cache (`--action_cache`).
    ///   - ruleClasses: The rule classes (`--rule_classes`).
    ///   - rules: The rules, with counts and memory use when tracked (`--rules`).
    ///   - skylarkMemory: Write a pprof memory profile to this file (`--skylark_memory`).
    ///   - skyframe: Which part of the Skyframe graph to print (`--skyframe`).
    ///   - skykeyFilter: A regular expression that selects the SkyKeys `skyframe` prints
    ///     (`--skykey_filter`).
    public func dump(
        packages: Bool = false,
        actionCache: Bool = false,
        ruleClasses: Bool = false,
        rules: Bool = false,
        skylarkMemory: String? = nil,
        skyframe: BazelSkyframeDump? = nil,
        skykeyFilter: String? = nil
    ) -> Self {
        var command = ArgumentList(["dump"])
        command.flag("--packages", packages)
        command.flag("--action_cache", actionCache)
        command.flag("--rule_classes", ruleClasses)
        command.flag("--rules", rules)
        command.equalsOption("--skylark_memory", skylarkMemory)
        command.equalsOption("--skyframe", skyframe?.rawValue)
        command.equalsOption("--skykey_filter", skykeyFilter)
        return select(Operation(command: command.arguments, targets: [], takesCommandOptions: false))
    }

    /// **Mutating**: `bazel shutdown [--iff_heap_size_greater_than=<MB>]`: stops the Bazel server.
    /// Takes none of the command options.
    ///
    /// - Parameter iffHeapSizeGreaterThan: Stop the server only when its JVM uses more than this
    ///   many megabytes (`--iff_heap_size_greater_than`).
    public func shutdown(iffHeapSizeGreaterThan: Int? = nil) -> Self {
        var command = ArgumentList(["shutdown"])
        command.equalsOption("--iff_heap_size_greater_than", iffHeapSizeGreaterThan)
        return select(Operation(command: command.arguments, targets: [], takesCommandOptions: false))
    }

    /// `bazel version [--gnu_format]`: prints the Bazel version. Takes none of the command options.
    ///
    /// - Parameter gnuFormat: Print it the way the GNU standards describe (`--gnu_format`).
    public func version(gnuFormat: Bool = false) -> Self {
        select(Operation(command: ["version"] + flag("--gnu_format", gnuFormat), targets: [], takesCommandOptions: false))
    }

    /// `bazel help [--help_verbosity=<level>] [<topic>]`: prints the command index, or help for a
    /// command or a topic such as `startup_options`, `target-syntax`, or `info-keys`. Takes none
    /// of the command options.
    ///
    /// - Parameters:
    ///   - topic: The command or topic; the command index when `nil`.
    ///   - verbosity: How much to print about each option (`--help_verbosity`).
    public func help(_ topic: String? = nil, verbosity: BazelHelpVerbosity? = nil) -> Self {
        select(
            Operation(
                command: ["help"] + equalsOption("--help_verbosity", verbosity?.rawValue),
                targets: topic.map { [$0] } ?? [],
                takesCommandOptions: false
            ))
    }

    /// `bazel license`: prints the licenses of Bazel and its bundled components. Takes none of the
    /// command options.
    public func license() -> Self {
        select(Operation(command: ["license"], targets: [], takesCommandOptions: false))
    }

    // MARK: - Escape hatches

    /// Selects a command this wrapper does not model. `arguments` replace the current command and
    /// its targets; the configured startup options render before them and the command options
    /// after them.
    public func custom(_ arguments: [String]) -> Self {
        select(Operation(command: arguments, targets: []))
    }

    /// Sets raw arguments placed after the command options and before the targets, replacing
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
            args.append(contentsOf: built.trailingArguments)
            if operation.separatesTargets && operation.targets.contains(where: { $0.hasPrefix("-") }) {
                args.append("--")
            }
            args.append(contentsOf: operation.targets)
            built.arguments = args.arguments
            built.trailingArguments = []
        }
        .command()
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }

    /// `--<name>` or `--no<name>`, Bazel's spelling of a boolean; `nil` renders nothing.
    private static func toggle(_ name: String, _ value: Bool?) -> [String] {
        guard let value else { return [] }
        return [value ? "--\(name)" : "--no\(name)"]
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
        /// Whether a `--` precedes the targets when one starts with `-`; `run` keeps its `--` for
        /// the target's own arguments.
        var separatesTargets = true
    }
}
