import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `xcresulttool`, which reads and exports `.xcresult` bundles.
///
/// Uses the Xcode 16+ `get test-results` / `get build-results` grammar. ``legacyObject(path:id:format:)``
/// covers the older object graph, which recent Xcode versions only expose behind `--legacy`. Output is
/// JSON; `compact:` selects compact formatting and is required on every read, so no default decides it silently. The subcommands xcresulttool marks deprecated
/// (`graph`, `formatDescription`, `export object`) are not modelled; reach them with ``custom(_:)``.
///
/// ``schemaVersion(_:)`` persists across operations and pins the JSON schema of every operation that
/// accepts `--schema-version`; ``schema(for:)`` prints that schema instead of reading a bundle.
///
/// Every option value is attached to its option as one `--name=value` argument, and the bundles
/// ``compare(_:baselinePath:categories:)`` reads follow a `--`, so a value that starts with a dash
/// is never read as an option. `merge` reads every argument after its options as a bundle path,
/// including a `--`, so its paths render as they are.
///
/// ```swift
/// let summary = try await XCResultTool(context: shell).testResultsSummary(path: "build/tests.xcresult", compact: true).run()
///
/// let pinned = XCResultTool(context: shell)
///     .schemaVersion("0.5.0")
///     .testResultsTests(path: "build/tests.xcresult", compact: true)
/// ```
public struct XCResultTool: RunnableCommandFamily {
    private var spec: CommandSpec
    private var pinnedSchemaVersion: String?
    private var acceptsSchemaVersion = false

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

    // MARK: - Options

    /// `--schema-version <version>`: the JSON schema version, in `major.minor.patch` form, of the
    /// output; `nil` removes it and xcresulttool uses its default.
    ///
    /// Persists across operations and renders only for the operations that accept it: the
    /// `get test-results` reads, ``buildResults(path:compact:)``, ``log(path:type:compact:)``,
    /// ``contentAvailability(path:compact:)``, ``compare(_:baselinePath:categories:)``,
    /// ``schema(for:)``, and the `attachments`, `evaluations`, and `metrics` exports.
    /// xcresulttool rejects a version it does not know.
    public func schemaVersion(_ version: String?) -> Self {
        modified(self) { $0.pinnedSchemaVersion = version }
    }

    // MARK: - Test results

    /// `get test-results summary --path=<path> [--compact]`: the test report summary.
    public func testResultsSummary(path: String, compact: Bool) -> Self {
        get(["test-results", "summary"], path: path, compact: compact)
    }

    /// `get test-results tests --path=<path> [--compact]`: the test tree with per-test outcomes.
    public func testResultsTests(path: String, compact: Bool) -> Self {
        get(["test-results", "tests"], path: path, compact: compact)
    }

    /// `get test-results test-details --test-id=<id> --path=<path> [--compact]`: one test in detail.
    ///
    /// - Parameters:
    ///   - testID: A test identifier URL or identifier string.
    ///   - path: The `.xcresult` bundle.
    ///   - compact: Pass `--compact` for compact JSON formatting.
    public func testDetails(testID: String, path: String, compact: Bool) -> Self {
        get(["test-results", "test-details"] + equalsOption("--test-id", testID), path: path, compact: compact)
    }

    /// `get test-results activities --test-id=<id> --path=<path> [--compact]`: the activity trees of
    /// every run of one test.
    public func testActivities(testID: String, path: String, compact: Bool) -> Self {
        get(["test-results", "activities"] + equalsOption("--test-id", testID), path: path, compact: compact)
    }

    /// `get test-results insights --path=<path> [--compact]`: the test report insights.
    public func testInsights(path: String, compact: Bool) -> Self {
        get(["test-results", "insights"], path: path, compact: compact)
    }

    /// `get test-results metrics [--test-id=<id>] --path=<path> [--compact]`: performance metrics.
    ///
    /// - Parameters:
    ///   - path: The `.xcresult` bundle.
    ///   - testID: Limits the metrics to one test; `nil` reads every test's.
    ///   - compact: Pass `--compact` for compact JSON formatting.
    public func testMetrics(path: String, testID: String? = nil, compact: Bool) -> Self {
        get(["test-results", "metrics"] + equalsOption("--test-id", testID), path: path, compact: compact)
    }

    // MARK: - Build results and logs

    /// `get build-results --path=<path> [--compact]`: warnings, errors, and analyzer issues.
    public func buildResults(path: String, compact: Bool) -> Self {
        get(["build-results"], path: path, compact: compact)
    }

    /// `get log [--type=<type>] --path=<path> [--compact]`.
    ///
    /// - Parameters:
    ///   - path: The `.xcresult` bundle.
    ///   - type: The log to read; `nil` reads xcresulttool's default, the build log.
    ///   - compact: Pass `--compact` for compact JSON formatting. Required: this wrapper's 0.2.0
    ///     `log(path:type:compact:)` defaulted it to `true`, so a caller that omits it would change output.
    public func log(path: String, type: XCResultLogType? = nil, compact: Bool) -> Self {
        get(["log"] + equalsOption("--type", type?.rawValue), path: path, compact: compact)
    }

