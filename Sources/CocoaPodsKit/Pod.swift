import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for CocoaPods' `pod`, which installs the pods an iOS host project depends on
/// before `xcodebuild` builds the generated workspace.
///
/// The options (``projectDirectory(_:)``, ``verbose(_:)``, ``noANSI(_:)``, ``silent(_:)``,
/// ``allowRoot(_:)``) stay configured when another subcommand is selected, in either call order,
/// and render only for the subcommands that take them.
///
/// ```swift
/// let output = try await Pod(context: shell, bundlerPath: "bundle")
///     .projectDirectory("ios")
///     .install(deployment: true)
///     .run()
/// ```
///
/// Covers the commands a default install ships, including those from the bundled
/// `cocoapods-deintegrate`, `cocoapods-search`, `cocoapods-trunk`, and `cocoapods-plugins` gems.
/// Interactive commands (`pod try`, `pod lib create`, `pod spec edit`, `pod ipc repl`,
/// `pod plugins create` and `publish`), the no-op `pod setup`, and trunk session and ownership
/// management are not modelled; select them with ``custom(_:)``.
public struct Pod: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var projectDirectoryPath: String?
    private var isVerbose = false
    private var disablesANSI = false
    private var isSilent = false
    private var allowsRoot = false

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
    /// Rendered for ``install(repoUpdate:deployment:cleanInstall:)``,
    /// ``update(_:repoUpdate:sources:excludePods:cleanInstall:)``,
    /// ``outdated(repoUpdate:ignorePrerelease:)``, ``deintegrate(path:)``,
    /// ``ipcPodfile(_:)``, and ``ipcPodfileJSON(_:)``.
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

    /// `--silent`: show nothing. Rendered for every subcommand but ``environmentReport()``,
    /// ``search(_:regex:simple:stats:platforms:pager:)``, and the `plugins` subcommands, which
    /// always print.
    public func silent(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isSilent = enabled }
    }

    /// `--allow-root`: allow CocoaPods to run as root. Rendered for every subcommand.
    public func allowRoot(_ enabled: Bool = true) -> Self {
        modified(self) { $0.allowsRoot = enabled }
    }

    // MARK: - Project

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

    /// **Mutating**: `pod update [<pods>…] [--no-repo-update] [--sources=<urls>]
    /// [--exclude-pods=<pods>] [--clean-install]`: updates pods to their latest allowed versions.
    ///
    /// - Parameters:
    ///   - pods: The pods to update; every pod when empty.
    ///   - repoUpdate: Update the spec repos first, the tool's default; `false` passes
    ///     `--no-repo-update`.
    ///   - sources: Update the pods from these spec sources, by name or URL (`--sources`,
    ///     comma-separated).
    ///   - excludePods: Pods to leave out of the update (`--exclude-pods`, comma-separated).
    ///   - cleanInstall: Ignore the cache and reinstall every pod (`--clean-install`).
    public func update(
        _ pods: [String] = [],
        repoUpdate: Bool = true,
        sources: [String] = [],
        excludePods: [String] = [],
        cleanInstall: Bool = false
    ) -> Self {
        var args = ArgumentList(["update"])
        args.append(contentsOf: pods)
        args.flag("--no-repo-update", !repoUpdate)
        args.equalsOption("--sources", commaJoined(sources))
        args.equalsOption("--exclude-pods", commaJoined(excludePods))
        args.flag("--clean-install", cleanInstall)
        return select(Operation(arguments: args.arguments, takesProjectDirectory: true))
    }

    /// `pod outdated [--no-repo-update] [--ignore-prerelease]`: lists pods that have newer versions.
    ///
    /// - Parameters:
    ///   - repoUpdate: Update the spec repos first, the tool's default; `false` passes
    ///     `--no-repo-update`.
    ///   - ignorePrerelease: Do not count prerelease versions as updates (`--ignore-prerelease`).
    public func outdated(repoUpdate: Bool = true, ignorePrerelease: Bool = false) -> Self {
        var args = ArgumentList(["outdated"])
        args.flag("--no-repo-update", !repoUpdate)
        args.flag("--ignore-prerelease", ignorePrerelease)
        return select(Operation(arguments: args.arguments, takesProjectDirectory: true))
    }

    /// **Mutating**: `pod deintegrate [<xcodeproj>]`: removes CocoaPods from an Xcode project.
    ///
    /// - Parameter path: The `.xcodeproj` to deintegrate; the only `.xcodeproj` in the current
    ///   directory when `nil`.
    public func deintegrate(path: String? = nil) -> Self {
        select(Operation(arguments: ["deintegrate"] + (path.map { [$0] } ?? []), takesProjectDirectory: true))
    }

    /// **Mutating**: `pod init [<xcodeproj>]`: writes a `Podfile` for the current directory. Named
    /// `initialize` because `init` is Swift's initializer keyword.
    ///
    /// - Parameter path: The `.xcodeproj` whose targets the `Podfile` lists; the only `.xcodeproj`
    ///   in the current directory when `nil`.
    public func initialize(path: String? = nil) -> Self {
        select(Operation(arguments: ["init"] + (path.map { [$0] } ?? [])))
    }

    // MARK: - Environment and discovery

    /// `pod env`: prints the CocoaPods environment, for bug reports. Named `environmentReport`
    /// because SwiftyShell's `env(_:_:)` already sets process environment variables on every
    /// command family.
    public func environmentReport() -> Self {
        select(Operation(arguments: ["env"], takesSilent: false))
    }

    /// `pod list [--update] [--stats]`: lists every pod in the spec repos.
    ///
    /// - Parameters:
    ///   - update: Update the spec repos first (`--update`).
    ///   - stats: Show extra stats, such as GitHub watchers and forks (`--stats`).
    public func list(update: Bool = false, stats: Bool = false) -> Self {
        var args = ArgumentList(["list"])
        args.flag("--update", update)
        args.flag("--stats", stats)
        return select(Operation(arguments: args.arguments))
    }

    /// `pod search <query> [--regex] [--simple] [--stats] [--<platform>…] [--no-pager]`: searches
    /// the spec repos for pods.
    ///
    /// Not modelled: `--web`, which opens a browser.
    ///
    /// - Parameters:
    ///   - query: The search terms.
    ///   - regex: Interpret `query` as a regular expression (`--regex`).
    ///   - simple: Search by name only (`--simple`).
    ///   - stats: Show extra stats, such as GitHub watchers and forks (`--stats`).
    ///   - platforms: Only pods that support these platforms (`--ios`, `--osx`, `--tvos`,
    ///     `--watchos`, `--visionos`).
    ///   - pager: Pipe the results into a pager, the tool's default; `false` passes `--no-pager`.
    public func search(
        _ query: String,
        regex: Bool = false,
        simple: Bool = false,
        stats: Bool = false,
        platforms: [PodPlatform] = [],
        pager: Bool = true
    ) -> Self {
        var args = ArgumentList(["search", query])
        args.flag("--regex", regex)
        args.flag("--simple", simple)
        args.flag("--stats", stats)
        args.append(contentsOf: platforms.map(\.searchFlag))
        args.flag("--no-pager", !pager)
        return select(Operation(arguments: args.arguments, takesSilent: false))
    }

    /// `pod --version`: prints the installed CocoaPods version.
    public func version() -> Self {
        select(Operation(arguments: ["--version"]))
    }

    // MARK: - Escape hatches

    /// Selects a subcommand this wrapper does not model. `arguments` replace the current
    /// subcommand; of the configured options only ``verbose(_:)``, ``noANSI(_:)``, ``silent(_:)``,
    /// and ``allowRoot(_:)`` render after them.
    public func custom(_ arguments: [String]) -> Self {
        select(Operation(arguments: arguments))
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
            args.flag("--silent", isSilent && operation?.takesSilent != false)
            args.flag("--allow-root", allowsRoot)
            built.arguments = args.arguments
        }.command()
    }

    func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension Pod {
    /// The selected subcommand.
    struct Operation: Sendable {
        /// The subcommand, its own options, and its positionals.
        var arguments: [String]
        /// Whether the subcommand accepts `--project-directory`.
        var takesProjectDirectory = false
        /// Whether the subcommand accepts `--silent`.
        var takesSilent = true
    }
}

/// `values` joined with commas, or `nil` when empty, for CocoaPods' comma-separated list options.
func commaJoined(_ values: [String]) -> String? {
    values.isEmpty ? nil : values.joined(separator: ",")
}
