import Foundation
import SwiftyShell
internal import WrapperSupport

/// Build configurations accepted by `swift build --configuration` and `swift test --configuration`.
public enum SwiftPMConfiguration: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `debug` (the tool's default).
    case debug
    /// `release`.
    case release
}

/// Output formats accepted by `swift package describe --type`.
public enum SwiftPMDescribeType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `json`.
    case json
    /// `text` (the tool's default).
    case text
    /// `mermaid`: a Mermaid diagram.
    case mermaid
}

/// Output formats accepted by `swift package show-dependencies --format`.
public enum SwiftPMDependencyFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `dot`: a Graphviz graph.
    case dot
    /// `json`.
    case json
    /// `flatlist`: one dependency per line.
    case flatList = "flatlist"
}

/// Typed `swift` package workflows: build, test, coverage, format lint, and manifest inspection.
///
/// A standalone family rather than an extension of SwiftyShell's `Swift` type: enabling that
/// trait adds a public type named `Swift` to every module that imports SwiftyShell, shadowing the
/// standard library's module name (`Swift.Duration` stops resolving).
///
/// The package options (``packagePath(_:)``, ``scratchPath(_:)``, ``configuration(_:)``) stay
/// configured when another operation is selected, in either call order, and render only for the
/// operations that take them.
///
/// ```swift
/// let output = try await SwiftPM(context: shell)
///     .packagePath(".")
///     .test(parallel: true, eventStreamOutputPath: "events.jsonl", xunitOutput: "xunit.xml")
///     .run()
/// ```
public struct SwiftPM: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var packagePathValue: String?
    private var scratchPathValue: String?
    private var configurationValue: SwiftPMConfiguration?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `swift` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "swift") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `swift` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `swift` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--package-path <path>`: the package directory (the tool defaults to the working directory);
    /// `nil` removes it. Rendered for the build, test, and `swift package` operations, not for
    /// ``formatLint(paths:configuration:recursive:strict:)`` or ``version()``.
    public func packagePath(_ path: String?) -> Self {
        modified(self) { $0.packagePathValue = path }
    }

    /// `--scratch-path <path>`: the build directory (the tool defaults to `.build`); `nil` removes
    /// it. Rendered for the same operations as ``packagePath(_:)``.
    public func scratchPath(_ path: String?) -> Self {
        modified(self) { $0.scratchPathValue = path }
    }

    /// `--configuration <configuration>`: the build configuration (the tool defaults to
    /// ``SwiftPMConfiguration/debug``); `nil` removes it. Rendered for ``build(product:buildTests:)``,
    /// ``test(parallel:numWorkers:eventStreamOutputPath:xunitOutput:attachmentsPath:enableCodeCoverage:skipBuild:filter:skip:)``,
    /// and ``codeCoveragePath()``.
    public func configuration(_ configuration: SwiftPMConfiguration?) -> Self {
        modified(self) { $0.configurationValue = configuration }
    }

    // MARK: - Operations

    /// `swift build [--product <product>] [--build-tests]`: builds the package.
    ///
    /// - Parameters:
    ///   - product: Build only this product (`--product`).
    ///   - buildTests: Build the test targets too (`--build-tests`).
    public func build(product: String? = nil, buildTests: Bool = false) -> Self {
        var args = ArgumentList()
        args.option("--product", product)
        args.flag("--build-tests", buildTests)
        return select(.build(args.arguments))
    }

    /// **Mutating**: `swift test …`: builds and runs the package tests.
    ///
    /// SwiftPM writes XCTest results to `--xunit-output` only when tests run with `--parallel`, so
    /// pass `parallel: true` together with `xunitOutput`.
    ///
    /// - Parameters:
    ///   - parallel: Run XCTest cases in parallel worker processes (`--parallel`) or not
    ///     (`--no-parallel`); `nil` keeps the tool's default, which is not parallel.
    ///   - numWorkers: The number of XCTest worker processes (`--num-workers`); Swift Testing
    ///     schedules its own tests.
    ///   - eventStreamOutputPath: Write the newline-delimited JSON event stream here
    ///     (`--event-stream-output-path`).
    ///   - xunitOutput: Write the XCTest JUnit report here (`--xunit-output`).
    ///   - attachmentsPath: Write Swift Testing attachments here (`--attachments-path`); the
    ///     directory must exist.
    ///   - enableCodeCoverage: Collect code coverage (`--enable-code-coverage`).
    ///   - skipBuild: Run the tests without building them first (`--skip-build`).
    ///   - filter: Run only the tests matching these regular expressions, one `--filter` each.
    ///   - skip: Skip the tests matching these regular expressions, one `--skip` each.
    public func test(
        parallel: Bool? = nil,
        numWorkers: Int? = nil,
        eventStreamOutputPath: String? = nil,
        xunitOutput: String? = nil,
        attachmentsPath: String? = nil,
        enableCodeCoverage: Bool = false,
        skipBuild: Bool = false,
        filter: [String] = [],
        skip: [String] = []
    ) -> Self {
        var args = ArgumentList()
        args.toggle("parallel", parallel)
        args.option("--num-workers", numWorkers)
        args.option("--event-stream-output-path", eventStreamOutputPath)
        args.option("--xunit-output", xunitOutput)
        args.option("--attachments-path", attachmentsPath)
        args.flag("--enable-code-coverage", enableCodeCoverage)
        args.flag("--skip-build", skipBuild)
        args.repeated("--filter", filter)
        args.repeated("--skip", skip)
        return select(.test(args.arguments))
    }

    /// `swift test --show-codecov-path`: prints where coverage data is written, without running tests.
    public func codeCoveragePath() -> Self {
        select(.test(["--show-codecov-path"]))
    }

    /// `swift format lint [--configuration <path>] [--recursive] [--strict] <paths>…`: checks
    /// formatting without modifying sources.
    ///
    /// - Parameters:
    ///   - paths: The files or directories to check; standard input when empty.
    ///   - configuration: A swift-format configuration file, or the JSON configuration itself
    ///     (`--configuration`).
    ///   - recursive: Check the `.swift` files in directories (`--recursive`).
    ///   - strict: Treat every finding as an error (`--strict`).
    public func formatLint(
        paths: [String],
        configuration: String? = nil,
        recursive: Bool = false,
        strict: Bool = false
    ) -> Self {
        var args = ArgumentList(["format", "lint"])
        args.option("--configuration", configuration)
        args.flag("--recursive", recursive)
        args.flag("--strict", strict)
        args.append(contentsOf: paths)
        return select(.standalone(args.arguments))
    }

    /// `swift package describe [--type <type>]`: describes the package. Evaluates `Package.swift`,
    /// which runs repository code.
    ///
    /// - Parameter type: The output format (`--type`); `nil` keeps the tool's default, text.
    public func describePackage(type: SwiftPMDescribeType? = nil) -> Self {
        var args = ArgumentList(["describe"])
        args.option("--type", type?.rawValue)
        return select(.package(args.arguments))
    }

    /// `swift package dump-package`: prints the evaluated manifest as JSON. Evaluates
    /// `Package.swift`, which runs repository code.
    public func dumpPackage() -> Self {
        select(.package(["dump-package"]))
    }

    /// `swift package show-dependencies [--format <format>]`: prints the resolved dependency graph.
    ///
    /// - Parameter format: The output format (`--format`); `nil` keeps the tool's default, text.
    public func showDependencies(format: SwiftPMDependencyFormat? = nil) -> Self {
        var args = ArgumentList(["show-dependencies"])
        args.option("--format", format?.rawValue)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package resolve`: resolves the dependencies and writes `Package.resolved`.
    public func resolve() -> Self {
        select(.package(["resolve"]))
    }

    /// `swift --version`: prints the toolchain version.
    public func version() -> Self {
        select(.standalone(["--version"]))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current
    /// operation; the configured package options are kept for later operations but not rendered
    /// after these arguments, since `swift` subcommands differ in what they take.
    public func custom(_ arguments: [String]) -> Self {
        select(.standalone(arguments))
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `swift` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var args = ArgumentList()
            switch operation {
            case .build(let own):
                args.append("build")
                appendPackageOptions(to: &args, configuration: true)
                args.append(contentsOf: own)
            case .test(let own):
                args.append("test")
                appendPackageOptions(to: &args, configuration: true)
                args.append(contentsOf: own)
            case .package(let own):
                args.append("package")
                appendPackageOptions(to: &args, configuration: false)
                args.append(contentsOf: own)
            case .standalone(let own):
                args.append(contentsOf: own)
            case nil:
                break
            }
            built.arguments = args.arguments
        }.command()
    }

    private func appendPackageOptions(to args: inout ArgumentList, configuration: Bool) {
        args.option("--package-path", packagePathValue)
        args.option("--scratch-path", scratchPathValue)
        if configuration {
            args.option("--configuration", configurationValue?.rawValue)
        }
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension SwiftPM {
    private enum Operation: Sendable {
        /// `swift build` and its own options.
        case build([String])
        /// `swift test` and its own options.
        case test([String])
        /// A `swift package` subcommand and its own options.
        case package([String])
        /// An operation that takes none of the package options.
        case standalone([String])
    }
}