    /// `get content-availability --path=<path> [--compact]`: which kinds of data the bundle contains.
    public func contentAvailability(path: String, compact: Bool) -> Self {
        get(["content-availability"], path: path, compact: compact)
    }

    /// `get object --legacy --path=<path> [--id=<id>] [--format=<format>]`: an object of the legacy
    /// object graph.
    ///
    /// - Parameters:
    ///   - path: The `.xcresult` bundle.
    ///   - id: The object to read; `nil` reads the root object.
    ///   - format: The output format; `nil` uses xcresulttool's default, `raw`.
    public func legacyObject(path: String, id: String? = nil, format: XCResultObjectFormat? = nil) -> Self {
        var args = ArgumentList(["get", "object", "--legacy"])
        args.equalsOption("--path", path)
        args.equalsOption("--id", id)
        args.equalsOption("--format", format?.rawValue)
        return operation(args.arguments)
    }

    // MARK: - Export and merge

    /// **Mutating**: `export <content> [content options] --path=<path> --output-path=<outputPath>`:
    /// writes bundle content into a directory.
    ///
    /// - Parameters:
    ///   - content: What to export, with the options that content accepts.
    ///   - path: The `.xcresult` bundle.
    ///   - outputPath: The directory to write the content into.
    public func export(_ content: XCResultExport, path: String, outputPath: String) -> Self {
        var args = ArgumentList(["export"])
        args.append(contentsOf: content.arguments)
        args.equalsOption("--path", path)
        args.equalsOption("--output-path", outputPath)
        return operation(args.arguments, acceptsSchemaVersion: content.acceptsSchemaVersion)
    }

    /// **Mutating**: `merge --output-path=<outputPath> <paths>`: merges two or more result bundles.
    ///
    /// `merge` reads every argument after `--output-path` as a bundle path, one that starts with a
    /// dash included, so the paths render without a `--`, which it would read as a path too.
    ///
    /// - Parameters:
    ///   - paths: The result bundles to merge.
    ///   - outputPath: Where to write the merged bundle.
    public func merge(_ paths: [String], outputPath: String) -> Self {
        operation(["merge"] + equalsOption("--output-path", outputPath) + paths)
    }

    // MARK: - Compare

    /// `compare --baseline-path=<baselinePath> [category flags] -- <paths>`: the differences between
    /// result bundles and a baseline bundle.
    ///
    /// - Parameters:
    ///   - paths: The result bundles to compare against the baseline.
    ///   - baselinePath: The baseline result bundle.
    ///   - categories: Limits the output to these categories, rendered in declaration order; empty
    ///     reports every difference, xcresulttool's default.
    public func compare(_ paths: [String], baselinePath: String, categories: Set<XCResultComparisonCategory> = []) -> Self {
        var args = ArgumentList(["compare"])
        args.equalsOption("--baseline-path", baselinePath)
        args.append(contentsOf: XCResultComparisonCategory.allCases.filter(categories.contains).map(\.rawValue))
        return modified(operation(args.arguments, acceptsSchemaVersion: true)) { $0.spec.passthroughArguments = paths }
    }

    // MARK: - Metadata

    /// `metadata get --path=<path>`: the bundle's metadata.
    public func metadata(path: String) -> Self {
        operation(["metadata", "get"] + equalsOption("--path", path))
    }

    /// **Mutating**: `metadata addExternalLocation --path=<path> --identifier=<identifier> --link=<link>
    /// [--description=<description>]`: records an external location in the bundle's metadata.
    ///
    /// - Parameters:
    ///   - path: The bundle whose metadata is updated.
    ///   - identifier: The external location's identifier.
    ///   - link: The external location's link.
    ///   - description: A description of the external location; `nil` omits it.
    public func addExternalLocation(path: String, identifier: String, link: String, description: String? = nil) -> Self {
        var args = ArgumentList(["metadata", "addExternalLocation"])
        args.equalsOption("--path", path)
        args.equalsOption("--identifier", identifier)
        args.equalsOption("--link", link)
        args.equalsOption("--description", description)
        return operation(args.arguments)
    }

    // MARK: - Schemas and version

    /// `<command> --schema`: prints the JSON Schema of a command's output instead of reading a
    /// bundle. ``schemaVersion(_:)`` selects which schema version is printed.
    public func schema(for command: XCResultSchemaCommand) -> Self {
        operation(command.arguments + ["--schema"], acceptsSchemaVersion: true)
    }

