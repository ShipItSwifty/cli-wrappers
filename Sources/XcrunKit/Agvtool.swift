import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `agvtool`, Apple's generic versioning tool for Xcode projects. Run it in the
/// directory that holds the `.xcodeproj`, with `.workingDirectory(_:)`.
///
/// ```swift
/// let build = try await Agvtool(context: shell).whatVersion(terse: true).workingDirectory("App").run().stdout
/// ```
public struct Agvtool: RunnableCommandFamily {
    private var spec: CommandSpec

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
        operation(["next-version"] + flag("-all", all))
    }

    /// **Mutating**: `agvtool new-version [-all] <version>`: sets the build version.
    ///
    /// - Parameters:
    ///   - version: The new build version.
    ///   - all: Pass `-all` to also update `CFBundleVersion` in the `Info.plist` files.
    public func newVersion(_ version: String, all: Bool = false) -> Self {
        operation(["new-version"] + flag("-all", all) + [version])
    }

    /// **Mutating**: `agvtool new-marketing-version <version>`: sets `CFBundleShortVersionString` in
    /// the `Info.plist` files.
    public func newMarketingVersion(_ version: String) -> Self {
        operation(["new-marketing-version", version])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model, such as `tag` or an operation preceded by
    /// `-noscm`. `arguments` replace the current operation.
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
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// How terse `agvtool what-marketing-version` is.
public enum AgvtoolTerseness: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `-terse`: the version number only, for targets with a common marketing version.
    case terse = "-terse"
    /// `-terse1`: the first marketing version found only.
    case firstOnly = "-terse1"
}
