import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `xcrun`, which finds and runs the developer tools of the selected Xcode:
/// `xcrun [options] <tool> [arguments]`.
///
/// Options persist. Running a tool, finding one, or printing an SDK value is the operation, so
/// selecting another replaces it.
///
/// ```swift
/// let path = try await Xcrun(context: shell).find("simctl").run().stdout
/// let sdk = try await Xcrun(context: shell).option(.sdk("iphoneos")).showSDKPath().run().stdout
/// ```
public struct Xcrun: RunnableCommandFamily {
    private var spec: CommandSpec
    private var options: [XcrunOption] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xcrun` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "xcrun") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcrun` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcrun` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Appends a typed `xcrun` option. Options are placed before the operation and persist when
    /// another operation is selected.
    public func option(_ option: XcrunOption) -> Self {
        modified(self) { $0.options.append(option) }
    }

    /// Appends several typed `xcrun` options.
    public func options(_ values: [XcrunOption]) -> Self {
        modified(self) { $0.options += values }
    }

    // MARK: - Operations

    /// `xcrun [options] <name> [arguments]`: finds and runs a tool.
    ///
    /// - Parameters:
    ///   - name: The tool's name, such as `simctl` or `swift-demangle`.
    ///   - arguments: Arguments passed to the tool.
    public func tool(_ name: String, arguments: [String] = []) -> Self {
        operation([name] + arguments)
    }

    /// `xcrun [options] --find <name>`: prints the tool's path without running it.
    public func find(_ name: String) -> Self {
        operation(["--find", name])
    }

    /// `xcrun [options] --show-sdk-path`: prints the selected SDK's install path.
    public func showSDKPath() -> Self {
        operation(["--show-sdk-path"])
    }

    /// `xcrun [options] --show-sdk-version`: prints the selected SDK's version.
    public func showSDKVersion() -> Self {
        operation(["--show-sdk-version"])
    }

    /// `xcrun [options] --show-sdk-build-version`: prints the selected SDK's build version.
    public func showSDKBuildVersion() -> Self {
        operation(["--show-sdk-build-version"])
    }

    /// `xcrun [options] --show-sdk-platform-path`: prints the selected SDK's platform path.
    public func showSDKPlatformPath() -> Self {
        operation(["--show-sdk-platform-path"])
    }

    /// `xcrun [options] --show-sdk-platform-version`: prints the selected SDK's platform version.
    public func showSDKPlatformVersion() -> Self {
        operation(["--show-sdk-platform-version"])
    }

    /// `xcrun [options] --show-toolchain-path`: prints the selected toolchain's path.
    public func showToolchainPath() -> Self {
        operation(["--show-toolchain-path"])
    }

    /// `xcrun --version`.
    public func version() -> Self {
        operation(["--version"])
    }

    /// `xcrun --help`.
    public func help() -> Self {
        operation(["--help"])
    }

    /// Enters the typed `simctl` command family, run as `<xcrun> [options] simctl`. The executable,
    /// configuration, output destinations, and this value's options carry over; a selected
    /// operation does not.
    public func simctl() -> Simctl {
        var hosted = spec
        hosted.prefix = spec.prefix + options.flatMap(\.arguments) + ["simctl"]
        hosted.select([])
        return Simctl(spec: hosted)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones. For
    /// ``tool(_:arguments:)`` they reach the tool. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcrun` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { $0.globalArguments = options.flatMap(\.arguments) }.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
