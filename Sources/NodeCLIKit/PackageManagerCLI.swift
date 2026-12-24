import Foundation
import SwiftyShell
internal import WrapperSupport

/// A JavaScript package manager for ``PackageManagerCLI``. The raw value is the executable's name.
public enum NodePackageManager: String, Sendable, Equatable, Hashable, CaseIterable {
    /// npm.
    case npm
    /// Yarn, both Yarn 1 and Yarn 2 and later.
    case yarn
    /// pnpm 7 or later.
    case pnpm
    /// Bun.
    case bun
}

/// A typed wrapper for the package manager of a JavaScript project: npm, Yarn, pnpm, or Bun.
///
/// The managers share an `install` and a `run` command and differ in how they spell a frozen install
/// and in how arguments reach a script, so one family covers the four. They find the project from the
/// working directory; set it with `workingDirectory(_:)`.
///
/// ```swift
/// let project = PackageManagerCLI(context: shell, manager: .pnpm).workingDirectory("/work/app")
/// let install = try await project.install(frozenLockfile: true).run()
/// let options: [JestOption] = [.json, .outputFile("build/jest.json")]
/// let tests = try await project.runScript("test", arguments: options.flatMap(\.arguments)).run()
/// ```
public struct PackageManagerCLI: RunnableCommandFamily {
    private var spec: CommandSpec
    private let manager: NodePackageManager

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a package manager command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - manager: The package manager, run by name from `PATH`; `executable(_:)` overrides the path.
    public init(context: ShellContext = ShellContext(), manager: NodePackageManager) {
        self.spec = CommandSpec(executable: manager.rawValue, context: context)
        self.manager = manager
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `<manager> --version`.
    public func version() -> Self {
        operation(["--version"])
    }

    /// **Mutating**: `<manager> install`: installs the project's dependencies. Runs their install
    /// scripts when the manager allows it.
    ///
    /// - Parameter frozenLockfile: Install what the lockfile lists and fail when it does not match
    ///   `package.json`, for CI: `npm ci`, and `install --frozen-lockfile` for the others. Yarn 2 and
    ///   later accept that flag as a deprecated alias of `--immutable`.
    public func install(frozenLockfile: Bool = false) -> Self {
        guard frozenLockfile else { return operation(["install"]) }
        return operation(manager == .npm ? ["ci"] : ["install", "--frozen-lockfile"])
    }

    /// `<manager> run <script> [--] [<arguments>…]`: runs a script of the project's `package.json`.
    ///
    /// Named `runScript` because `run()` executes the command. npm reads options after the script's
    /// name as its own unless `--` comes first, so `--` is rendered for npm only. The others forward
    /// everything after the name, and pnpm would forward the `--` too: Jest, for example, then reads
    /// the options after it as test paths.
    ///
    /// - Parameters:
    ///   - name: The script's name.
    ///   - arguments: Arguments for the script itself.
    public func runScript(_ name: String, arguments: [String] = []) -> Self {
        let separator = manager == .npm && !arguments.isEmpty ? ["--"] : []
        return operation(["run", name] + separator + arguments)
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
