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
/// - Project and environment: ``create(name:output:template:package:namespace:minSDK:force:)``,
///   ``describe(projectDir:)``, ``info(field:)``, ``initialize()``, ``docsSearch(_:)``,
///   ``authStatus()``, ``completion(shell:)``
/// - Build and inspection: ``build(reference:buildArguments:)``,
///   ``analyze(paths:analysis:format:)``, ``previewList(reference:buildArguments:all:format:)``,
///   ``previewRender(reference:buildArguments:fqns:artifacts:output:daemon:format:)``
/// - Deployment and UI: ``install(_:device:installOptions:useDeltaInstall:)``,
///   ``runApp(_:device:activity:type:installOptions:useDeltaInstall:debug:)``,
///   ``layout(device:output:pretty:flat:full:noIdle:)``,
///   ``screenCapture(device:output:annotate:debug:)``, ``inputTap(selector:device:match:wait:)``, …
/// - Devices: ``deviceHub(device:codec:)``, ``deviceRemoteCreate(model:connect:project:)``, …
/// - Emulators: ``emulatorList(long:)``, ``emulatorStart(device:cold:headless:)``, …
/// - SDK packages: ``sdkList(pattern:all:allVersions:beta:canary:platform:)``,
///   ``sdkInstall(packages:beta:canary:force:noDowngrade:platform:ignoreOutdatedXMLs:)``, …
/// - Profiling: ``profilerSystemtraceStart(package:activity:launch:preset:enable:disable:duration:wait:keepSession:output:device:session:)``,
///   ``profilerHeapdumpCapture(process:type:output:session:timeout:device:)``, …
/// - Crashlytics signals: ``signalsCrashesList(firebaseApp:filter:type:sortBy:minEventCount:minUserCount:limit:timeframe:format:)``, …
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
/// // Current UI windows and every element in them
/// let json = try await cli.layout(device: "emulator-5554").run().stdout
/// let windows = try AndroidCLIOutputParser.layoutWindows(from: json)
/// let elements = windows.flatMap(\.flattenedElements)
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
    ///   - executablePath: The `android` executable. The bare name `android` (the default) is looked
    ///     up as `cmdline-tools/latest/bin/android` under `ANDROID_HOME` or `ANDROID_SDK_ROOT` from
    ///     the shell context's environment and otherwise left to `PATH`; any other value is used
    ///     unchanged.
    ///   - searchesAndroidSDK: `true` (the default) resolves the bare name `android` through the SDK
    ///     directories as described above. `false` skips that lookup, so `executablePath` is used
    ///     unchanged and a bare name is left to `PATH` even when the SDK contains the file.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "android",
        searchesAndroidSDK: Bool = true
    ) {
        self.spec = CommandSpec(
            executable: searchesAndroidSDK ? Self.resolveExecutable(executablePath, environment: context.environment) : executablePath,
            context: context
        )
    }

    /// Candidate locations under the SDK root.
    static let sdkRelativePaths = ["cmdline-tools/latest/bin/android"]

    /// Resolves the SDK's `android` from `ANDROID_HOME` / `ANDROID_SDK_ROOT` when `executablePath`
    /// is the bare tool name, falling back to `android` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "android",
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "android",
            relativePaths: sdkRelativePaths,
            environment: environment,
            fileExists: fileExists
        )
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

    /// `android help [<command>]` — Show help for the tool or one top-level command.
    ///
    /// `android help` takes a single command name: it rejects a subcommand such as
    /// `help emulator start`, so for a subcommand's help use
    /// `custom(["emulator", "start", "--help"])`.
    ///
    /// - Parameter command: The top-level command to describe, e.g. `emulator`, or `nil` for the
    ///   tool's overview.
    public func help(_ command: String? = nil) -> Self {
        operation(["help"] + [command].compactMap(\.self))
    }

    /// **Mutating**: `android update [--url=<url>]` — Update Android CLI itself.
    ///
    /// - Parameter url: Pass `--url` to download the update from this URL.
    public func update(url: String? = nil) -> Self {
        operation(["update"] + equalsOption("--url", url))
    }

    // MARK: - Internal

    /// Selects `values` as the operation, with `passthrough` rendered after a `--` separator when
    /// it is not empty and the `sensitive` values among them hidden in errors.
    func operation(_ values: [String], passthrough: [String] = [], sensitive: [String] = []) -> Self {
        modified(self) {
            $0.spec.select(values, sensitive: sensitive)
            $0.spec.passthroughArguments = passthrough
        }
    }

    /// Selects `values` as the operation, with `operand` last: after `--` when it starts with a dash,
    /// which the tool would otherwise read as an option.
    func operation(_ values: [String], operand: String?) -> Self {
        guard let operand else { return operation(values) }
        return operand.hasPrefix("-") ? operation(values, passthrough: [operand]) : operation(values + [operand])
    }
}

extension ArgumentList {
    /// Appends `name` for `true` and `name=false` for `false`, for a flag whose tool default is
    /// `true`; `nil` appends nothing.
    mutating func explicitBool(_ name: String, _ value: Bool?) {
        switch value {
        case .some(true): append(name)
        case .some(false): append("\(name)=false")
        case .none: break
        }
    }

    /// Appends `name=value` once per value.
    mutating func repeatedEquals(_ name: String, _ values: [String]) {
        for value in values {
            append("\(name)=\(value)")
        }
    }

    /// Appends `name=value1,value2,…` when `values` is not empty.
    mutating func commaSeparated(_ name: String, _ values: [String]) {
        if !values.isEmpty {
            append("\(name)=\(values.joined(separator: ","))")
        }
    }

    /// Appends `name=value` in fixed notation when `value` is present.
    mutating func equalsOption(_ name: String, _ value: Double?) {
        if let value {
            append("\(name)=\(fixedNotation(value))")
        }
    }
}
