import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `xcresulttool`, which reads and exports `.xcresult` bundles.
///
/// Uses the Xcode 16+ `get test-results` / `get build-results` grammar. ``legacyObject(path:id:format:)``
/// covers the older object graph, which recent Xcode versions only expose behind `--legacy`. Output is
/// JSON; `compact:` selects compact formatting.
///
/// ```swift
/// let summary = try await XCResultTool(context: shell).testResultsSummary(path: "build/tests.xcresult").run()
/// ```
public struct XCResultTool: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xcresulttool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `xcresulttool` is started; by default `xcrun xcresulttool`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "xcresulttool"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcresulttool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcresulttool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Test results

    /// `get test-results summary --path <path> [--compact]`: the test report summary.
    public func testResultsSummary(path: String, compact: Bool = false) -> Self {
        get(["test-results", "summary"], path: path, compact: compact)
    }

    /// `get test-results tests --path <path> [--compact]`: the test tree with per-test outcomes.
    public func testResultsTests(path: String, compact: Bool = false) -> Self {
        get(["test-results", "tests"], path: path, compact: compact)
    }

    /// `get test-results test-details --test-id <id> --path <path> [--compact]`: one test in detail.
    ///
    /// - Parameters:
    ///   - testID: A test identifier URL or identifier string.
    ///   - path: The `.xcresult` bundle.
    ///   - compact: Pass `--compact` for compact JSON formatting.
    public func testDetails(testID: String, path: String, compact: Bool = false) -> Self {
        get(["test-results", "test-details", "--test-id", testID], path: path, compact: compact)
    }

    /// `get test-results activities --test-id <id> --path <path> [--compact]`: the activity trees of
    /// every run of one test.
    public func testActivities(testID: String, path: String, compact: Bool = false) -> Self {
        get(["test-results", "activities", "--test-id", testID], path: path, compact: compact)
    }

    /// `get test-results insights --path <path> [--compact]`: the test report insights.
    public func testInsights(path: String, compact: Bool = false) -> Self {
        get(["test-results", "insights"], path: path, compact: compact)
    }

    /// `get test-results metrics [--test-id <id>] --path <path> [--compact]`: performance metrics.
    ///
    /// - Parameters:
    ///   - path: The `.xcresult` bundle.
    ///   - testID: Limits the metrics to one test; `nil` reads every test's.
    ///   - compact: Pass `--compact` for compact JSON formatting.
    public func testMetrics(path: String, testID: String? = nil, compact: Bool = false) -> Self {
        get(["test-results", "metrics"] + option("--test-id", testID), path: path, compact: compact)
    }

    // MARK: - Build results and logs

    /// `get build-results --path <path> [--compact]`: warnings, errors, and analyzer issues.
    public func buildResults(path: String, compact: Bool = false) -> Self {
        get(["build-results"], path: path, compact: compact)
    }

    /// `get log [--type <type>] --path <path> [--compact]`.
    ///
    /// - Parameters:
    ///   - path: The `.xcresult` bundle.
    ///   - type: The log to read; `nil` reads xcresulttool's default, the build log.
    ///   - compact: Pass `--compact` for compact JSON formatting.
    public func log(path: String, type: XCResultLogType? = nil, compact: Bool = false) -> Self {
        get(["log"] + option("--type", type?.rawValue), path: path, compact: compact)
    }

    /// `get content-availability --path <path> [--compact]`: which kinds of data the bundle contains.
    public func contentAvailability(path: String, compact: Bool = false) -> Self {
        get(["content-availability"], path: path, compact: compact)
    }

    /// `get object --legacy --path <path> [--id <id>] [--format <format>]`: an object of the legacy
    /// object graph.
    ///
    /// - Parameters:
    ///   - path: The `.xcresult` bundle.
    ///   - id: The object to read; `nil` reads the root object.
    ///   - format: The output format; `nil` uses xcresulttool's default, `raw`.
    public func legacyObject(path: String, id: String? = nil, format: XCResultObjectFormat? = nil) -> Self {
        var args = ArgumentList(["get", "object", "--legacy", "--path", path])
        args.option("--id", id)
        args.option("--format", format?.rawValue)
        return operation(args.arguments)
    }

    // MARK: - Export and merge

    /// **Mutating**: `export <content> [content options] --path <path> --output-path <outputPath>`:
    /// writes bundle content into a directory.
    public func export(_ content: XCResultExport, path: String, outputPath: String) -> Self {
        operation(["export"] + content.arguments + ["--path", path, "--output-path", outputPath])
    }

    /// **Mutating**: `merge --output-path <outputPath> <paths>`: merges two or more result bundles.
    public func merge(_ paths: [String], outputPath: String) -> Self {
        operation(["merge", "--output-path", outputPath] + paths)
    }

    /// `version`.
    public func version() -> Self {
        operation(["version"])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model (`--schema-version`). Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcresulttool` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func get(_ subcommand: [String], path: String, compact: Bool) -> Self {
        var args = ArgumentList(["get"] + subcommand)
        args.append(contentsOf: ["--path", path])
        args.flag("--compact", compact)
        return operation(args.arguments)
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// A log `xcresulttool get log --type` reads.
public enum XCResultLogType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `build`: the build log (xcresulttool's default).
    case build
    /// `action`: the log of the Run or Test scheme action.
    case action
    /// `console`: the console output.
    case console
}

/// An output format of `xcresulttool get object --format`.
public enum XCResultObjectFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `json`.
    case json
    /// `raw` (xcresulttool's default).
    case raw
}

/// What `xcresulttool export` writes, with the options that content accepts.
public enum XCResultExport: Sendable, Equatable, Hashable {
    /// `attachments [--test-id <id>] [--filter <glob>] [--only-failures]`: test attachments,
    /// optionally for one test, filtered by file name, or only those tied to failures.
    case attachments(testID: String? = nil, filter: String? = nil, onlyFailures: Bool = false)
    /// `diagnostics`: the diagnostics report.
    case diagnostics
    /// `coverage`: the test coverage report and archive.
    case coverage
    /// `evaluations [--test-id <id>] [--only-failures]`: evaluation result attachments.
    case evaluations(testID: String? = nil, onlyFailures: Bool = false)
    /// `metrics [--test-id <id>]`: CSV files of performance measurements.
    case metrics(testID: String? = nil)

    /// The arguments after `export`.
    public var arguments: [String] {
        var args = ArgumentList()
        switch self {
        case .attachments(let testID, let filter, let onlyFailures):
            args.append("attachments")
            args.option("--test-id", testID)
            args.option("--filter", filter)
            args.flag("--only-failures", onlyFailures)
        case .diagnostics:
            args.append("diagnostics")
        case .coverage:
            args.append("coverage")
        case .evaluations(let testID, let onlyFailures):
            args.append("evaluations")
            args.option("--test-id", testID)
            args.flag("--only-failures", onlyFailures)
        case .metrics(let testID):
            args.append("metrics")
            args.option("--test-id", testID)
        }
        return args.arguments
    }
}
