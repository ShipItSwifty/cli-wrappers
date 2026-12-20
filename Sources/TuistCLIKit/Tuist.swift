import Foundation
import SwiftyShell
internal import WrapperSupport

/// A platform accepted by Tuist's `--platform` option.
public enum TuistPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// iOS.
    case iOS = "ios"
    /// macOS.
    case macOS = "macos"
    /// tvOS.
    case tvOS = "tvos"
    /// watchOS.
    case watchOS = "watchos"
    /// visionOS.
    case visionOS = "visionos"
}

/// An output format accepted by `tuist graph --format`.
public enum TuistGraphFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A Graphviz `dot` file.
    case dot
    /// JSON.
    case json
    /// A PNG image (the tool's default).
    case png
    /// An SVG image.
    case svg
}

/// A category accepted by `tuist clean`.
///
/// The set grows with Tuist releases, so this is open: the static members are the categories Tuist
/// documents, and ``init(_:)`` takes any other.
public struct TuistCleanCategory: Sendable, Equatable, Hashable {
    /// The category name passed to `tuist clean`.
    public let rawValue: String

    /// Creates a category from its `tuist clean` name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `plugins`.
    public static let plugins = Self("plugins")
    /// `generatedAutomationProjects`.
    public static let generatedAutomationProjects = Self("generatedAutomationProjects")
    /// `projectDescriptionHelpers`.
    public static let projectDescriptionHelpers = Self("projectDescriptionHelpers")
    /// `manifests`.
    public static let manifests = Self("manifests")
    /// `editProjects`.
    public static let editProjects = Self("editProjects")
    /// `runs`.
    public static let runs = Self("runs")
    /// `binaries`.
    public static let binaries = Self("binaries")
    /// `selectiveTests`.
    public static let selectiveTests = Self("selectiveTests")
    /// `generationMetadata`.
    public static let generationMetadata = Self("generationMetadata")
    /// `cargo`.
    public static let cargo = Self("cargo")
    /// `dependencies`: the project's resolved external dependencies.
    public static let dependencies = Self("dependencies")
}

