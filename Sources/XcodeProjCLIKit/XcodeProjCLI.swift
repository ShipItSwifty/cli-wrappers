import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for Xcode's `xcodeproj` tool, which reads and edits `.xcodeproj` project files:
/// build settings, targets and their build phases, the group tree, xcconfig linkage, and Swift
/// package dependencies.
///
/// `xcodeproj` only touches the project file. It never edits workspaces, schemes, or xcconfig
/// contents, and reports raw, unevaluated build settings; use `xcodebuild -showBuildSettings` for
/// resolved values. Its output is human-readable text only, so this wrapper decodes none of it.
///
/// Every leaf command is modelled across the `XcodeProjCLI+*.swift` extensions:
///
/// | Group | Operations |
/// | --- | --- |
/// | Project | ``initProject(_:)`` |
/// | `setting` | `settingGet`, `settingList`, `settingSet`, `settingUnset` |
/// | `config` | `configSet`, `configUnset` |
/// | `target` | `targetList`, `targetInfo`, `targetAdd`, `targetAddAggregate`, `targetRemove`, `targetAddDependency`, `targetRemoveDependency` |
/// | `target phase` | `phaseInfo`, `phaseAdd`, `phaseAddScript`, `phaseAddCopy`, `phaseMove`, `phaseRemove` |
/// | `group` | `groupList`, `groupAdd`, `groupAddFile`, `groupRemoveFile`, `groupRemove`, `groupInclude`, `groupExclude`, `groupSetHeaderVisibility` |
/// | `pkg` | `packageList`, `packageAdd`, `packageAddLocal`, `packageRemove`, `packageLink`, `packageUnlink`, `packageLinkPlugin`, `packageUnlinkPlugin` |
///
/// ``project(_:)`` is configuration: it stays in place when another operation is selected and
/// reaches every operation except ``initProject(_:)``, which takes the new project's path instead.
/// Without it, `xcodeproj` reads the `XCODEPROJ_PROJECT` environment variable, then looks for a
/// single `.xcodeproj` in the working directory.
///
/// `command()` renders the subcommand path, `--project`, the operation's own flags, the
/// ``trailingArguments(_:)``, and then a `--` and the operation's positionals, so a name, path, or
/// build setting value that starts with `-` stays a positional. Every option value is attached to
/// its option as one `--name=value` argument (`--project=<path>`, `--target=<name>`), because
/// `xcodeproj` reads a separate value that starts with a dash as the next option. Every operation except the list,
/// info, get, and `ls` ones changes the project file and is marked **Mutating**.
///
/// ```swift
/// _ = try await XcodeProjCLI(context: shell)
///     .project("/tmp/ExampleApp/ExampleApp.xcodeproj")
///     .settingSet("SWIFT_VERSION", value: .string("6.0"), target: "ExampleApp")
///     .run()
/// ```
public struct XcodeProjCLI: RunnableCommandFamily {
    private var spec: CommandSpec
    private var projectPath: String?
    /// The selected subcommand path, such as `["setting", "get"]`.
    private var subcommand: [String] = []
    /// Whether the selected operation accepts `--project`.
    private var acceptsProject = true
    /// The operation's positionals, rendered after every flag, the trailing arguments, and a `--`.
    private var positionals: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xcodeproj` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `xcodeproj` is started; by default `xcrun xcodeproj`. `.direct(path:)` runs
    ///     the executable that `xcrun --find xcodeproj` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "xcodeproj"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcodeproj` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcodeproj` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--project=<path>`: the `.xcodeproj` to read or edit; `nil` removes it, so `xcodeproj` falls
    /// back to `XCODEPROJ_PROJECT`, then to the single project in the working directory. Not
    /// rendered for ``initProject(_:)``.
    public func project(_ path: String?) -> Self {
        modified(self) { $0.projectPath = path }
    }

    // MARK: - Project

    /// **Mutating**: `xcodeproj init <path>`: creates an empty project (no targets or files, Debug and
    /// Release configurations) named after `path`'s basename. ``project(_:)`` is not rendered.
    ///
    /// - Parameter path: The `<name>.xcodeproj` directory to create.
    public func initProject(_ path: String) -> Self {
        select(["init"], positionals: [path], acceptsProject: false)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// ``project(_:)`` follows them when set.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own flags and before the `--` that
    /// precedes its positionals, replacing earlier ones, for a flag this wrapper does not model.
    /// Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcodeproj` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(subcommand)
            if acceptsProject {
                arguments.attach("--project", projectPath)
            }
            arguments.append(contentsOf: built.arguments)
            arguments.append(contentsOf: built.trailingArguments)
            if !positionals.isEmpty {
                arguments.append("--")
                arguments.append(contentsOf: positionals)
            }
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    // MARK: - Builders shared by the operation extensions

    /// Selects `subcommand` with its own `flags` and `positionals`, dropping the previous operation's
    /// flags, positionals, and trailing arguments.
    func select(
        _ subcommand: [String],
        _ flags: [String] = [],
        positionals: [String] = [],
        acceptsProject: Bool = true
    ) -> Self {
        modified(self) {
            $0.subcommand = subcommand
            $0.spec.select(flags)
            $0.positionals = positionals
            $0.acceptsProject = acceptsProject
        }
    }
}
