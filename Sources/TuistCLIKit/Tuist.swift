import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `tuist` CLI, which generates Xcode projects from Swift manifests.
///
/// The options (``path(_:)``, ``configuration(_:)``, ``platform(_:)``, ``device(_:)``, ``os(_:)``,
/// ``verbose(_:)``, ``quiet(_:)``) stay configured when another subcommand is selected, in either call
/// order, and render only for the subcommands that take them. Options that belong to one subcommand
/// are parameters of its method.
///
/// ```swift
/// let install = try await Tuist(context: shell).path("ExampleApp").install().run()
/// let generate = try await Tuist(context: shell).path("ExampleApp").generate(open: false).run()
/// let tests = try await Tuist(context: shell).xcodebuildTest(xcodebuildArguments: ["-scheme", "ExampleApp"]).run()
/// ```
///
/// `tuist test`, `tuist build`, and `tuist generate` are command groups whose default subcommand is
/// `run`. ``test(scheme:testPlan:options:xcodebuildArguments:)``, ``build(scheme:clean:)``, and
/// ``generate(open:binaryCache:focusTargets:cacheProfile:destination:)`` render `run` only when a
/// scheme or focus targets follow, so one named like another subcommand of the group, such as
/// `list` or `xcode`, stays a scheme or target. That form needs Tuist 4.131 (`test run`), 4.134
/// (`build run`), or 4.136 (`generate run`) or later. Without a scheme or focus target the group's
/// default subcommand runs, as `tuist test`, `tuist build`, and `tuist generate` did before they
/// became groups.
///
/// Commands that manage Tuist accounts, organizations, projects, tokens, runners, sandboxes, or the
/// server's build and test dashboards are not modelled; select them with ``custom(_:)``.
public struct Tuist: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var projectPath: String?
    private var configurationName: String?
    private var platformValue: TuistPlatform?
    private var deviceName: String?
    private var osVersion: String?
    private var isVerbose = false
    private var isQuiet = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `tuist` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "tuist") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `tuist` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `tuist` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--path <directory>`: the directory holding `Project.swift`, `Workspace.swift`, or the plugin
    /// definition; `nil` removes it. Rendered for the subcommands that take it, which is most of
    /// them; not for ``version()``, the `xcodebuild` and `migration` subcommands, or ``setup(_:)``
    /// and ``teardown(_:)`` for insights.
    public func path(_ directory: String?) -> Self {
        modified(self) { $0.projectPath = directory }
    }

    /// `--configuration <name>`: the build configuration; `nil` removes it. Rendered for
    /// ``generate(open:binaryCache:focusTargets:cacheProfile:destination:)``,
    /// ``build(scheme:clean:)``, ``test(scheme:testPlan:options:xcodebuildArguments:)``,
    /// ``runApp(_:arguments:generate:clean:rosetta:)``,
    /// ``cacheWarm(targets:cacheProfile:destination:upload:generateOnly:)``,
    /// ``hashCache(destination:)``, ``share(_:platforms:derivedDataPath:executable:icon:track:releaseNotes:json:)``,
    /// and ``inspectBundle(_:platforms:derivedDataPath:tags:json:)``.
    public func configuration(_ name: String?) -> Self {
        modified(self) { $0.configurationName = name }
    }

    /// `--platform <platform>`; `nil` removes it. Rendered for ``build(scheme:clean:)``,
    /// ``test(scheme:testPlan:options:xcodebuildArguments:)``, and
    /// ``graph(format:open:outputPath:targets:skipTestTargets:skipExternalDependencies:skipMacroSupportTargets:algorithm:)``.
    public func platform(_ platform: TuistPlatform?) -> Self {
        modified(self) { $0.platformValue = platform }
    }

    /// `--device <name>`: the simulator or device to build, test, or run on; `nil` removes it.
    /// Rendered for ``build(scheme:clean:)``, ``test(scheme:testPlan:options:xcodebuildArguments:)``,
    /// and ``runApp(_:arguments:generate:clean:rosetta:)``.
    public func device(_ name: String?) -> Self {
        modified(self) { $0.deviceName = name }
    }

    /// `--os <version>`: the OS version of the device to build, test, or run on; `nil` removes it.
    /// Rendered for ``build(scheme:clean:)``, ``test(scheme:testPlan:options:xcodebuildArguments:)``,
    /// and ``runApp(_:arguments:generate:clean:rosetta:)``.
    public func os(_ version: String?) -> Self {
        modified(self) { $0.osVersion = version }
    }

    /// `--verbose`: verbose logging. A global flag, rendered for every subcommand.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    /// `--quiet`: only warnings and errors. A global flag, rendered for every subcommand.
    public func quiet(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isQuiet = enabled }
    }

    // MARK: - Dependencies and generation

    /// **Mutating**: `tuist install [--update] [<swiftPackageArguments>…]`: resolves the external
    /// dependencies declared in `Tuist/Package.swift`.
    ///
    /// - Parameters:
    ///   - update: Update the dependencies to their latest allowed versions (`--update`).
    ///   - swiftPackageArguments: Arguments Tuist forwards to the underlying `swift package`
    ///     invocation, such as `--replace-scm-with-registry`. Tuist forwards everything from the
    ///     first of them on, so ``trailingArguments(_:)`` reach `swift package` too.
    public func install(update: Bool = false, swiftPackageArguments: [String] = []) -> Self {
        var args = ArgumentList(["install"])
        args.flag("--update", update)
        return select(Operation(leading: args.arguments, shared: [.path], tail: swiftPackageArguments))
    }

    /// **Mutating**: `tuist generate [run] [--open | --no-open] [--binary-cache | --no-binary-cache]
    /// [--cache-profile <profile>] [--destination <destination>] [<focusTargets>…]`: generates the
    /// Xcode workspace. `run` renders only with focus targets, and then needs Tuist 4.136 or later.
    ///
    /// - Parameters:
    ///   - open: Open the generated project in Xcode (`--open`) or not (`--no-open`); `nil` keeps
    ///     the tool's default, which opens it outside CI.
    ///   - binaryCache: Use cached binaries (`--binary-cache`) or sources only
    ///     (`--no-binary-cache`); `nil` keeps the tool's default. Tuist deprecates
    ///     `--no-binary-cache` in favour of `cacheProfile: .sourcesOnly`.
    ///   - focusTargets: Targets to focus on, by name or tag query; all targets when empty.
    ///   - cacheProfile: The binary cache profile (`--cache-profile`); `nil` keeps the profile
    ///     `Tuist.swift` configures.
    ///   - destination: The destinations to generate (`--destination`); `nil` keeps the tool's
    ///     default, every destination.
    public func generate(
        open: Bool? = nil,
        binaryCache: Bool? = nil,
        focusTargets: [String] = [],
        cacheProfile: TuistCacheProfile? = nil,
        destination: TuistCacheDestination? = nil
    ) -> Self {
        var args = ArgumentList(["generate"] + (focusTargets.isEmpty ? [] : ["run"]))
        args.toggle("open", open)
        args.toggle("binary-cache", binaryCache)
        args.option("--cache-profile", cacheProfile?.rawValue)
        args.option("--destination", destination?.rawValue)
        return select(Operation(leading: args.arguments, shared: [.path, .configuration], tail: focusTargets))
    }

    /// **Mutating**: `tuist edit [--permanent] [--only-current-directory]`: generates a project for
    /// editing the manifests and opens it in Xcode. Without `permanent`, Tuist blocks until the
    /// project is closed.
    ///
    /// - Parameters:
    ///   - permanent: Create the project in the project directory and return without blocking
    ///     (`--permanent`).
    ///   - onlyCurrentDirectory: Include only the manifest in the current directory
    ///     (`--only-current-directory`).
    public func edit(permanent: Bool = false, onlyCurrentDirectory: Bool = false) -> Self {
        var args = ArgumentList(["edit"])
        args.flag("--permanent", permanent)
        args.flag("--only-current-directory", onlyCurrentDirectory)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }

    /// `tuist dump [<manifest>]`: prints a manifest as JSON.
    ///
    /// - Parameter manifest: The manifest to print; `nil` keeps the tool's default, `project`.
    public func dump(_ manifest: TuistManifest? = nil) -> Self {
        select(Operation(leading: ["dump"], shared: [.path], tail: manifest.map { [$0.rawValue] } ?? []))
    }

    /// `tuist graph [--format <format>] [--open | --no-open] [--output-path <path>]
    /// [--skip-test-targets] [--skip-external-dependencies] [--skip-macro-support-targets]
    /// [--algorithm <algorithm>] [<targets>…]`: writes the project's dependency graph.
    ///
    /// - Parameters:
    ///   - format: The output format (`--format`); `nil` keeps the tool's default, PNG.
    ///   - open: Open the written file (`--open`) or not (`--no-open`); `nil` keeps the tool's
    ///     default, which opens it.
    ///   - outputPath: The directory the graph is written to (`--output-path`).
    ///   - targets: Targets to show, with their dependencies; every target when empty.
    ///   - skipTestTargets: Leave test targets out (`--skip-test-targets`).
    ///   - skipExternalDependencies: Leave external dependencies out (`--skip-external-dependencies`).
    ///   - skipMacroSupportTargets: Leave Swift macro support targets out
    ///     (`--skip-macro-support-targets`).
    ///   - algorithm: The Graphviz layout algorithm (`--algorithm`); `nil` keeps the tool's
    ///     default, `dot`.
    public func graph(
        format: TuistGraphFormat? = nil,
        open: Bool? = nil,
        outputPath: String? = nil,
        targets: [String] = [],
        skipTestTargets: Bool = false,
        skipExternalDependencies: Bool = false,
        skipMacroSupportTargets: Bool = false,
        algorithm: TuistGraphLayoutAlgorithm? = nil
    ) -> Self {
        var args = ArgumentList(["graph"])
        args.option("--format", format?.rawValue)
        args.toggle("open", open)
        args.option("--output-path", outputPath)
        args.flag("--skip-test-targets", skipTestTargets)
        args.flag("--skip-external-dependencies", skipExternalDependencies)
        args.flag("--skip-macro-support-targets", skipMacroSupportTargets)
        args.option("--algorithm", algorithm?.rawValue)
        return select(Operation(leading: args.arguments, shared: [.path, .platform], tail: targets))
    }

    /// **Mutating**: `tuist clean [--remote] [<categories>…]`: deletes cached artifacts; every
    /// category when `categories` is empty.
    ///
    /// - Parameters:
    ///   - categories: The categories to delete.
    ///   - remote: Also clean the project's remote cache on the Tuist server (`--remote`), which
    ///     needs an authenticated session.
    public func clean(_ categories: [TuistCleanCategory] = [], remote: Bool = false) -> Self {
        var args = ArgumentList(["clean"])
        args.flag("--remote", remote)
        return select(Operation(leading: args.arguments, shared: [.path], tail: categories.map(\.rawValue)))
    }

    // MARK: - Build, test, and run

    /// `tuist build [run] [--clean] [<scheme>]`: builds the project. `run` renders only with a
    /// scheme, and then needs Tuist 4.134 or later.
    ///
    /// Tuist deprecates and hides `tuist build run` in favour of `tuist xcodebuild build`
    /// (``xcodebuildBuild(xcodebuildArguments:runReportPath:)``), so this method models no further
    /// flags.
    ///
    /// - Parameters:
    ///   - scheme: The scheme to build; every buildable scheme when `nil`.
    ///   - clean: Clean the project before building (`--clean`).
    public func build(scheme: String? = nil, clean: Bool = false) -> Self {
        var args = ArgumentList(["build"] + (scheme == nil ? [] : ["run"]))
        args.flag("--clean", clean)
        return select(
            Operation(leading: args.arguments, shared: [.path, .configuration, .platform, .destination], tail: scheme.map { [$0] } ?? []))
    }

    /// `tuist test [run <scheme>] [--test-plan <name>] [<options>…] [-- <xcodebuildArguments>…]`:
    /// tests the project. `run` renders only with a scheme, and then needs Tuist 4.131 or later.
    ///
    /// The scheme renders right after `test run`, because `--test-targets`, `--skip-test-targets`,
    /// `--filter-configurations`, and `--skip-configurations` take every value up to the next
    /// option.
    ///
    /// - Parameters:
    ///   - scheme: The scheme to test; every testable target when `nil`.
    ///   - testPlan: The test plan to run (`--test-plan`).
    ///   - options: Test selection, caching, sharding, and reporting options.
    ///   - xcodebuildArguments: Arguments passed through to `xcodebuild` after `--`, such as
    ///     `-destination`. Tuist rejects `-scheme`, `-workspace`, and `-project` here.
    public func test(
        scheme: String? = nil,
        testPlan: String? = nil,
        options: TuistTestOptions = TuistTestOptions(),
        xcodebuildArguments: [String] = []
    ) -> Self {
        var args = ArgumentList(["test"])
        args.append(contentsOf: scheme.map { ["run", $0] } ?? [])
        args.option("--test-plan", testPlan)
        args.append(contentsOf: options.arguments)
        return select(
            Operation(
                leading: args.arguments,
                shared: [.path, .configuration, .platform, .destination],
                passthrough: xcodebuildArguments
            )
        )
    }

    /// `tuist run [--generate] [--clean] [--rosetta] <runnable> [-- <arguments>…]`: builds and runs
    /// a scheme of a generated project, or downloads and runs a preview. Named `runApp` because
    /// `run()` executes the command.
    ///
    /// Tuist forwards everything after `runnable` to the app, so ``trailingArguments(_:)`` render
    /// before `runnable` and reach `tuist run` itself.
    ///
    /// - Parameters:
    ///   - runnable: A scheme, a preview URL, or an app name with a specifier (`ExampleApp@latest`).
    ///   - arguments: Launch arguments for the app, passed after `--`.
    ///   - generate: Generate the project before running (`--generate`).
    ///   - clean: Clean the project before running (`--clean`).
    ///   - rosetta: Run the simulator under Rosetta (`--rosetta`).
    public func runApp(
        _ runnable: String,
        arguments: [String] = [],
        generate: Bool = false,
        clean: Bool = false,
        rosetta: Bool = false
    ) -> Self {
        var args = ArgumentList(["run"])
        args.flag("--generate", generate)
        args.flag("--clean", clean)
        args.flag("--rosetta", rosetta)
        return select(
            Operation(
                leading: args.arguments,
                shared: [.path, .configuration, .destination],
                tail: [runnable],
                passthrough: arguments,
                trailingBeforeTail: true
            )
        )
    }

    /// `tuist version`: prints the installed Tuist version.
    public func version() -> Self {
        select(Operation(leading: ["version"]))
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; of the configured options only ``verbose(_:)`` and ``quiet(_:)`` render after
    /// them.
    public func custom(_ arguments: [String]) -> Self {
        select(Operation(leading: arguments))
    }

    /// Sets raw arguments placed after the subcommand, its options, and its positionals, replacing
    /// earlier ones, for a flag this wrapper does not model. Selecting another subcommand drops them.
    /// For ``install(update:swiftPackageArguments:)`` and the `xcodebuild` subcommands, which
    /// forward everything after their first positional, these are forwarded too.
    /// ``runApp(_:arguments:generate:clean:rosetta:)`` renders them before the runnable instead, so
    /// they reach `tuist run` rather than the app.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `tuist` command. Pure: launches nothing.
    ///
    /// Renders the subcommand and its own options, the configured options it takes, the global
    /// flags, its positionals, the trailing arguments, then `--` and any pass-through arguments.
    /// For ``runApp(_:arguments:generate:clean:rosetta:)`` the trailing arguments precede the
    /// runnable.
    public func command() -> Command {
        modified(spec) { built in
            let selected = operation ?? Operation(leading: [])
            var args = ArgumentList(selected.leading)
            if selected.shared.contains(.path) {
                args.option("--path", projectPath)
            }
            if selected.shared.contains(.configuration) {
                args.option("--configuration", configurationName)
            }
            if selected.shared.contains(.platform) {
                args.option("--platform", platformValue?.rawValue)
            }
            if selected.shared.contains(.destination) {
                args.option("--device", deviceName)
                args.option("--os", osVersion)
            }
            args.flag("--verbose", isVerbose)
            args.flag("--quiet", isQuiet)
            if selected.trailingBeforeTail {
                args.append(contentsOf: built.trailingArguments)
                built.trailingArguments = []
            }
            args.append(contentsOf: selected.tail)
            built.arguments = args.arguments
            built.passthroughArguments = selected.passthrough
        }.command()
    }

    func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension Tuist {
    /// A configured option that only some subcommands take.
    enum SharedOption: Sendable {
        case path
        case configuration
        case platform
        /// `--device` and `--os`.
        case destination
    }

    /// The selected subcommand.
    struct Operation: Sendable {
        /// The subcommand, its own options, and any positional that must precede them.
        var leading: [String]
        /// The configured options this subcommand accepts.
        var shared: Set<SharedOption> = []
        /// The positionals and forwarded arguments, rendered after every option.
        var tail: [String] = []
        /// Arguments rendered after a `--` separator.
        var passthrough: [String] = []
        /// Whether the trailing arguments render before ``tail``, for a subcommand that forwards
        /// everything after its first positional.
        var trailingBeforeTail = false
    }
}
