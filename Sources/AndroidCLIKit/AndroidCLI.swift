import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed, immutable wrapper around Google's `android` command-line tool (Android CLI).
///
/// Android CLI complements Gradle and ADB. Each builder method returns a new value, so a configured
/// base (executable, SDK path, output destinations) can be reused for several commands. The global
/// options ``sdk(_:)`` and ``verbose(_:)`` render before the command and persist when another
/// operation is selected; selecting an operation replaces the previous one.
///
/// Operations are grouped by family in extensions:
/// - Project: ``create(name:output:template:package:namespace:minSDK:force:)``,
///   ``describe(projectDir:)``, ``info(field:)``, ``initialize()``, ``docsSearch(_:)``
/// - Deployment and UI: ``install(apks:device:installOptions:useDeltaInstall:)``,
///   ``runApp(apks:device:activity:type:installOptions:useDeltaInstall:debug:)``,
///   ``layout(device:output:pretty:flat:full:noIdle:)``, ``screenCapture(device:output:annotate:)``
/// - Emulators: ``emulatorList(long:)``, ``emulatorStart(device:cold:headless:)``, …
/// - SDK packages: ``sdkList(pattern:all:allVersions:beta:canary:)``,
///   ``sdkInstall(packages:beta:canary:force:noDowngrade:platform:ignoreOutdatedXMLs:)``, …
/// - Agent skills: ``skillsList(long:agents:project:)``, ``skillsAdd(skill:all:agents:project:)``, …
/// - Android Studio: ``studioCheck()``, ``studioFindUsages(symbol:contextFile:short:pid:project:)``, …
///
/// Operations that change the machine, a project, or a device are marked **Mutating**.
///
/// ## Usage
/// ```swift
/// let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")
///
/// // Structured project description
/// let description = try await cli.describe(projectDir: ".").run()
///
/// // Current UI tree as typed elements
/// let json = try await cli.layout(device: "emulator-5554").run().stdout
/// let elements = try AndroidCLIOutputParser.layoutElements(from: json)
/// ```
public struct AndroidCLI: RunnableCommandFamily {
    private var spec: CommandSpec
    private var sdkPath: String?
    private var isVerbose = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an Android CLI command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `android` executable, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "android") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    // MARK: - Configuration

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `android` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `android` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--sdk=<path>`: the Android SDK to use; `nil` removes it.
    public func sdk(_ path: String?) -> Self {
        modified(self) { $0.sdkPath = path }
    }

    /// `--verbose`: verbose output for troubleshooting.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured global options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw command: `<executable> [--sdk=<path>] [--verbose] <operation…>`. Pure:
    /// launches nothing.
    public func command() -> Command {
        var options = ArgumentList()
        options.equalsOption("--sdk", sdkPath)
        options.flag("--verbose", isVerbose)
        return modified(spec) { $0.globalArguments = options.arguments }.command()
    }

    // MARK: - Generic

    /// `android --version` — Report the Android CLI version.
    public func version() -> Self {
        operation(["--version"])
    }

    /// `android help [command…]` — Show help for a command.
    public func help(command: [String] = []) -> Self {
        operation(["help"] + command)
    }

    /// **Mutating**: `android update [--url=<url>]` — Update Android CLI itself.
    ///
    /// - Parameter url: Pass `--url` to download the update from this URL.
    public func update(url: String? = nil) -> Self {
        operation(["update"] + equalsOption("--url", url))
    }

    // MARK: - Internal

    func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
