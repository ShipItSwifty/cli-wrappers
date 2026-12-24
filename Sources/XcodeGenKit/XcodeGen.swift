import Foundation
import SwiftyShell
internal import WrapperSupport

/// A dump format accepted by `xcodegen dump --type`.
///
/// The `parsed` types parse the project into XcodeGen's model and then back again.
public enum XcodeGenDumpType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `yaml`: the resolved spec as YAML (the tool's default).
    case yaml
    /// `json`: the resolved spec as JSON.
    case json
    /// `parsed-yaml`: the spec parsed into the project model, as YAML.
    case parsedYAML = "parsed-yaml"
    /// `parsed-json`: the spec parsed into the project model, as JSON.
    case parsedJSON = "parsed-json"
    /// `summary`: a short summary of the project.
    case summary
    /// `swift-dump`: a Swift `dump` of the project model.
    case swiftDump = "swift-dump"
}

/// A typed wrapper for `xcodegen`, which generates Xcode projects from a YAML or JSON project spec.
///
/// The spec options (``spec(_:)``, ``projectRoot(_:)``, ``quiet(_:)``, ``noEnv(_:)``) stay
/// configured when another subcommand is selected, in either call order, and render after the
/// subcommand for every subcommand that takes them (not ``version()`` or ``help(_:)``). Options that
/// belong to one subcommand are parameters of its method.
///
/// ```swift
/// let generated = try await XcodeGen(context: shell)
///     .spec("project.yml")
///     .quiet()
///     .generate(project: "./ExampleApp", useCache: true)
///     .run()
///
/// let resolved = try await XcodeGen(context: shell).dump(type: .json).run()
/// ```
///
/// Paths render as `--name=<path>`: `xcodegen` reads a separate value that starts with a dash as
/// another option.
public struct XcodeGen: RunnableCommandFamily {
    private var commandSpec: CommandSpec
    private var operation: Operation?
    private var specPath: String?
    private var projectRootPath: String?
    private var isQuiet = false
    private var disablesEnvironmentExpansion = false

    /// The shell context used when running this command family.
    public var context: ShellContext { commandSpec.config.context }

