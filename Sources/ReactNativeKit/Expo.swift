import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the Expo CLI (`expo`), run through the project's package runner.
///
/// Expo apps without committed `ios/` / `android/` folders need `prebuild` before a native build.
/// Expo has no `--non-interactive` flag; set `CI=1` in the environment to suppress prompts.
///
/// ```swift
/// try await Expo(context: shell).prebuild(platform: .ios, clean: true).env("CI", "1").run()
/// ```
public struct Expo: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `expo` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - runner: How the CLI is started: a package runner, or ``JSPackageRunner/direct(path:)``
    ///     for the `expo` executable itself.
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

    /// **Mutating**: `expo prebuild [--platform <platform>] [--clean] [--no-install]`: generates the
    /// native projects.
    ///
    /// - Parameters:
    ///   - platform: The platforms to generate; `nil` leaves Expo's default (all).
    ///   - clean: Delete the native folders and regenerate them (`--clean`).
    ///   - install: `false` passes `--no-install`, which skips both the package install and `pod install`.
    public func prebuild(platform: ExpoPlatform? = nil, clean: Bool = false, install: Bool = true) -> Self {
        var args = ArgumentList(["prebuild"])
        args.option("--platform", platform?.rawValue)
        args.flag("--clean", clean)
        args.flag("--no-install", !install)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo run:ios [--configuration <name>] [--device <device>] [--no-bundler]`.
    ///
    /// - Parameters:
    ///   - device: The simulator or device name or identifier.
    ///   - configuration: The Xcode build configuration; `nil` leaves Expo's default (Debug).
    ///   - bundler: `false` passes `--no-bundler`, which skips starting the dev server.
    public func runIOS(device: String? = nil, configuration: NativeBuildMode? = nil, bundler: Bool = true) -> Self {
        var args = ArgumentList(["run:ios"])
        args.option("--configuration", configuration?.xcodeConfiguration)
        args.option("--device", device)
        args.flag("--no-bundler", !bundler)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo run:android [--variant <name>] [--device <device>] [--no-bundler]`.
    ///
    /// - Parameters:
    ///   - device: The emulator or device name.
    ///   - variant: The Gradle build variant; `nil` leaves Expo's default (debug).
    ///   - bundler: `false` passes `--no-bundler`, which skips starting the dev server.
    public func runAndroid(device: String? = nil, variant: NativeBuildMode? = nil, bundler: Bool = true) -> Self {
        var args = ArgumentList(["run:android"])
        args.option("--variant", variant?.gradleVariant)
        args.option("--device", device)
        args.flag("--no-bundler", !bundler)
        return operation(args.arguments)
    }

    /// `expo start [--port <port>] [--clear]`: the dev server. It never exits on its own, so spawn
    /// it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - port: The port the dev server listens on.
    ///   - clear: Clear the bundler cache first (`--clear`).
    public func start(port: Int? = nil, clear: Bool = false) -> Self {
        var args = ArgumentList(["start"])
        args.option("--port", port)
        args.flag("--clear", clear)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo export [--platform <platform>] [--output-dir <directory>]`: writes the
    /// static bundle for hosting.
    ///
    /// - Parameters:
    ///   - platform: The platforms to export; `nil` leaves Expo's default.
    ///   - outputDir: The directory to export into; Expo defaults to `dist`.
    public func export(platform: ExpoPlatform? = nil, outputDir: String? = nil) -> Self {
        var args = ArgumentList(["export"])
        args.option("--platform", platform?.rawValue)
        args.option("--output-dir", outputDir)
        return operation(args.arguments)
    }

    /// `expo config [--json]`: the evaluated app config.
    ///
    /// - Parameter json: Print JSON instead of the JavaScript object notation.
    public func config(json: Bool = false) -> Self {
        operation(["config"] + flag("--json", json))
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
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

/// A platform accepted by `expo prebuild --platform` and `expo export --platform`.
public struct ExpoPlatform: Sendable, Equatable, Hashable {
    /// The value passed after `--platform`.
    public let rawValue: String

    /// Creates a platform the static members do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `ios`.
    public static let ios = Self("ios")
    /// `android`.
    public static let android = Self("android")
    /// `web`; accepted by `export` only.
    public static let web = Self("web")
    /// `all`.
    public static let all = Self("all")
}
