import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `flutter` CLI: dependencies, builds for devices and simulators,
/// install/run, unit and integration tests, and inventory.
///
/// Every parameter defaults to Flutter's own default and emits nothing at that default, so
/// `build(.ipa())` is `flutter build ipa` and `devices()` is `flutter devices`.
///
/// ```swift
/// try await Flutter(context: shell).pubGet().run()
/// let app = try await Flutter(context: shell).build(.ios(simulator: true), mode: .debug).run()
///
/// // Newline-delimited JSON events
/// let events = try await Flutter(context: shell).test(machine: true).run()
/// ```
public struct Flutter: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `flutter` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    ///   - prefix: Arguments placed before every operation, for a version manager that hosts
    ///     Flutter: `Flutter(executablePath: "fvm", prefix: ["flutter"])` runs `fvm flutter …`.
    public init(context: ShellContext = ShellContext(), executablePath: String = "flutter", prefix: [String] = []) {
        self.spec = CommandSpec(executable: executablePath, prefix: prefix, context: context)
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
    ///   - offline: Use cached packages instead of the network; `nil` leaves Flutter's default.
    ///   - enforceLockfile: Fail when `pubspec.lock` would change.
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

    /// **Mutating**: `flutter build <artifact> [options]`.
    ///
    /// Options that exist for one artifact only are part of that ``FlutterBuildTarget`` case, so a
    /// combination Flutter rejects, such as `--simulator` with `apk`, does not compile.
    ///
    /// ```swift
    /// // flutter build ios --no-codesign: a compile check without signing
    /// Flutter(context: shell).build(.ios(codesign: false))
    ///
    /// // flutter build ipa --export-options-plist=ExportOptions.plist --flavor prod
    /// Flutter(context: shell).build(.ipa(exportOptionsPlist: "ExportOptions.plist"), flavor: "prod")
    /// ```
    ///
    /// - Parameters:
    ///   - artifact: What to build, with the options only that artifact accepts.
    ///   - mode: `--debug`, `--profile`, or `--release`; `nil` leaves Flutter's default (release).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`), e.g. `lib/main_prod.dart`.
    ///   - dartDefines: Compile-time constants (`--dart-define=<name>=<value>`), rendered in key order.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    public func build(
        _ artifact: FlutterBuildTarget,
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        dartDefines: [String: String] = [:],
        buildName: String? = nil,
        buildNumber: String? = nil
    ) -> Self {
        var args = ArgumentList(["build", artifact.subcommand])
        args.append(contentsOf: artifact.arguments)
        args.append(contentsOf: mode.map { [$0.flag] } ?? [])
        args.option("--flavor", flavor)
        args.append(contentsOf: Self.dartDefineArguments(dartDefines))
        args.option("--target", target)
        args.equalsOption("--build-name", buildName)
        args.equalsOption("--build-number", buildNumber)
        return operation(args.arguments)
    }

    // MARK: - Devices, install, run

    /// `flutter devices [--machine]`.
    ///
    /// - Parameter machine: Emit JSON instead of the table.
    public func devices(machine: Bool = false) -> Self {
        operation(["devices"] + flag("--machine", machine))
    }

    /// `flutter emulators`.
    public func emulators() -> Self {
        operation(["emulators"])
    }

    /// **Mutating**: `flutter install -d <device>`, optionally from a prebuilt binary.
    ///
    /// - Parameters:
    ///   - device: The target device id or name.
    ///   - mode: The build mode to install; `nil` leaves Flutter's default (release).
    ///   - useApplicationBinary: A prebuilt APK or app bundle to install instead of building
    ///     (`--use-application-binary=<path>`).
    public func install(device: String, mode: FlutterBuildMode? = nil, useApplicationBinary: String? = nil) -> Self {
        var args = ArgumentList(["install", "-d", device])
        args.append(contentsOf: mode.map { [$0.flag] } ?? [])
        args.equalsOption("--use-application-binary", useApplicationBinary)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter run -d <device>`.
    ///
    /// Named `runApp` because `run()` executes the command. `flutter run` stays attached to the
    /// app, so spawn it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - device: The target device id or name.
    ///   - mode: The build mode; `nil` leaves Flutter's default (debug).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`).
    ///   - dartDefines: Compile-time constants, rendered in key order.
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
        args.append(contentsOf: mode.map { [$0.flag] } ?? [])
        args.option("--flavor", flavor)
        args.option("--target", target)
        args.append(contentsOf: Self.dartDefineArguments(dartDefines))
        args.flag("--machine", machine)
        return operation(args.arguments)
    }

    // MARK: - Test

    /// `flutter test [paths] [-d <device>] [options]`: unit, widget, and integration tests.
    ///
    /// ```swift
    /// // Unit and widget tests
    /// Flutter(context: shell).test(coverage: true)
    ///
    /// // integration_test on a device, as JSON events
    /// Flutter(context: shell).test(paths: ["integration_test"], device: "emulator-5554", machine: true)
    /// ```
    ///
    /// - Parameters:
    ///   - paths: Test files or directories; with none, Flutter runs everything under `test/`.
    ///   - device: The device that runs integration tests (`-d`).
    ///   - machine: Emit newline-delimited JSON events instead of the human-readable report.
    ///   - coverage: Collect coverage into `coverage/lcov.info`.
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
        var args = ArgumentList(["test"] + paths)
        args.option("-d", device)
        args.flag("--machine", machine)
        args.flag("--coverage", coverage)
        args.option("--name", name)
        args.option("--flavor", flavor)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter drive --driver <driver> --target <target> -d <device>`.
    ///
    /// - Parameters:
    ///   - driver: The test file that runs on the host.
    ///   - target: The Dart entry point that runs on the device.
    ///   - device: The target device id or name.
    ///   - mode: The build mode; `nil` leaves Flutter's default (debug).
    public func drive(driver: String, target: String, device: String, mode: FlutterBuildMode? = nil) -> Self {
        var args = ArgumentList(["drive", "--driver", driver, "--target", target, "-d", device])
        args.append(contentsOf: mode.map { [$0.flag] } ?? [])
        return operation(args.arguments)
    }

    // MARK: - Toolchain

    /// `flutter --version [--machine]`.
    ///
    /// - Parameter machine: Emit JSON.
    public func version(machine: Bool = false) -> Self {
        operation(["--version"] + flag("--machine", machine))
    }

    /// `flutter doctor [-v]`.
    public func doctor(verbose: Bool = false) -> Self {
        operation(["doctor"] + flag("-v", verbose))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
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

/// What `flutter build` produces, with the options only that artifact accepts.
public enum FlutterBuildTarget: Sendable, Equatable, Hashable {
    /// `flutter build ios`: an iOS application bundle.
    ///
    /// - Parameters:
    ///   - simulator: Build for the iOS Simulator (`--simulator` / `--no-simulator`).
    ///   - codesign: Sign the bundle (`--codesign` / `--no-codesign`).
    ///   - configOnly: Update the project configuration without building (`--config-only` /
    ///     `--no-config-only`).
    case ios(simulator: Bool? = nil, codesign: Bool? = nil, configOnly: Bool? = nil)

    /// `flutter build ipa`: an archive and IPA for distribution.
    ///
    /// - Parameters:
    ///   - codesign: Sign the archive (`--codesign` / `--no-codesign`).
    ///   - exportMethod: How the IPA is distributed (`--export-method`).
    ///   - exportOptionsPlist: An export options property list (`--export-options-plist=<path>`).
    case ipa(codesign: Bool? = nil, exportMethod: FlutterExportMethod? = nil, exportOptionsPlist: String? = nil)

    /// `flutter build apk`: an Android APK.
    ///
    /// - Parameter splitPerABI: Produce one APK per ABI (`--split-per-abi`).
    case apk(splitPerABI: Bool = false)

    /// `flutter build appbundle`: an Android App Bundle.
    case appbundle

    /// `flutter build ios-framework`: `.xcframework`s for embedding in an existing iOS project.
    case iosFramework

    /// `flutter build macos`: a macOS desktop application.
    case macos

    /// `flutter build web`: a web application bundle.
    case web

    /// The `flutter build` subcommand name.
    public var subcommand: String {
        switch self {
        case .ios: "ios"
        case .ipa: "ipa"
        case .apk: "apk"
        case .appbundle: "appbundle"
        case .iosFramework: "ios-framework"
        case .macos: "macos"
        case .web: "web"
        }
    }

    /// The options this artifact adds after the subcommand.
    public var arguments: [String] {
        var args = ArgumentList()
        switch self {
        case .ios(let simulator, let codesign, let configOnly):
            args.toggle("simulator", simulator)
            args.toggle("codesign", codesign)
            args.toggle("config-only", configOnly)
        case .ipa(let codesign, let exportMethod, let exportOptionsPlist):
            args.toggle("codesign", codesign)
            args.option("--export-method", exportMethod?.rawValue)
            args.equalsOption("--export-options-plist", exportOptionsPlist)
        case .apk(let splitPerABI):
            args.flag("--split-per-abi", splitPerABI)
        case .appbundle, .iosFramework, .macos, .web:
            break
        }
        return args.arguments
    }
}

/// How `flutter build ipa --export-method` distributes the IPA.
public enum FlutterExportMethod: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `app-store`: upload to the App Store (Flutter's default).
    case appStore = "app-store"
    /// `ad-hoc`: test on designated devices.
    case adHoc = "ad-hoc"
    /// `development`: test on registered development devices.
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
    public var flag: String { "--\(rawValue)" }
}