    /// Creates an `xcodegen` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "xcodegen") {
        self.commandSpec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.commandSpec.config = update($0.commandSpec.config) }
    }

    /// Redirects stdout for the built `xcodegen` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.commandSpec.stdout = destination }
    }

    /// Redirects stderr for the built `xcodegen` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.commandSpec.stderr = destination }
    }

    // MARK: - Options

    /// `--spec=<path>`: the project spec file (the tool defaults to `project.yml`). Several specs
    /// may be given comma-separated. `nil` removes it. Not rendered for ``version()`` or
    /// ``help(_:)``.
    public func spec(_ path: String?) -> Self {
        modified(self) { $0.specPath = path }
    }

    /// `--project-root=<path>`: the project root directory (the tool defaults to the directory
    /// containing the spec). `nil` removes it. Not rendered for ``version()`` or ``help(_:)``.
    public func projectRoot(_ path: String?) -> Self {
        modified(self) { $0.projectRootPath = path }
    }

    /// `--quiet`: suppress all informational and success output. Not rendered for ``version()`` or
    /// ``help(_:)``.
    public func quiet(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isQuiet = enabled }
    }

    /// `--no-env`: disable environment variable expansion in the spec. Not rendered for
    /// ``version()`` or ``help(_:)``.
    public func noEnv(_ enabled: Bool = true) -> Self {
        modified(self) { $0.disablesEnvironmentExpansion = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `xcodegen generate [--project=<path>] [--use-cache] [--cache-path=<path>]
    /// [--only-plists]`: generates an Xcode project from the spec.
    ///
    /// - Parameters:
    ///   - project: The directory the project is generated in (`--project`); the tool defaults to
    ///     the directory the spec is in.
    ///   - useCache: Skip generation when the spec has not changed since the last cached run
    ///     (`--use-cache`).
    ///   - cachePath: Where the cache file is loaded from and saved to (`--cache-path`).
    ///   - onlyPlists: Generate only the plist files (`--only-plists`).
    public func generate(
        project: String? = nil,
        useCache: Bool = false,
        cachePath: String? = nil,
        onlyPlists: Bool = false
    ) -> Self {
        select(.generate(project: project, useCache: useCache, cachePath: cachePath, onlyPlists: onlyPlists))
    }

    /// `xcodegen dump [--type <type>] [--file=<path>]`: prints the resolved project spec.
    ///
    /// - Parameters:
    ///   - type: The kind of dump (`--type`); the tool defaults to ``XcodeGenDumpType/yaml``.
    ///   - file: Write the dump to this file instead of stdout (`--file`).
    public func dump(type: XcodeGenDumpType? = nil, file: String? = nil) -> Self {
        select(.dump(type: type, file: file))
    }

    /// **Mutating**: `xcodegen cache [--cache-path=<path>]`: writes the project cache without
    /// generating the project.
    ///
    /// - Parameter cachePath: Where the cache file is saved (`--cache-path`).
    public func cache(cachePath: String? = nil) -> Self {
        select(.cache(cachePath: cachePath))
    }

    /// `xcodegen version`: prints the installed XcodeGen version. Takes none of the spec options.
    public func version() -> Self {
        select(.version)
    }

    /// `xcodegen help [<command>]`: prints the command list, or the usage and options of one
    /// subcommand. Takes none of the spec options.
    ///
    /// - Parameter command: The subcommand to describe, such as `generate`; the command list when
    ///   `nil`.
    public func help(_ command: String? = nil) -> Self {
        select(.help(command))
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; the configured spec options are kept and render after them.
    public func custom(_ arguments: [String]) -> Self {
        select(.custom(arguments))
    }

    /// Sets raw arguments placed after the subcommand and its options, replacing earlier ones, for
    /// a flag this wrapper does not model. Selecting another subcommand drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.commandSpec.trailingArguments = arguments }
    }

    /// Builds the raw `xcodegen` command. Pure: launches nothing.
    ///
    /// With no subcommand selected it renders only the spec options, which `xcodegen` runs as
    /// `generate`.
    public func command() -> Command {
        modified(commandSpec) { built in
            var args = ArgumentList(operation?.leadingArguments ?? [])
            if operation?.takesSpecOptions ?? true {
                args.equalsOption("--spec", specPath)
                args.equalsOption("--project-root", projectRootPath)
                args.flag("--quiet", isQuiet)
                args.flag("--no-env", disablesEnvironmentExpansion)
            }
            args.append(contentsOf: operation?.ownOptions ?? [])
            built.arguments = args.arguments
        }.command()
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.commandSpec.select([])
            $0.operation = value
        }
    }
}

extension XcodeGen {
    private enum Operation: Sendable {
        case generate(project: String?, useCache: Bool, cachePath: String?, onlyPlists: Bool)
        case dump(type: XcodeGenDumpType?, file: String?)
        case cache(cachePath: String?)
        case version
        case help(String?)
        case custom([String])

        /// The subcommand, or the caller's own arguments for ``custom``.
        var leadingArguments: [String] {
            switch self {
            case .generate:
                ["generate"]
            case .dump:
                ["dump"]
            case .cache:
                ["cache"]
            case .version:
                ["version"]
            case .help(let command):
                ["help"] + (command.map { [$0] } ?? [])
            case .custom(let arguments):
                arguments
            }
        }

        /// Whether the subcommand accepts `--spec`, `--project-root`, `--quiet`, and `--no-env`.
        var takesSpecOptions: Bool {
            switch self {
            case .version, .help:
                false
            case .generate, .dump, .cache, .custom:
                true
            }
        }

        /// The options only this subcommand takes, rendered after the spec options.
        var ownOptions: [String] {
            var args = ArgumentList()
            switch self {
            case .generate(let project, let useCache, let cachePath, let onlyPlists):
                args.equalsOption("--project", project)
                args.flag("--use-cache", useCache)
                args.equalsOption("--cache-path", cachePath)
                args.flag("--only-plists", onlyPlists)
            case .dump(let type, let file):
                args.option("--type", type?.rawValue)
                args.equalsOption("--file", file)
            case .cache(let cachePath):
                args.equalsOption("--cache-path", cachePath)
            case .version, .help, .custom:
                break
            }
            return args.arguments
        }
    }
}
