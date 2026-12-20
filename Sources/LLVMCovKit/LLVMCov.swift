import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `llvm-cov`, which reports source-based code coverage from an instrumented
/// binary and its `.profdata`.
///
/// Configure ``LLVMCovOption`` values with ``option(_:)`` or ``options(_:)`` and select
/// ``report(binary:profile:sources:showFunctions:)``,
/// ``show(binary:profile:sources:format:outputDir:options:)``, or
/// ``export(binary:profile:sources:format:summaryOnly:skipBranches:skipExpansions:skipFunctions:unifyInstantiations:)``.
/// Options stay configured when another of those subcommands is selected, in either call order,
/// and render after the subcommand's own flags. ``gcov(_:options:)``, ``version()``, and
/// ``custom(_:)`` take none of them.
///
/// The binary and source paths of `report`, `show`, and `export`, and the source files of `gcov`,
/// render last, after a `--`, so a path that starts with `-` stays a path.
///
/// ```swift
/// let lcov = try await LLVMCov(context: shell)
///     .options([.ignoreFilenameRegex("Tests/"), .pathEquivalence(from: "/ci/src", to: "/src")])
///     .export(binary: "App", profile: .instrProfile("default.profdata"), format: .lcov)
///     .run()
/// ```
public struct LLVMCov: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var options: [LLVMCovOption] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `llvm-cov` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `llvm-cov` is started; by default `xcrun llvm-cov`. Use
    ///     `.direct(path:)` on a host without `xcrun`, such as Linux.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "llvm-cov"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `llvm-cov` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `llvm-cov` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Appends an option shared by `report`, `show`, and `export`. Options render in the order they
    /// were added; an option added twice renders twice, as repeatable options such as `-object=`
    /// and `-ignore-filename-regex=` need.
    public func option(_ option: LLVMCovOption) -> Self {
        modified(self) { $0.options.append(option) }
    }

    /// Appends several options shared by `report`, `show`, and `export`, in order.
    public func options(_ values: [LLVMCovOption]) -> Self {
        modified(self) { $0.options += values }
    }

    // MARK: - Operations

    /// `llvm-cov report <profile> [-show-functions] [<options>] -- <binary> [<sources>…]`: a
    /// coverage summary per file.
    ///
    /// `report` writes text only: it rejects `-format=html` and `-format=lcov`.
    ///
    /// - Parameters:
    ///   - binary: The instrumented executable or object file.
    ///   - profile: The profile to read: a `.profdata` file, or none at all.
    ///   - sources: Source files or directories to limit the report to; every file when empty.
    ///   - showFunctions: Pass `-show-functions` to summarize each function instead of each file.
    ///     `llvm-cov` requires `sources` with it.
    public func report(
        binary: String,
        profile: LLVMCovProfile,
        sources: [String] = [],
        showFunctions: Bool = false
    ) -> Self {
        var flags = ArgumentList(profile.arguments)
        flags.flag("-show-functions", showFunctions)
        return coverage("report", flags: flags.arguments, binary: binary, sources: sources)
    }

    /// `llvm-cov show <profile> [-format=<format>] [-output-dir=<path>] [<view options>]
    /// [<options>] -- <binary> [<sources>…]`: annotated source with line coverage.
    ///
    /// - Parameters:
    ///   - binary: The instrumented executable or object file.
    ///   - profile: The profile to read: a `.profdata` file, or none at all.
    ///   - sources: Source files or directories to show; every file when empty.
    ///   - format: The output format; `nil` uses llvm-cov's default, `text`.
    ///   - outputDir: The directory to write one file per source file and an index to
    ///     (`-output-dir=`); standard output when `nil`.
    ///   - options: View options for this call, rendered in order.
    public func show(
        binary: String,
        profile: LLVMCovProfile,
        sources: [String] = [],
        format: LLVMCovShowFormat? = nil,
        outputDir: String? = nil,
        options: [LLVMCovShowOption] = []
    ) -> Self {
        var flags = ArgumentList(profile.arguments)
        flags.equalsOption("-format", format?.rawValue)
        flags.equalsOption("-output-dir", outputDir)
        flags.append(contentsOf: options.flatMap(\.arguments))
        return coverage("show", flags: flags.arguments, binary: binary, sources: sources)
    }

    /// `llvm-cov export <profile> [-format=<format>] [-summary-only] [-skip-…]
    /// [-unify-instantiations] [<options>] -- <binary> [<sources>…]`: coverage data in a
    /// structured format.
    ///
    /// - Parameters:
    ///   - binary: The instrumented executable or object file.
    ///   - profile: The profile to read: a `.profdata` file, or none at all.
    ///   - sources: Source files or directories to export; every file when empty.
    ///   - format: The output format; `nil` uses llvm-cov's default, JSON (`text`).
    ///   - summaryOnly: Pass `-summary-only` to export only each file's summary.
    ///   - skipBranches: Pass `-skip-branches` to leave branch data out of an lcov tracefile.
    ///   - skipExpansions: Pass `-skip-expansions` to leave expanded source regions out.
    ///   - skipFunctions: Pass `-skip-functions` to leave per-function data out.
    ///   - unifyInstantiations: Pass `-unify-instantiations` to merge the coverage of every
    ///     instantiation of a function.
    public func export(
        binary: String,
        profile: LLVMCovProfile,
        sources: [String] = [],
        format: LLVMCovExportFormat? = nil,
        summaryOnly: Bool = false,
        skipBranches: Bool = false,
        skipExpansions: Bool = false,
        skipFunctions: Bool = false,
        unifyInstantiations: Bool = false
    ) -> Self {
        var flags = ArgumentList(profile.arguments)
        flags.equalsOption("-format", format?.rawValue)
        flags.flag("-summary-only", summaryOnly)
        flags.flag("-skip-branches", skipBranches)
        flags.flag("-skip-expansions", skipExpansions)
        flags.flag("-skip-functions", skipFunctions)
        flags.flag("-unify-instantiations", unifyInstantiations)
        return coverage("export", flags: flags.arguments, binary: binary, sources: sources)
    }

    /// `llvm-cov gcov [<options>] -- <sources>…`: gcov-style coverage from the `.gcno` and `.gcda`
    /// files of a `--coverage` build. Takes none of the configured ``LLVMCovOption`` values.
    ///
    /// - Parameters:
    ///   - paths: The source files to report on.
    ///   - options: `gcov` options for this call, rendered in order.
    public func gcov(_ paths: [String], options: [LLVMCovGcovOption] = []) -> Self {
        var args = ArgumentList(["gcov"])
        args.append(contentsOf: options.flatMap(\.arguments))
        return select(.plain(args.arguments, positionals: paths))
    }

    /// `llvm-cov --version`: prints the LLVM version `llvm-cov` belongs to. Takes none of the
    /// configured ``LLVMCovOption`` values.
    public func version() -> Self {
        select(.plain(["--version"], positionals: []))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the configured ``LLVMCovOption`` values are kept but not rendered for it.
    public func custom(_ arguments: [String]) -> Self {
        select(.plain(arguments, positionals: []))
    }

    /// Sets raw arguments placed after the selected operation's own flags and options and before
    /// the `--` that precedes its paths, replacing earlier ones, for a flag this wrapper does not
    /// model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `llvm-cov` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var args = ArgumentList()
            switch operation {
            case .coverage(let subcommand, let flags, let positionals):
                args.append(subcommand)
                args.append(contentsOf: flags)
                args.append(contentsOf: options.flatMap(\.arguments))
                built.passthroughArguments = positionals
            case .plain(let arguments, let positionals):
                args.append(contentsOf: arguments)
                built.passthroughArguments = positionals
            case nil:
                break
            }
            built.arguments = args.arguments
        }.command()
    }

    private func coverage(_ subcommand: String, flags: [String], binary: String, sources: [String]) -> Self {
        select(.coverage(subcommand: subcommand, flags: flags, positionals: [binary] + sources))
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension LLVMCov {
    private enum Operation: Sendable {
        /// `report`, `show`, or `export`: its own flags, then the configured options, then `--`
        /// and the binary and sources.
        case coverage(subcommand: String, flags: [String], positionals: [String])
        /// An operation that takes none of the configured options, with `--` before its
        /// positionals when it has any.
        case plain([String], positionals: [String])
    }
}

/// The profile `llvm-cov report`, `show`, and `export` read. `llvm-cov` requires exactly one of
/// `-instr-profile` and `-empty-profile`.
public enum LLVMCovProfile: Sendable, Equatable, Hashable {
    /// `-instr-profile=<path>`: the `.profdata` file an instrumented run produced, after
    /// `llvm-profdata merge`.
    case instrProfile(String)
    /// `-empty-profile`: no profile, so every region reads as not executed; a baseline for code no
    /// test ran.
    case emptyProfile

    /// The arguments this profile renders.
    public var arguments: [String] {
        switch self {
        case .instrProfile(let path):
            return ["-instr-profile=\(path)"]
        case .emptyProfile:
            return ["-empty-profile"]
        }
    }
}

/// An output format of `llvm-cov export -format`. `export` rejects `html`, which only `show`
/// writes.
public enum LLVMCovExportFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text`: JSON (llvm-cov's default).
    case text
    /// `lcov`: an lcov tracefile.
    case lcov
}