    /// `--version`: prints the xcresulttool and schema versions.
    public func version() -> Self {
        operation(["--version"])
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

    /// Builds the raw `xcresulttool` command. Pure: launches nothing.
    public func command() -> Command {
        guard acceptsSchemaVersion, let pinnedSchemaVersion else { return spec.command() }
        return modified(spec) { $0.arguments += equalsOption("--schema-version", pinnedSchemaVersion) }.command()
    }

    private func get(_ subcommand: [String], path: String, compact: Bool) -> Self {
        var args = ArgumentList(["get"] + subcommand)
        args.equalsOption("--path", path)
        args.flag("--compact", compact)
        return operation(args.arguments, acceptsSchemaVersion: true)
    }

    private func operation(_ values: [String], acceptsSchemaVersion: Bool = false) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.acceptsSchemaVersion = acceptsSchemaVersion
        }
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
///
/// The deprecated `export object --legacy` form is not modelled; reach it with
/// ``XCResultTool/custom(_:)``.
public enum XCResultExport: Sendable, Equatable, Hashable {
    /// `attachments [--test-id=<id>] [--filter=<glob>] [--only-failures]`: test attachments,
    /// optionally for one test, filtered by file name, or only those tied to failures.
    case attachments(testID: String? = nil, filter: String? = nil, onlyFailures: Bool = false)
    /// `diagnostics`: the diagnostics report.
    case diagnostics
    /// `coverage [--version=<version>]`: the test coverage report and archive.
    ///
    /// - Parameter version: The bundle format version, for an incomplete bundle that lacks its
    ///   `Info.plist`; `nil` reads it from the bundle.
    case coverage(version: Int? = nil)
    /// `evaluations [--test-id=<id>] [--only-failures]`: evaluation result attachments.
    case evaluations(testID: String? = nil, onlyFailures: Bool = false)
    /// `metrics [--test-id=<id>]`: CSV files of performance measurements.
    case metrics(testID: String? = nil)

    /// The arguments after `export`.
    public var arguments: [String] {
        var args = ArgumentList()
        switch self {
        case .attachments(let testID, let filter, let onlyFailures):
            args.append("attachments")
            args.equalsOption("--test-id", testID)
            args.equalsOption("--filter", filter)
            args.flag("--only-failures", onlyFailures)
        case .diagnostics:
            args.append("diagnostics")
        case .coverage(let version):
            args.append("coverage")
            args.equalsOption("--version", version)
        case .evaluations(let testID, let onlyFailures):
            args.append("evaluations")
            args.equalsOption("--test-id", testID)
            args.flag("--only-failures", onlyFailures)
        case .metrics(let testID):
            args.append("metrics")
            args.equalsOption("--test-id", testID)
        }
        return args.arguments
    }

    /// Whether this export accepts `--schema-version`.
    var acceptsSchemaVersion: Bool {
        switch self {
        case .attachments, .evaluations, .metrics: true
        case .diagnostics, .coverage: false
        }
    }
}

/// A category of differences `xcresulttool compare` limits its output to.
public enum XCResultComparisonCategory: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--summary`: the differential summary.
    case summary = "--summary"
    /// `--test-failures`: test failures that differ.
    case testFailures = "--test-failures"
    /// `--tests`: tests that differ.
    case tests = "--tests"
    /// `--build-warnings`: build warnings that differ.
    case buildWarnings = "--build-warnings"
    /// `--analyzer-issues`: analyzer issues that differ.
    case analyzerIssues = "--analyzer-issues"
}

/// An `xcresulttool` command whose output format ``XCResultTool/schema(for:)`` prints as JSON
/// Schema.
public enum XCResultSchemaCommand: Sendable, Equatable, Hashable, CaseIterable {
    /// `get test-results summary`.
    case testResultsSummary
    /// `get test-results tests`.
    case testResultsTests
    /// `get test-results test-details`.
    case testDetails
    /// `get test-results activities`.
    case testActivities
    /// `get test-results insights`.
    case testInsights
    /// `get test-results metrics`.
    case testMetrics
    /// `get build-results`.
    case buildResults
    /// `get log`.
    case log
    /// `get content-availability`.
    case contentAvailability
    /// `export attachments`: the `manifest.json` it writes.
    case exportAttachments
    /// `export evaluations`: the `manifest.json` it writes.
    case exportEvaluations
    /// `export metrics`: the `manifest.json` it writes.
    case exportMetrics
    /// `compare`.
    case compare

    /// The command's arguments, before `--schema`.
    public var arguments: [String] {
        switch self {
        case .testResultsSummary: ["get", "test-results", "summary"]
        case .testResultsTests: ["get", "test-results", "tests"]
        case .testDetails: ["get", "test-results", "test-details"]
        case .testActivities: ["get", "test-results", "activities"]
        case .testInsights: ["get", "test-results", "insights"]
        case .testMetrics: ["get", "test-results", "metrics"]
        case .buildResults: ["get", "build-results"]
        case .log: ["get", "log"]
        case .contentAvailability: ["get", "content-availability"]
        case .exportAttachments: ["export", "attachments"]
        case .exportEvaluations: ["export", "evaluations"]
        case .exportMetrics: ["export", "metrics"]
        case .compare: ["compare"]
        }
    }
}
