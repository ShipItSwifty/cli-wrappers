import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `stapler`, which attaches a notarization ticket to a disk image, a signed
/// app bundle, or a signed flat installer package, and checks one that is already attached.
///
/// ``quiet(_:)`` and ``verbose(_:)`` are configuration: they stay in place when another operation
/// is selected and render after the subcommand, before the path, as `stapler` expects. The path
/// follows a `--`, so one that starts with a dash stays a path. Both operations need internet
/// access: `stapler` fetches the latest ticket from Apple's ticketing service.
///
/// ```swift
/// let output = try await Stapler(context: shell).staple("build/ExampleApp.dmg").run()
/// ```
public struct Stapler: RunnableCommandFamily {
    private var spec: CommandSpec
    private var quietEnabled = false
    private var verboseEnabled = false
    /// The file the operation acts on, rendered last.
    private var path: String?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `stapler` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `stapler` is started; by default `xcrun stapler`. `.direct(path:)` runs the
    ///     executable that `xcrun --find stapler` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "stapler"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `stapler` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `stapler` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `-q`: only the exit code, no output; ``verbose(_:)`` overrides it.
    public func quiet(_ enabled: Bool = true) -> Self {
        modified(self) { $0.quietEnabled = enabled }
    }

    /// `-v`: additional diagnostic output. Without it, a success prints nothing.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.verboseEnabled = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `stapler staple [-q] [-v] -- <path>`: downloads the notarization ticket for `path`
    /// and attaches it, so Gatekeeper can verify the file offline. Run it again after re-signing,
    /// which invalidates a stapled ticket.
    ///
    /// - Parameter path: A disk image, a code-signed bundle, or a signed flat installer package.
    public func staple(_ path: String) -> Self {
        select(["staple"], path: path)
    }

    /// `stapler validate [-q] [-v] -- <path>`: checks the ticket stapled to `path` against the latest
    /// one from the ticketing service.
    ///
    /// - Parameter path: A disk image, a code-signed bundle, or a signed flat installer package.
    public func validate(_ path: String) -> Self {
        select(["validate"], path: path)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// ``quiet(_:)`` and ``verbose(_:)`` follow them, and no `--` is added.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments, path: nil)
    }

    /// Sets raw arguments placed after the options and before the `--` that precedes the path,
    /// replacing earlier ones, for a flag this wrapper does not model. Selecting another operation
    /// drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `stapler` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            arguments.flag("-q", quietEnabled)
            arguments.flag("-v", verboseEnabled)
            arguments.append(contentsOf: built.trailingArguments)
            if let path {
                arguments.append(contentsOf: ["--", path])
            }
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ arguments: [String], path: String?) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.path = path
        }
    }
}
