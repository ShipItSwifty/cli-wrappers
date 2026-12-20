import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the Expo CLI (`expo`), run through the project's package runner.
///
/// Expo apps without committed `ios/` and `android/` folders need `prebuild` before a native
/// build. Expo has no `--non-interactive` flag; set `CI=1` in the environment to suppress prompts.
///
/// ```swift
/// let prebuild = try await Expo(context: shell).prebuild(platform: .ios, clean: true).env("CI", "1").run()
/// let server = try await Expo(context: shell, runner: .pnpm).start(port: 8081).spawn()
/// ```
public struct Expo: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `expo` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - runner: How the CLI is started: a package runner, ``JSPackageRunner/direct(path:)`` for
    ///     the `expo` executable itself, or ``JSPackageRunner/custom(executable:arguments:)``.
    public init(context: ShellContext = ShellContext(), runner: JSPackageRunner = .npx) {
        self.spec = CommandSpec(executable: runner.executable, prefix: runner.prefix(cli: "expo"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `expo` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `expo` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Native projects

    /// **Mutating**: `expo prebuild [--platform <platform>] [--[no-]clean] [--no-install]`:
    /// generates the native projects.
    ///
    /// - Parameters:
    ///   - platform: The platform to generate; `nil` leaves Expo's default (all).
    ///   - clean: `true` deletes and regenerates the native folders (`--clean`), `false` applies
    ///     changes to the existing ones (`--no-clean`, recent Expo CLI versions only), and `nil`
    ///     leaves the Expo CLI's default.
    ///   - install: `false` passes `--no-install`, which skips installing npm packages and
    ///     CocoaPods.
    public func prebuild(platform: ExpoPrebuildPlatform? = nil, clean: Bool? = nil, install: Bool = true) -> Self {
        var args = ArgumentList(["prebuild"])
        args.option("--platform", platform?.rawValue)
        args.toggle("clean", clean)
        args.flag("--no-install", !install)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo run:ios [--configuration <name>] [--device <device>] [--no-bundler]`:
    /// builds the app, installs it, and launches it.
    ///
    /// Named `runIOS` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - device: The simulator or device name or UDID, or `generic` for a build-only run
    ///     (`--device`); `nil` leaves Expo's choice.
    ///   - configuration: The Xcode build configuration (`--configuration`); `nil` leaves Expo's
    ///     default (Debug).
    ///   - bundler: `false` passes `--no-bundler`, which skips starting the dev server.
    public func runIOS(device: String? = nil, configuration: NativeBuildMode? = nil, bundler: Bool = true) -> Self {
        var args = ArgumentList(["run:ios"])
        args.option("--configuration", configuration?.xcodeConfiguration)
        args.option("--device", device)
        args.flag("--no-bundler", !bundler)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo run:android [--variant <name>] [--device <device>] [--app-id <id>] [--no-bundler]`:
    /// builds the app, installs it, and launches it.
    ///
    /// Named `runAndroid` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - device: The emulator or device name (`--device`); `nil` leaves Expo's choice.
    ///   - variant: The Gradle build variant (`--variant`); `nil` leaves Expo's default (debug).
    ///   - package: The application id to launch after the build (`--app-id`).
    ///   - bundler: `false` passes `--no-bundler`, which skips starting the dev server.
    public func runAndroid(
        device: String? = nil,
        variant: NativeBuildMode? = nil,
        package: String? = nil,
        bundler: Bool = true
    ) -> Self {
        var args = ArgumentList(["run:android"])
        args.option("--variant", variant?.gradleVariant)
        args.option("--device", device)
        args.option("--app-id", package)
        args.flag("--no-bundler", !bundler)
        return operation(args.arguments)
    }

    // MARK: - Development

    /// `expo start [--port <port>] [--clear]`: the dev server. It never exits on its own, so spawn
    /// it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - port: The port the dev server listens on (`--port`); Expo defaults to 8081.
    ///   - clear: Clear the bundler cache first (`--clear`).
    public func start(port: Int? = nil, clear: Bool = false) -> Self {
        var args = ArgumentList(["start"])
        args.option("--port", port)
        args.flag("--clear", clear)
        return operation(args.arguments)
    }

    // MARK: - Export and inspection

    /// **Mutating**: `expo export [--platform <platform>…] [--output-dir <directory>]`: writes the
    /// static bundle for hosting.
    ///
    /// - Parameters:
    ///   - platforms: The platforms to export, one `--platform` each; empty leaves Expo's default
    ///     (all).
    ///   - outputDir: The directory to export into (`--output-dir`); Expo defaults to `dist`.
    public func export(platforms: [ExpoExportPlatform] = [], outputDir: String? = nil) -> Self {
        var args = ArgumentList(["export"])
        args.repeated("--platform", platforms.map(\.rawValue))
        args.option("--output-dir", outputDir)
        return operation(args.arguments)
    }

    /// `expo config [--full] [--json] [--type <type>]`: the evaluated app config.
    ///
    /// - Parameters:
    ///   - json: Print JSON instead of JavaScript object notation (`--json`).
    ///   - full: Include all project config data (`--full`).
    ///   - type: Which config to show (`--type`); `nil` leaves Expo's default.
    public func config(json: Bool = false, full: Bool = false, type: ExpoConfigType? = nil) -> Self {
        var args = ArgumentList(["config"])
        args.flag("--full", full)
        args.flag("--json", json)
        args.option("--type", type?.rawValue)
        return operation(args.arguments)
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

    /// Builds the raw `expo` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// A platform accepted by `expo prebuild --platform`.
public enum ExpoPrebuildPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ios`.
    case ios
    /// `android`.
    case android
    /// `all`: every native platform (Expo's default).
    case all
}

/// A platform accepted by `expo export --platform`.
public enum ExpoExportPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ios`.
    case ios
    /// `android`.
    case android
    /// `web`: needs web support configured in the app config.
    case web
    /// `all`: every platform the project supports (Expo's default).
    case all
}

/// A config type accepted by `expo config --type`.
public enum ExpoConfigType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `public`: the manifest used with over-the-air updates.
    case `public`
    /// `prebuild`: the config Expo Prebuild uses, including its async modifiers.
    case prebuild
    /// `introspect`: the subset of the prebuild config showing in-memory native changes, such as
    /// to `Info.plist` or `AndroidManifest.xml`.
    case introspect
}
