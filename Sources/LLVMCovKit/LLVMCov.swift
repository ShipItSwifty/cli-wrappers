import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `llvm-cov`, which reports source-based code coverage from an instrumented
/// binary and its `.profdata`.
///
/// ```swift
/// let lcov = try await LLVMCov(context: shell)
///     .export(binary: "App", instrumentProfile: "default.profdata", format: .lcov)
///     .run()
/// ```
public struct LLVMCov: RunnableCommandFamily {
    private var spec: CommandSpec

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

    // MARK: - Operations

    /// `llvm-cov report [-instr-profile=<path>] <binary>`: a coverage summary per file.
    ///
    /// - Parameters:
    ///   - binary: The instrumented executable or object file.
    ///   - instrumentProfile: The `.profdata` file from an instrumented run.
    public func report(binary: String, instrumentProfile: String? = nil) -> Self {
        operation(["report"] + equalsOption("-instr-profile", instrumentProfile) + [binary])
    }

    /// `llvm-cov show [-instr-profile=<path>] <binary>`: annotated source with line coverage.
    ///
    /// - Parameters:
    ///   - binary: The instrumented executable or object file.
    ///   - instrumentProfile: The `.profdata` file from an instrumented run.
    public func show(binary: String, instrumentProfile: String? = nil) -> Self {
        operation(["show"] + equalsOption("-instr-profile", instrumentProfile) + [binary])
    }

    /// `llvm-cov export [-instr-profile=<path>] [-format=<format>] [-summary-only] <binary>`: coverage
    /// data in a structured format.
    ///
    /// - Parameters:
    ///   - binary: The instrumented executable or object file.
    ///   - instrumentProfile: The `.profdata` file from an instrumented run.
    ///   - format: The output format; `nil` uses llvm-cov's default, JSON (`text`).
    ///   - summaryOnly: Pass `-summary-only` to export only each file's summary.
    public func export(
        binary: String,
        instrumentProfile: String? = nil,
        format: LLVMCovExportFormat? = nil,
        summaryOnly: Bool = false
    ) -> Self {
        var args = ArgumentList(["export"])
        args.equalsOption("-instr-profile", instrumentProfile)
        args.equalsOption("-format", format?.rawValue)
        args.flag("-summary-only", summaryOnly)
        args.append(binary)
        return operation(args.arguments)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model (`-sources`, `-ignore-filename-regex=`). Selecting another
    /// operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `llvm-cov` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// An output format of `llvm-cov export -format`.
public enum LLVMCovExportFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text`: JSON (llvm-cov's default).
    case text
    /// `lcov`: an lcov tracefile.
    case lcov
}
