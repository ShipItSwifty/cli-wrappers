import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `llvm-profdata`, which merges and inspects profile data, such as the
/// `.profraw` files an instrumented test run writes.
///
/// `merge` produces the `.profdata` file that `LLVMCov` in `LLVMCovKit` reads. `llvm-profdata` has
/// no global options, so selecting an operation replaces everything but the launcher and the
/// shared configuration. The input files of `merge` and `show` render last, after a `--`, so a
/// path that starts with `-` stays a path.
///
/// ```swift
/// let merge = LLVMProfdata(context: shell)
///     .merge(["default.profraw"], output: "coverage.profdata", options: [.sparse])
/// ```
public struct LLVMProfdata: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `llvm-profdata` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `llvm-profdata` is started; by default `xcrun llvm-profdata`. Use
    ///     `.direct(path:)` on a host without `xcrun`, such as Linux, where swift.org toolchains
    ///     ship `llvm-profdata`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "llvm-profdata"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `llvm-profdata` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `llvm-profdata` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `llvm-profdata merge <options> --output=<output> -- <input>…`: merges several profiles into
    /// one.
    ///
    /// - Parameters:
    ///   - inputs: The profiles to merge (`.profraw` or `.profdata`).
    ///   - output: The merged profile to write.
    ///   - options: Modifiers such as the profile kind, the output encoding, or weighted inputs,
    ///     rendered in the given order.
    public func merge(_ inputs: [String], output: String, options: [LLVMProfdataMergeOption] = []) -> Self {
        var values = ArgumentList(["merge"])
        for option in options {
            values.append(contentsOf: option.arguments)
        }
        values.equalsOption("--output", output)
        return operation(values.arguments, inputs: inputs)
    }

    /// `llvm-profdata show <options> -- <path>`: displays the profiles in a profile data file.
    ///
    /// - Parameters:
    ///   - path: The profile data file to show.
    ///   - options: What to show and how, rendered in the given order.
    public func show(_ path: String, options: [LLVMProfdataShowOption] = []) -> Self {
        var values = ArgumentList(["show"])
        for option in options {
            values.append(contentsOf: option.arguments)
        }
        return operation(values.arguments, inputs: [path])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model, such as `overlap` or `order`. `arguments`
    /// replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own options and before the `--`
    /// that precedes its input files, replacing earlier ones, for a flag this wrapper does not
    /// model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `llvm-profdata` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String], inputs: [String] = []) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.spec.passthroughArguments = inputs
        }
    }
}
