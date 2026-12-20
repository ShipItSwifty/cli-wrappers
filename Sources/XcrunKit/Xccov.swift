import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `xccov`, which reads, compares, and merges Xcode code coverage data.
///
/// The paths an operation reads follow a `--`, after its options and ``trailingArguments(_:)``, so
/// a path that starts with a dash is never read as an option. An option value stays a separate
/// argument (`--file-list`, `--file <path>`), which xccov reads as the value even when it starts
/// with a dash; it rejects the `--name=value` form.
///
/// ```swift
/// let report = try await Xccov(context: shell).viewReport(.resultBundle("build/tests.xcresult"), json: true).run()
///
/// let merged = Xccov(context: shell).viewReport(.file("merged.xccovreport"), scope: .onlyTargets)
/// ```
public struct Xccov: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xccov` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `xccov` is started; by default `xcrun xccov`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "xccov"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xccov` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xccov` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `xccov view [--report] [scope] [--json] -- <path>`: line coverage per target, file, and function.
    ///
    /// - Parameters:
    ///   - source: An `.xcresult` bundle, which renders `--report` so xccov reads the report inside
    ///     it, or a standalone `.xccovreport`, such as ``merge(_:outReport:outArchive:)`` writes.
    ///   - scope: Narrows the report to targets, one target's files, or one file's functions.
    ///   - json: Pass `--json` for machine-readable output.
    public func viewReport(_ source: XccovSource, scope: XccovReportScope? = nil, json: Bool = false) -> Self {
        var args = ArgumentList(["view"])
        args.flag("--report", source.isResultBundle)
        args.append(contentsOf: scope?.arguments ?? [])
        args.flag("--json", json)
        return operation(args.arguments, paths: [source.path])
    }

    /// `xccov view [--archive] [--file-list | --file <path>] [--json] [--debugDescription] -- <path>`:
    /// raw execution counts.
    ///
    /// - Parameters:
    ///   - source: An `.xcresult` bundle, which renders `--archive` so xccov reads the archive inside
    ///     it, or a standalone `.xccovarchive`, such as ``merge(_:outReport:outArchive:)`` writes.
    ///   - scope: Lists the files with coverage data, or reads one file's counts.
    ///   - json: Pass `--json` for machine-readable output.
    ///   - debugDescription: Pass `--debugDescription` to dump a debug description of the archive.
    public func viewArchive(
        _ source: XccovSource,
        scope: XccovArchiveScope? = nil,
        json: Bool = false,
        debugDescription: Bool = false
    ) -> Self {
        var args = ArgumentList(["view"])
        args.flag("--archive", source.isResultBundle)
        args.append(contentsOf: scope?.arguments ?? [])
        args.flag("--json", json)
        args.flag("--debugDescription", debugDescription)
        return operation(args.arguments, paths: [source.path])
    }

    /// `xccov diff --json [--path-equivalence <from,to>] -- <before> <after>`: compares two coverage
    /// reports (`.xccovreport`) or two `.xcresult` bundles.
    ///
    /// Always renders `--json`: `diff` has no other output format and exits with `Must supply the
    /// --json option` without it.
    ///
    /// - Parameters:
    ///   - before: The baseline coverage report or `.xcresult` bundle.
    ///   - after: The coverage report or `.xcresult` bundle to compare with `before`.
    ///   - pathEquivalence: Maps source paths in `before` onto `after`, as `from,to`.
    public func diff(before: String, after: String, pathEquivalence: String? = nil) -> Self {
        var args = ArgumentList(["diff", "--json"])
        args.option("--path-equivalence", pathEquivalence)
        return operation(args.arguments, paths: [before, after])
    }

    /// **Mutating**: `xccov merge [--outReport <path>] [--outArchive <path>] -- <paths>`: merges coverage
    /// reports and archives.
    ///
    /// Writes `merged.xccovreport` and `merged.xccovarchive` into the working directory when the
    /// output paths are `nil`.
    ///
    /// - Parameters:
    ///   - paths: Alternating reports and archives, in the order `xccov merge` expects.
    ///   - outReport: Where to write the merged report (`--outReport`).
    ///   - outArchive: Where to write the merged archive (`--outArchive`).
    public func merge(_ paths: [String], outReport: String? = nil, outArchive: String? = nil) -> Self {
        var args = ArgumentList(["merge"])
        args.option("--outReport", outReport)
        args.option("--outArchive", outArchive)
        return operation(args.arguments, paths: paths)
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

    /// Builds the raw `xccov` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String], paths: [String] = []) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.spec.passthroughArguments = paths
        }
    }
}

/// The coverage data `xccov view` reads.
public enum XccovSource: Sendable, Equatable, Hashable {
    /// An `.xcresult` bundle. `xccov view` needs `--report` or `--archive` to pick the data inside it,
    /// so ``Xccov/viewReport(_:scope:json:)`` and ``Xccov/viewArchive(_:scope:json:debugDescription:)``
    /// render that flag.
    case resultBundle(String)
    /// A standalone `.xccovreport` or `.xccovarchive`, viewed without `--report` or `--archive`.
    case file(String)

    /// The path xccov reads.
    public var path: String {
        switch self {
        case .resultBundle(let path), .file(let path): path
        }
    }

    var isResultBundle: Bool {
        if case .resultBundle = self { return true }
        return false
    }
}

/// What `xccov view --report` narrows its output to.
public enum XccovReportScope: Sendable, Equatable, Hashable {
    /// `--only-targets`.
    case onlyTargets
    /// `--files-for-target <name>`.
    case filesForTarget(String)
    /// `--functions-for-file <name or path>`.
    case functionsForFile(String)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .onlyTargets: ["--only-targets"]
        case .filesForTarget(let name): ["--files-for-target", name]
        case .functionsForFile(let file): ["--functions-for-file", file]
        }
    }
}

/// What `xccov view --archive` reads.
public enum XccovArchiveScope: Sendable, Equatable, Hashable {
    /// `--file-list`: the files the archive has coverage data for.
    case fileList
    /// `--file <path>`: the line and subrange execution counts of one file, by the path it had when
    /// the archive was created.
    case file(String)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .fileList: ["--file-list"]
        case .file(let path): ["--file", path]
        }
    }
}
