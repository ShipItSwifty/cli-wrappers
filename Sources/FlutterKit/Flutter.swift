import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `flutter` CLI: dependencies, builds for devices and simulators,
/// install and run, unit and integration tests, and inventory.
///
/// Every parameter defaults to Flutter's own default and emits nothing at that default, so
/// `build(.ipa())` is `flutter build ipa` and `devices()` is `flutter devices`.
///
/// ```swift
/// let dependencies = try await Flutter(context: shell).pubGet().run()
/// let app = try await Flutter(context: shell).build(.ios(mode: .debug, simulator: true)).run()
///
/// // Newline-delimited JSON events
/// let events = try await Flutter(context: shell).test(machine: true).run()
///
/// // fvm flutter pub get
/// let pinned = try await Flutter(context: shell, prefix: ["fvm"]).pubGet().run()
/// ```
public struct Flutter: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `flutter` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The `flutter` executable, resolved through `PATH` when it has no slash.
    ///   - prefix: A launcher command placed in front of `executablePath`, for a version manager
    ///     that hosts Flutter. Its first element is the program that runs:
    ///     `Flutter(prefix: ["fvm"])` runs `fvm flutter …`, and
    ///     `Flutter(prefix: ["mise", "exec", "--"])` runs `mise exec -- flutter …`. Empty, the
    ///     default, runs `executablePath` itself.
    public init(context: ShellContext = ShellContext(), executablePath: String = "flutter", prefix: [String] = []) {
        if let launcher = prefix.first {
            self.spec = CommandSpec(executable: launcher, prefix: Array(prefix.dropFirst()) + [executablePath], context: context)
        } else {
            self.spec = CommandSpec(executable: executablePath, context: context)
        }
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `flutter` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `flutter` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Project

    /// **Mutating**: `flutter pub get [--[no-]offline] [--enforce-lockfile]`.
    ///
    /// - Parameters:
    ///   - offline: `true` uses cached packages instead of the network (`--offline`), `false`
    ///     passes `--no-offline`, and `nil` leaves Flutter's default.
    ///   - enforceLockfile: Fail instead of changing `pubspec.lock` (`--enforce-lockfile`).
    public func pubGet(offline: Bool? = nil, enforceLockfile: Bool = false) -> Self {
        var args = ArgumentList(["pub", "get"])
        args.toggle("offline", offline)
        args.flag("--enforce-lockfile", enforceLockfile)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter clean`.
    public func clean() -> Self {
        operation(["clean"])
    }

    /// `flutter analyze` (static analysis).
    public func analyze() -> Self {
        operation(["analyze"])
    }

    // MARK: - Build

    /// **Mutating**: `flutter build <artifact> [artifact options] [--dart-define=<name>=<value>…] [--target <path>]`.
    ///
    /// Options that only some artifacts accept are part of that ``FlutterBuildTarget`` case, so a
    /// combination Flutter rejects, such as `--simulator` with `apk` or `--flavor` with `web`,
    /// does not compile.
    ///
    /// ```swift
    /// // flutter build ios --no-codesign: a compile check without signing
    /// let compileCheck = Flutter(context: shell).build(.ios(codesign: false))
    ///
    /// // flutter build ipa --flavor prod --export-options-plist=ExportOptions.plist
    /// let ipa = Flutter(context: shell).build(.ipa(flavor: "prod", export: .optionsPlist("ExportOptions.plist")))
    /// ```
    ///
    /// - Parameters:
    ///   - artifact: What to build, with the options that artifact accepts.
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered
    ///     in key order.
    public func build(_ artifact: FlutterBuildTarget, target: String? = nil, dartDefines: [String: String] = [:]) -> Self {
        var args = ArgumentList(["build"])
        args.append(contentsOf: artifact.arguments)
        args.append(contentsOf: Self.dartDefineArguments(dartDefines))
        args.option("--target", target)
        return operation(args.arguments)
    }

    // MARK: - Devices, install, run

    /// `flutter devices [--machine]`.
    ///
    /// - Parameter machine: Print JSON instead of the table (`--machine`).
    public func devices(machine: Bool = false) -> Self {
        var args = ArgumentList(["devices"])
        args.flag("--machine", machine)
        return operation(args.arguments)
    }

    /// `flutter emulators`.
    public func emulators() -> Self {
        operation(["emulators"])
    }

    /// **Mutating**: `flutter install -d <device> [--debug|--profile|--release] [--use-application-binary=<path>]`.
    ///
    /// - Parameters:
    ///   - device: The target device id or name (`-d`).
    ///   - mode: The build mode to install; `nil` leaves Flutter's default (release).
    ///   - useApplicationBinary: A prebuilt APK or IPA to install instead of building
    ///     (`--use-application-binary`).
    public func install(device: String, mode: FlutterBuildMode? = nil, useApplicationBinary: String? = nil) -> Self {
        var args = ArgumentList(["install", "-d", device])
        args.append(contentsOf: mode?.arguments ?? [])
        args.equalsOption("--use-application-binary", useApplicationBinary)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter run -d <device> [options]`: builds, installs, and launches the app.
    ///
    /// Named `runApp` because `run()` executes the command. `flutter run` stays attached to the
    /// app, so spawn it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - device: The target device id or name (`-d`).
    ///   - mode: The build mode; `nil` leaves Flutter's default (debug).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered
    ///     in key order.
    ///   - machine: Speak the JSON daemon protocol on stdin and stdout (`--machine`).
    public func runApp(
        device: String,
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        dartDefines: [String: String] = [:],
        machine: Bool = false
    ) -> Self {
        var args = ArgumentList(["run", "-d", device])
        args.append(contentsOf: mode?.arguments ?? [])
        args.option("--flavor", flavor)
        args.option("--target", target)
        args.append(contentsOf: Self.dartDefineArguments(dartDefines))
        args.flag("--machine", machine)
        return operation(args.arguments)
    }

    // MARK: - Test

    /// `flutter test [options] [paths]`: unit, widget, and integration tests.
    ///
    /// With `device`, Flutter builds the app and installs it on that device to run integration
    /// tests there, which **mutates** the device.
    ///
    /// ```swift
    /// // Unit and widget tests with coverage
    /// let unitTests = Flutter(context: shell).test(coverage: true)
    ///
    /// // integration_test on a device, as JSON events
    /// let integrationTests = Flutter(context: shell).test(paths: ["integration_test"], device: "emulator-5554", machine: true)
    /// ```
    ///
    /// - Parameters:
    ///   - paths: Test files or directories; with none, Flutter runs everything under `test/`.
    ///   - device: The device that runs integration tests (`-d`).
    ///   - machine: Print newline-delimited JSON events instead of the human-readable report
    ///     (`--machine`).
    ///   - coverage: Collect coverage into `coverage/lcov.info` (`--coverage`).
    ///   - name: A regular expression matching the names of tests to run (`--name`).
    ///   - flavor: A custom app flavor (`--flavor`).
    public func test(
        paths: [String] = [],
        device: String? = nil,
        machine: Bool = false,
        coverage: Bool = false,
        name: String? = nil,
        flavor: String? = nil
    ) -> Self {
        var args = ArgumentList(["test"])
        args.option("-d", device)
        args.flag("--machine", machine)
        args.flag("--coverage", coverage)
        args.option("--name", name)
        args.option("--flavor", flavor)
        args.append(contentsOf: paths)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter drive [--driver <path>] [--target <path>] -d <device> [mode]`: runs a
    /// `flutter_driver` test on the host against the app on a device.
    ///
    /// - Parameters:
    ///   - driver: The test file that runs on the host (`--driver`); Flutter derives it from
    ///     `target` when omitted.
    ///   - target: The Dart entry point that runs on the device (`--target`); Flutter defaults to
    ///     `lib/main.dart`.
    ///   - device: The target device id or name (`-d`).
    ///   - mode: The build mode; `nil` leaves Flutter's default (debug).
    public func drive(driver: String? = nil, target: String? = nil, device: String, mode: FlutterBuildMode? = nil) -> Self {
        var args = ArgumentList(["drive"])
        args.option("--driver", driver)
        args.option("--target", target)
        args.append(contentsOf: ["-d", device])
        args.append(contentsOf: mode?.arguments ?? [])
        return operation(args.arguments)
    }

    // MARK: - Toolchain

    /// `flutter --version [--machine]`.
    ///
    /// - Parameter machine: Print JSON (`--machine`).
    public func version(machine: Bool = false) -> Self {
        var args = ArgumentList(["--version"])
        args.flag("--machine", machine)
        return operation(args.arguments)
    }

    /// `flutter doctor [-v]`.
    ///
    /// - Parameter verbose: Show the full diagnostic detail (`-v`).
    public func doctor(verbose: Bool = false) -> Self {
        var args = ArgumentList(["doctor"])
        args.flag("-v", verbose)
        return operation(args.arguments)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the launcher `prefix` is kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `flutter` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }

    private static func dartDefineArguments(_ defines: [String: String]) -> [String] {
        sortedByKey(defines).map { "--dart-define=\($0.key)=\($0.value)" }
    }
}

/// What `flutter build` produces, with the options that artifact accepts.
///
/// Every payload parameter defaults to Flutter's own default and renders nothing at that default.
/// The shared ones mean the same for every artifact that takes them:
///
/// - `mode`: `--debug`, `--profile`, or `--release`; `nil` leaves Flutter's default (release, or
///   debug for an iOS simulator build).
/// - `flavor`: A custom app flavor (`--flavor`).
/// - `buildName`: Overrides the `pubspec.yaml` version name (`--build-name`).
/// - `buildNumber`: Overrides the `pubspec.yaml` build number (`--build-number`).
public enum FlutterBuildTarget: Sendable, Equatable, Hashable {
    /// `flutter build ios`: an iOS application bundle.
    ///
    /// - Parameters:
    ///   - simulator: `true` builds for the iOS Simulator (`--simulator`), `false` passes
    ///     `--no-simulator`, and `nil` leaves Flutter's default (a device build).
    ///   - codesign: `false` skips signing (`--no-codesign`), `true` passes `--codesign`, and `nil`
    ///     leaves Flutter's default (signed).
    ///   - configOnly: `true` updates the Xcode project configuration without building
    ///     (`--config-only`), `false` passes `--no-config-only`, and `nil` leaves Flutter's default.
    case ios(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        simulator: Bool? = nil,
        codesign: Bool? = nil,
        configOnly: Bool? = nil
    )

    /// `flutter build ipa`: an Xcode archive and an IPA for distribution.
    ///
    /// - Parameters:
    ///   - codesign: `false` builds an unsigned archive and no IPA (`--no-codesign`), `true` passes
    ///     `--codesign`, and `nil` leaves Flutter's default (signed).
    ///   - export: How the IPA is exported; `nil` leaves Flutter's default (App Store).
    case ipa(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        codesign: Bool? = nil,
        export: FlutterIPAExport? = nil
    )

    /// `flutter build apk`: an Android APK.
    ///
    /// - Parameter splitPerABI: Produce one APK per ABI (`--split-per-abi`).
    case apk(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        splitPerABI: Bool = false
    )

    /// `flutter build appbundle`: an Android App Bundle.
    case appbundle(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil
    )

    /// `flutter build ios-framework`: `.xcframework`s for embedding Flutter in an existing iOS
    /// project. It builds every build mode unless told otherwise, so it takes no `mode`.
    ///
    /// - Parameters:
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - output: The directory that receives the frameworks (`--output`); Flutter defaults to
    ///     `build/ios/framework`.
    case iosFramework(flavor: String? = nil, output: String? = nil)

    /// `flutter build macos`: a macOS desktop application.
    case macos(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil
    )

    /// `flutter build web`: a web application bundle. Flutter has no flavors for web builds.
    case web(mode: FlutterBuildMode? = nil, buildName: String? = nil, buildNumber: String? = nil)

    /// The arguments this artifact renders after `build`: the subcommand, then its options.
    public var arguments: [String] {
        switch self {
        case .ios(let mode, let flavor, let buildName, let buildNumber, let simulator, let codesign, let configOnly):
            var args = Self.app("ios", mode: mode, flavor: flavor, buildName: buildName, buildNumber: buildNumber)
            args.toggle("simulator", simulator)
            args.toggle("codesign", codesign)
            args.toggle("config-only", configOnly)
            return args.arguments
        case .ipa(let mode, let flavor, let buildName, let buildNumber, let codesign, let export):
            var args = Self.app("ipa", mode: mode, flavor: flavor, buildName: buildName, buildNumber: buildNumber)
            args.toggle("codesign", codesign)
            args.append(contentsOf: export?.arguments ?? [])
            return args.arguments
        case .apk(let mode, let flavor, let buildName, let buildNumber, let splitPerABI):
            var args = Self.app("apk", mode: mode, flavor: flavor, buildName: buildName, buildNumber: buildNumber)
            args.flag("--split-per-abi", splitPerABI)
            return args.arguments
        case .appbundle(let mode, let flavor, let buildName, let buildNumber):
            return Self.app("appbundle", mode: mode, flavor: flavor, buildName: buildName, buildNumber: buildNumber).arguments
        case .iosFramework(let flavor, let output):
            var args = ArgumentList(["ios-framework"])
            args.option("--flavor", flavor)
            args.equalsOption("--output", output)
            return args.arguments
        case .macos(let mode, let flavor, let buildName, let buildNumber):
            return Self.app("macos", mode: mode, flavor: flavor, buildName: buildName, buildNumber: buildNumber).arguments
        case .web(let mode, let buildName, let buildNumber):
            return Self.app("web", mode: mode, flavor: nil, buildName: buildName, buildNumber: buildNumber).arguments
        }
    }

    private static func app(
        _ subcommand: String,
        mode: FlutterBuildMode?,
        flavor: String?,
        buildName: String?,
        buildNumber: String?
    ) -> ArgumentList {
        var args = ArgumentList([subcommand])
        args.append(contentsOf: mode?.arguments ?? [])
        args.option("--flavor", flavor)
        args.equalsOption("--build-name", buildName)
        args.equalsOption("--build-number", buildNumber)
        return args
    }
}

/// How `flutter build ipa` exports the IPA. Flutter accepts one or the other, never both.
public enum FlutterIPAExport: Sendable, Equatable, Hashable {
    /// `--export-method <method>`: Flutter writes the export options for this distribution method.
    case method(FlutterExportMethod)
    /// `--export-options-plist=<path>`: an export options property list you provide. See
    /// `xcodebuild -h` for its keys.
    case optionsPlist(String)

    /// The arguments this export choice renders.
    public var arguments: [String] {
        switch self {
        case .method(let method): ["--export-method", method.rawValue]
        case .optionsPlist(let path): ["--export-options-plist=\(path)"]
        }
    }
}

/// How `flutter build ipa --export-method` distributes the IPA.
public enum FlutterExportMethod: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `app-store`: upload to the App Store (Flutter's default).
    case appStore = "app-store"
    /// `ad-hoc`: test on designated devices without registering them; needs a distribution
    /// certificate.
    case adHoc = "ad-hoc"
    /// `development`: test on devices registered with the developer account.
    case development
    /// `enterprise`: distribute through the Apple Developer Enterprise Program.
    case enterprise
}

/// Build modes accepted by `flutter build`, `install`, `run`, and `drive`.
public enum FlutterBuildMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--debug`.
    case debug
    /// `--profile`.
    case profile
    /// `--release`.
    case release

    /// The flag that selects this mode.
    public var arguments: [String] { ["--\(rawValue)"] }
}
