import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for CocoaPods' `pod`, which installs the pods an iOS host project depends on
/// before `xcodebuild` builds the generated workspace.
///
/// The options (``projectDirectory(_:)``, ``verbose(_:)``, ``noANSI(_:)``) stay configured when
/// another subcommand is selected, in either call order, and render only for the subcommands that
/// take them.
///
/// ```swift
/// let output = try await Pod(context: shell, bundlerPath: "bundle")
///     .projectDirectory("ios")
///     .install(deployment: true)
///     .run()
/// ```
public struct Pod: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var projectDirectoryPath: String?
    private var isVerbose = false
    private var disablesANSI = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `pod` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The `pod` executable, resolved through `PATH` when it has no slash.
    ///   - bundlerPath: Run `pod` through Bundler as `<bundlerPath> exec <executablePath>`, so the
    ///     version locked in the project's `Gemfile.lock` is used. `nil` runs `pod` directly.
    public init(context: ShellContext = ShellContext(), executablePath: String = "pod", bundlerPath: String? = nil) {
        if let bundlerPath {
            self.spec = CommandSpec(executable: bundlerPath, prefix: ["exec", executablePath], context: context)
        } else {
            self.spec = CommandSpec(executable: executablePath, context: context)
        }
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `pod` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `pod` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--project-directory=<path>`: the directory holding the `Podfile`; `nil` removes it.
    /// Rendered for ``install(repoUpdate:deployment:cleanInstall:)``, ``update(_:repoUpdate:)``,
    /// ``outdated()``, and ``deintegrate()``.
    public func projectDirectory(_ path: String?) -> Self {
        modified(self) { $0.projectDirectoryPath = path }
    }

    /// `--verbose`: show more debugging information. Rendered for every subcommand.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    /// `--no-ansi`: show output without ANSI codes. Rendered for every subcommand.
    public func noANSI(_ enabled: Bool = true) -> Self {
        modified(self) { $0.disablesANSI = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `pod install [--repo-update] [--deployment] [--clean-install]`: installs the
    /// pods locked in `Podfile.lock`.
    ///
    /// - Parameters:
    ///   - repoUpdate: Update the spec repos first (`--repo-update`).
    ///   - deployment: Refuse to change `Podfile.lock` (`--deployment`).
    ///   - cleanInstall: Ignore the cache and reinstall every pod (`--clean-install`).
    public func install(repoUpdate: Bool = false, deployment: Bool = false, cleanInstall: Bool = false) -> Self {
        var args = ArgumentList(["install"])
        args.flag("--repo-update", repoUpdate)
        args.flag("--deployment", deployment)
        args.flag("--clean-install", cleanInstall)
        return select(Operation(arguments: args.arguments, takesProjectDirectory: true))
    }

    /// **Mutating**: `pod update [<pods>…] [--no-repo-update]`: updates pods to their latest allowed
    /// versions.
    ///
    /// - Parameters:
    ///   - pods: The pods to update; every pod when empty.
    ///   - repoUpdate: Update the spec repos first, the tool's default; `false` passes
    ///     `--no-repo-update`.
    public func update(_ pods: [String] = [], repoUpdate: Bool = true) -> Self {
        var args = ArgumentList(["update"])
        args.append(contentsOf: pods)
        args.flag("--no-repo-update", !repoUpdate)
        return select(Operation(arguments: args.arguments, takesProjectDirectory: true))
    }

    /// **Mutating**: `pod repo update`: updates every spec repo.
    public func repoUpdate() -> Self {
        select(Operation(arguments: ["repo", "update"], takesProjectDirectory: false))
    }

    /// **Mutating**: `pod deintegrate`: removes CocoaPods from the Xcode project.
    public func deintegrate() -> Self {
        select(Operation(arguments: ["deintegrate"], takesProjectDirectory: true))
    }

    /// `pod outdated`: lists pods that have newer versions.
    public func outdated() -> Self {
        select(Operation(arguments: ["outdated"], takesProjectDirectory: true))
    }

    /// `pod --version`: prints the installed CocoaPods version.
    public func version() -> Self {
        select(Operation(arguments: ["--version"], takesProjectDirectory: false))
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; of the configured options only ``verbose(_:)`` and ``noANSI(_:)`` render after
    /// them.
    public func custom(_ arguments: [String]) -> Self {
        select(Operation(arguments: arguments, takesProjectDirectory: false))
    }

    /// Sets raw arguments placed after the subcommand and its options, replacing earlier ones, for
    /// a flag this wrapper does not model. Selecting another subcommand drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `pod` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var args = ArgumentList(operation?.arguments ?? [])
            if operation?.takesProjectDirectory == true {
                args.equalsOption("--project-directory", projectDirectoryPath)
            }
            args.flag("--verbose", isVerbose)
            args.flag("--no-ansi", disablesANSI)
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

extension Pod {
    private struct Operation: Sendable {
        /// The subcommand, its own options, and its positionals.
        let arguments: [String]
        /// Whether the subcommand accepts `--project-directory`.
        let takesProjectDirectory: Bool
    }
}
