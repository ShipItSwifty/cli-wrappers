import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `agvtool`, Apple's generic versioning tool for Xcode projects. Run it in the
/// directory that holds the `.xcodeproj`, with `.workingDirectory(_:)`.
///
/// ``scm(_:)`` persists across operations and renders before the operations that accept it. The
/// `submit` operation, which `man agvtool` describes as relevant only to Apple employees, is not
/// modelled; reach it with ``custom(_:)``.
///
/// ```swift
/// let build = try await Agvtool(context: shell).whatVersion(terse: true).workingDirectory("App").run().stdout
///
/// let bump = Agvtool(context: shell).scm(.disabled).nextVersion(all: true)
/// // bump.command().arguments == ["agvtool", "-noscm", "next-version", "-all"]
/// ```
public struct Agvtool: RunnableCommandFamily {
    private var spec: CommandSpec
    private var scmMode: AgvtoolSCM?
    private var acceptsSCM = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `agvtool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `agvtool` is started; by default `xcrun agvtool`.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "agvtool"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `agvtool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `agvtool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `-noscm`, `-usecvs`, or `-usesvn`: whether agvtool commits or tags through a version control
    /// system, overriding its `CVSEnabled` and `SVNEnabled` defaults; `nil` removes it.
    ///
    /// Persists across operations and renders before the operations that accept it:
    /// ``nextVersion(all:)``, ``newVersion(_:all:)``, ``newMarketingVersion(_:)``, and
    /// ``tag(force:noUpdateCheck:)``.
    public func scm(_ mode: AgvtoolSCM?) -> Self {
        modified(self) { $0.scmMode = mode }
    }

    // MARK: - Operations

    /// `agvtool what-version [-terse]`: prints the project's current build version.
    ///
    /// - Parameter terse: Pass `-terse` to print the version number only.
    public func whatVersion(terse: Bool = false) -> Self {
        operation(["what-version"] + flag("-terse", terse))
    }

    /// `agvtool what-marketing-version [-terse | -terse1]`: prints the marketing version of each
    /// `Info.plist`.
    ///
    /// - Parameter terse: How much to print; `nil` prints agvtool's full listing.
    public func whatMarketingVersion(terse: AgvtoolTerseness? = nil) -> Self {
        operation(["what-marketing-version"] + (terse.map { [$0.rawValue] } ?? []))
    }

    /// **Mutating**: `agvtool next-version [-all]`: increments the build version of every versioned
    /// target.
    ///
    /// - Parameter all: Pass `-all` to also update `CFBundleVersion` in the `Info.plist` files.
    public func nextVersion(all: Bool = false) -> Self {
        operation(["next-version"] + flag("-all", all), acceptsSCM: true)
    }

    /// **Mutating**: `agvtool new-version [-all] <version>`: sets the build version.
    ///
    /// - Parameters:
    ///   - version: The new build version.
    ///   - all: Pass `-all` to also update `CFBundleVersion` in the `Info.plist` files.
    public func newVersion(_ version: String, all: Bool = false) -> Self {
        operation(["new-version"] + flag("-all", all) + [version], acceptsSCM: true)
    }

    /// **Mutating**: `agvtool new-marketing-version <version>`: sets `CFBundleShortVersionString` in
    /// the `Info.plist` files.
    public func newMarketingVersion(_ version: String) -> Self {
        operation(["new-marketing-version", version], acceptsSCM: true)
    }

    /// **Mutating**: `agvtool tag [-force] [-noupdatecheck]`: creates a version control tag named
    /// after the project and its current version. Works only when CVS or Subversion support is
    /// enabled.
    ///
    /// `-baseurlfortag` is not modelled because its usage line shows no value while its description
    /// says it supplies a URL; pass it with ``trailingArguments(_:)``.
    ///
    /// - Parameters:
    ///   - force: Pass `-force` to add `-F` to the tag operation.
    ///   - noUpdateCheck: Pass `-noupdatecheck` to skip the update agvtool runs before tagging to
    ///     check for uncommitted changes.
    public func tag(force: Bool = false, noUpdateCheck: Bool = false) -> Self {
        var args = ArgumentList(["tag"])
        args.flag("-force", force)
        args.flag("-noupdatecheck", noUpdateCheck)
        return operation(args.arguments, acceptsSCM: true)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model, such as `submit`. `arguments` replace the
    /// current operation; ``scm(_:)`` does not render before it.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `agvtool` command. Pure: launches nothing.
    public func command() -> Command {
        guard acceptsSCM, let scmMode else { return spec.command() }
        return modified(spec) { $0.globalArguments = [scmMode.rawValue] }.command()
    }

    private func operation(_ values: [String], acceptsSCM: Bool = false) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.acceptsSCM = acceptsSCM
        }
    }
}

/// The version control mode of an `agvtool` operation that commits or tags.
public enum AgvtoolSCM: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `-noscm`: no CVS or Subversion operations.
    case disabled = "-noscm"
    /// `-usecvs`: CVS on, Subversion off.
    case cvs = "-usecvs"
    /// `-usesvn`: Subversion on, CVS off.
    case subversion = "-usesvn"
}

/// How terse `agvtool what-marketing-version` is.
public enum AgvtoolTerseness: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `-terse`: the version number only, for targets with a common marketing version.
    case terse = "-terse"
    /// `-terse1`: the first marketing version found only.
    case firstOnly = "-terse1"
}
