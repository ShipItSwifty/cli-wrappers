import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the React Native community CLI (`react-native`), run through the project's
/// package runner.
///
/// ```swift
/// let app = try await ReactNative(context: shell).runIOS(device: .simulator("iPhone 16"), mode: .debug).run()
/// let metro = try await ReactNative(context: shell, runner: .yarn).start(port: 8081).spawn()
/// ```
public struct ReactNative: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `react-native` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - runner: How the CLI is started: a package runner, ``JSPackageRunner/direct(path:)`` for
    ///     the `react-native` executable itself, or
    ///     ``JSPackageRunner/custom(executable:arguments:)``.
    public init(context: ShellContext = ShellContext(), runner: JSPackageRunner = .npx) {
        self.spec = CommandSpec(executable: runner.executable, prefix: runner.prefix(cli: "react-native"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `react-native` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `react-native` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Build

    /// **Mutating**: `react-native build-ios [--mode <configuration>] [--scheme <scheme>]`.
    ///
    /// - Parameters:
    ///   - mode: The Xcode build configuration (`--mode`); `nil` leaves the CLI's default.
    ///   - scheme: The Xcode scheme to build (`--scheme`).
    public func buildIOS(mode: NativeBuildMode? = nil, scheme: String? = nil) -> Self {
        var args = ArgumentList(["build-ios"])
        args.option("--mode", mode?.xcodeConfiguration)
        args.option("--scheme", scheme)
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native build-android [--mode <variant>] [--tasks <task>,…]`.
    ///
    /// - Parameters:
    ///   - mode: The Gradle build variant (`--mode`); `nil` leaves the CLI's default (debug).
    ///   - tasks: Gradle tasks to run instead of the CLI's default, joined with commas into one
    ///     `--tasks`; empty leaves the default.
    public func buildAndroid(mode: NativeBuildMode? = nil, tasks: [String] = []) -> Self {
        var args = ArgumentList(["build-android"])
        args.option("--mode", mode?.gradleVariant)
        args.option("--tasks", tasks.isEmpty ? nil : tasks.joined(separator: ","))
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native bundle [--platform <platform>] --entry-file <path> --bundle-output <path> [options]`:
    /// writes the JavaScript bundle and its assets for an offline build.
    ///
    /// - Parameters:
    ///   - platform: The platform to bundle for (`--platform`); `nil` leaves the CLI's default
    ///     (iOS).
    ///   - entryFile: The root JavaScript file, such as `index.js` (`--entry-file`).
    ///   - bundleOutput: Where to write the bundle (`--bundle-output`).
    ///   - assetsDest: The directory that receives the assets the bundle references
    ///     (`--assets-dest`).
    ///   - dev: `--dev true|false`; `nil` leaves the CLI's default (a development bundle).
    ///   - minify: `--minify true|false`; `nil` leaves the CLI's default, which minifies only when
    ///     `dev` is `false`.
    public func bundle(
        platform: ReactNativePlatform? = nil,
        entryFile: String,
        bundleOutput: String,
        assetsDest: String? = nil,
        dev: Bool? = nil,
        minify: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["bundle"])
        args.option("--platform", platform?.rawValue)
        args.option("--entry-file", entryFile)
        args.option("--bundle-output", bundleOutput)
        args.option("--assets-dest", assetsDest)
        args.trueFalse("--dev", dev)
        args.trueFalse("--minify", minify)
        return operation(args.arguments)
    }

    // MARK: - Run

    /// **Mutating**: `react-native run-ios [options]`: builds the app, installs it on a simulator or
    /// device, and launches it.
    ///
    /// Named `runIOS` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - device: The simulator or device to run on; `nil` leaves the CLI's choice.
    ///   - mode: The Xcode build configuration (`--mode`); `nil` leaves the CLI's default.
    ///   - scheme: The Xcode scheme to build (`--scheme`).
    ///   - packager: `false` passes `--no-packager`, which skips starting Metro.
    public func runIOS(
        device: ReactNativeIOSDevice? = nil,
        mode: NativeBuildMode? = nil,
        scheme: String? = nil,
        packager: Bool = true
    ) -> Self {
        var args = ArgumentList(["run-ios"])
        args.option("--mode", mode?.xcodeConfiguration)
        args.append(contentsOf: device?.arguments ?? [])
        args.option("--scheme", scheme)
        args.flag("--no-packager", !packager)
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native run-android [options]`: builds the app, installs it on an
    /// emulator or device, and launches it.
    ///
    /// Named `runAndroid` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - device: The emulator or device name or serial (`--device`); `nil` leaves the CLI's
    ///     choice.
    ///   - mode: The Gradle build variant (`--mode`); `nil` leaves the CLI's default (debug).
    ///   - package: The application id to launch after the build (`--appId`).
    ///   - packager: `false` passes `--no-packager`, which skips starting Metro.
    public func runAndroid(
        device: String? = nil,
        mode: NativeBuildMode? = nil,
        package: String? = nil,
        packager: Bool = true
    ) -> Self {
        var args = ArgumentList(["run-android"])
        args.option("--mode", mode?.gradleVariant)
        args.option("--device", device)
        args.option("--appId", package)
        args.flag("--no-packager", !packager)
        return operation(args.arguments)
    }

    /// `react-native start [--port <port>] [--reset-cache]`: the Metro dev server. It never exits
    /// on its own, so spawn it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - port: The port Metro listens on (`--port`); the CLI defaults to 8081.
    ///   - resetCache: Discard Metro's transform cache first (`--reset-cache`).
    public func start(port: Int? = nil, resetCache: Bool = false) -> Self {
        var args = ArgumentList(["start"])
        args.option("--port", port)
        args.flag("--reset-cache", resetCache)
        return operation(args.arguments)
    }

    // MARK: - Inspection

    /// `react-native config`: JSON describing the native projects and dependencies.
    public func config() -> Self {
        operation(["config"])
    }

    /// `react-native doctor`.
    public func doctor() -> Self {
        operation(["doctor"])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the runner's arguments are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `react-native` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// A platform accepted by `react-native bundle --platform`.
///
/// The CLI documents `ios` and `android`; out-of-tree platforms add their own names.
public struct ReactNativePlatform: Sendable, Equatable, Hashable {
    /// The value passed after `--platform`.
    public let rawValue: String

    /// Creates a platform the static members do not model, such as an out-of-tree platform.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `ios`.
    public static let ios = Self("ios")
    /// `android`.
    public static let android = Self("android")
}

/// Which simulator or device `react-native run-ios` targets.
public enum ReactNativeIOSDevice: Sendable, Equatable, Hashable {
    /// `--simulator <name>`: a simulator by name, optionally with its iOS version in parentheses,
    /// such as `iPhone 16 (18.2)`.
    case simulator(String)
    /// `--udid <udid>`: a simulator or device by UDID.
    case udid(String)
    /// `--device <name>`: a physical device by name.
    case device(String)

    /// The arguments this selector renders.
    public var arguments: [String] {
        switch self {
        case .simulator(let name): ["--simulator", name]
        case .udid(let udid): ["--udid", udid]
        case .device(let name): ["--device", name]
        }
    }
}