/// A typed wrapper for the `tuist` CLI, which generates Xcode projects from Swift manifests.
///
/// The options (``path(_:)``, ``configuration(_:)``, ``platform(_:)``, ``device(_:)``, ``os(_:)``,
/// ``verbose(_:)``) stay configured when another subcommand is selected, in either call order, and
/// render only for the subcommands that take them. Options that belong to one subcommand are
/// parameters of its method.
///
/// ```swift
/// let install = try await Tuist(context: shell).path("ExampleApp").install().run()
/// let generate = try await Tuist(context: shell).path("ExampleApp").generate(open: false).run()
/// ```
public struct Tuist: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var projectPath: String?
    private var configurationName: String?
    private var platformValue: TuistPlatform?
    private var deviceName: String?
    private var osVersion: String?
    private var isVerbose = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `tuist` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "tuist") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `tuist` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `tuist` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--path <directory>`: the directory holding `Project.swift` or `Workspace.swift`; `nil`
    /// removes it. Rendered for every subcommand but ``version()``.
    public func path(_ directory: String?) -> Self {
        modified(self) { $0.projectPath = directory }
    }

    /// `--configuration <name>`; `nil` removes it. Rendered for ``generate(open:binaryCache:focusTargets:)``,
    /// ``build(scheme:clean:)``, and ``test(scheme:testPlan:)``.
    public func configuration(_ name: String?) -> Self {
        modified(self) { $0.configurationName = name }
    }

    /// `--platform <platform>`; `nil` removes it. Rendered for ``build(scheme:clean:)``,
    /// ``test(scheme:testPlan:)``, and ``graph(format:open:outputPath:)``.
    public func platform(_ platform: TuistPlatform?) -> Self {
        modified(self) { $0.platformValue = platform }
    }

    /// `--device <name>`: the simulator or device to build or test on; `nil` removes it. Rendered
    /// for ``build(scheme:clean:)`` and ``test(scheme:testPlan:)``.
    public func device(_ name: String?) -> Self {
        modified(self) { $0.deviceName = name }
    }

    /// `--os <version>`: the OS version of the device to build or test on; `nil` removes it.
    /// Rendered for ``build(scheme:clean:)`` and ``test(scheme:testPlan:)``.
    public func os(_ version: String?) -> Self {
        modified(self) { $0.osVersion = version }
    }

    /// `--verbose`: verbose logging. Rendered for every subcommand.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `tuist install [--update]`: resolves the external dependencies declared in
    /// `Tuist/Package.swift`.
    ///
    /// - Parameter update: Update the dependencies to their latest allowed versions (`--update`).
    public func install(update: Bool = false) -> Self {
        select(.install(update: update))
    }

    /// **Mutating**: `tuist generate [--open | --no-open] [--binary-cache | --no-binary-cache]
    /// [<focusTargets>…]`: generates the Xcode workspace.
    ///
    /// - Parameters:
    ///   - open: Open the generated project in Xcode (`--open`) or not (`--no-open`); `nil` keeps
    ///     the tool's default, which opens it outside CI.
    ///   - binaryCache: Use cached binaries (`--binary-cache`) or sources only
    ///     (`--no-binary-cache`); `nil` keeps the tool's default.
    ///   - focusTargets: Targets to focus on, by name or tag query; all targets when empty.
    public func generate(open: Bool? = nil, binaryCache: Bool? = nil, focusTargets: [String] = []) -> Self {
        select(.generate(open: open, binaryCache: binaryCache, focusTargets: focusTargets))
    }

    /// `tuist build [--clean] [<scheme>]`: builds the project.
    ///
    /// - Parameters:
    ///   - scheme: The scheme to build; every buildable scheme when `nil`.
    ///   - clean: Clean the project before building (`--clean`).
    public func build(scheme: String? = nil, clean: Bool = false) -> Self {
        select(.build(scheme: scheme, clean: clean))
    }

    /// `tuist test [--test-plan <name>] [<scheme>]`: tests the project.
    ///
    /// - Parameters:
    ///   - scheme: The scheme to test; every testable target when `nil`.
    ///   - testPlan: The test plan to run (`--test-plan`).
    public func test(scheme: String? = nil, testPlan: String? = nil) -> Self {
        select(.test(scheme: scheme, testPlan: testPlan))
    }

    /// **Mutating**: `tuist clean [<categories>…]`: deletes cached artifacts; every category when
    /// `categories` is empty.
    public func clean(_ categories: [TuistCleanCategory] = []) -> Self {
        select(.clean(categories))
    }

    /// `tuist graph [--format <format>] [--open | --no-open] [--output-path <path>]`: writes the
    /// project's dependency graph.
    ///
    /// - Parameters:
    ///   - format: The output format (`--format`); `nil` keeps the tool's default, PNG.
    ///   - open: Open the written file (`--open`) or not (`--no-open`); `nil` keeps the tool's
    ///     default, which opens it in an interactive terminal outside CI.
    ///   - outputPath: The directory the graph is written to (`--output-path`).
    public func graph(format: TuistGraphFormat? = nil, open: Bool? = nil, outputPath: String? = nil) -> Self {
        select(.graph(format: format, open: open, outputPath: outputPath))
    }

    /// `tuist version`: prints the installed Tuist version.
    public func version() -> Self {
        select(.version)
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; of the configured options only ``verbose(_:)`` renders after them.
    public func custom(_ arguments: [String]) -> Self {
        select(.custom(arguments))
    }

    /// Sets raw arguments placed after the subcommand, its options, and its positionals, replacing
    /// earlier ones, for a flag this wrapper does not model. Selecting another subcommand drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `tuist` command. Pure: launches nothing.
    ///
    /// Renders the subcommand, its own options, the configured options it takes, then its
    /// positionals.
    public func command() -> Command {
        modified(spec) { built in
            guard let operation else {
                built.arguments = flag("--verbose", isVerbose)
                return
            }
            var args = ArgumentList(operation.leadingArguments)
            let takes = operation.sharedOptions
            if takes.contains(.path) {
                args.option("--path", projectPath)
            }
            if takes.contains(.configuration) {
                args.option("--configuration", configurationName)
            }
            if takes.contains(.platform) {
                args.option("--platform", platformValue?.rawValue)
            }
            if takes.contains(.destination) {
                args.option("--device", deviceName)
                args.option("--os", osVersion)
            }
            args.flag("--verbose", isVerbose)
            args.append(contentsOf: operation.positionals)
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

extension Tuist {
    private enum SharedOption: Sendable {
        case path
        case configuration
        case platform
        case destination
    }

    private enum Operation: Sendable {
        case install(update: Bool)
        case generate(open: Bool?, binaryCache: Bool?, focusTargets: [String])
        case build(scheme: String?, clean: Bool)
        case test(scheme: String?, testPlan: String?)
        case clean([TuistCleanCategory])
        case graph(format: TuistGraphFormat?, open: Bool?, outputPath: String?)
        case version
        case custom([String])

        /// The subcommand and its own options.
        var leadingArguments: [String] {
            var args = ArgumentList()
            switch self {
            case .install(let update):
                args.append("install")
                args.flag("--update", update)
            case .generate(let open, let binaryCache, _):
                args.append("generate")
                args.toggle("open", open)
                args.toggle("binary-cache", binaryCache)
            case .build(_, let clean):
                args.append("build")
                args.flag("--clean", clean)
            case .test(_, let testPlan):
                args.append("test")
                args.option("--test-plan", testPlan)
            case .clean:
                args.append("clean")
            case .graph(let format, let open, let outputPath):
                args.append("graph")
                args.option("--format", format?.rawValue)
                args.toggle("open", open)
                args.option("--output-path", outputPath)
            case .version:
                args.append("version")
            case .custom(let arguments):
                args.append(contentsOf: arguments)
            }
            return args.arguments
        }

        /// The configured options this subcommand accepts.
        var sharedOptions: Set<SharedOption> {
            switch self {
            case .install, .clean:
                [.path]
            case .generate:
                [.path, .configuration]
            case .build, .test:
                [.path, .configuration, .platform, .destination]
            case .graph:
                [.path, .platform]
            case .version, .custom:
                []
            }
        }

        /// The positionals, rendered after every option.
        var positionals: [String] {
            switch self {
            case .generate(_, _, let focusTargets):
                focusTargets
            case .build(let scheme, _), .test(let scheme, _):
                scheme.map { [$0] } ?? []
            case .clean(let categories):
                categories.map(\.rawValue)
            case .install, .graph, .version, .custom:
                []
            }
        }
    }
}
