import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `flutter` CLI: dependencies, builds for devices and simulators,
/// install and run, unit and integration tests, and inventory.
///
/// Every parameter defaults to Flutter's own default and emits nothing at that default, so
/// `build(.ipa())` is `flutter build ipa` and `devices()` is `flutter devices`.
///
/// The global options (``verbose(_:)``, ``suppressAnalytics(_:)``, ``color(_:)``,
/// ``versionCheck(_:)``) stay configured when another operation is selected, in either call order,
/// and render before the subcommand. Options that belong to one subcommand are parameters of its
/// method.
///
/// ```swift
/// let dependencies = try await Flutter(context: shell).pubGet().run()
/// let app = try await Flutter(context: shell).build(.ios(mode: .debug, simulator: true)).run()
///
/// // Newline-delimited JSON events
/// let events = try await Flutter(context: shell).test(machine: true).run()
///
/// // fvm flutter pub get
/// let pinned = try await Flutter(context: shell, launcher: ["fvm"]).pubGet().run()
/// ```
public struct Flutter: RunnableCommandFamily {
    private var spec: CommandSpec
    private var isVerbose = false
    private var isAnalyticsSuppressed = false
    private var colorEnabled: Bool?
    private var versionCheckEnabled: Bool?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `flutter` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The `flutter` executable, resolved through `PATH` when it has no slash.
    ///     With a `launcher`, it is the first argument the launcher receives.
    ///   - launcher: A command placed in front of `executablePath`, for a version manager that
    ///     hosts Flutter. Its first element is the program that runs:
    ///     `Flutter(launcher: ["fvm"])` runs `fvm flutter …`, and
    ///     `Flutter(launcher: ["mise", "exec", "--"])` runs `mise exec -- flutter …`. Empty, the
    ///     default, runs `executablePath` itself. SwiftyShell's `.executable(_:)` replaces the
    ///     program that runs, which is the launcher's first element (`fvm`) when there is one, not
    ///     `flutter`.
    public init(context: ShellContext = ShellContext(), executablePath: String = "flutter", launcher: [String] = []) {
        if let program = launcher.first {
            self.spec = CommandSpec(executable: program, prefix: Array(launcher.dropFirst()) + [executablePath], context: context)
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

    // MARK: - Global options

    /// `--verbose`: noisy logging, including every shell command Flutter runs. With ``doctor(androidLicenses:)``
    /// it shows the full diagnostic detail.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    /// `--suppress-analytics`: sends no analytics for this invocation.
    public func suppressAnalytics(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isAnalyticsSuppressed = enabled }
    }

    /// `--color` or `--no-color`: terminal colors; `nil` leaves Flutter's default, which detects
    /// the terminal.
    public func color(_ enabled: Bool?) -> Self {
        modified(self) { $0.colorEnabled = enabled }
    }

    /// `--version-check` or `--no-version-check`: whether Flutter checks for updates while the
    /// command runs; `nil` leaves Flutter's default (on).
    public func versionCheck(_ enabled: Bool?) -> Self {
        modified(self) { $0.versionCheckEnabled = enabled }
    }

    // MARK: - Project

    /// **Mutating**: `flutter pub get`: resolves the project's dependencies.
    ///
    /// - Parameters:
    ///   - offline: `true` uses cached packages instead of the network (`--offline`), `false`
    ///     passes `--no-offline`, and `nil` leaves Flutter's default.
    ///   - enforceLockfile: Fail instead of changing `pubspec.lock` (`--enforce-lockfile`).
    ///   - dryRun: Report what would change without changing it (`--dry-run`).
    ///   - precompile: Build executables of immediate dependencies (`--precompile`).
    ///   - example: `false` skips the `example/` package (`--no-example`).
    public func pubGet(
        offline: Bool? = nil,
        enforceLockfile: Bool = false,
        dryRun: Bool = false,
        precompile: Bool? = nil,
        example: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["pub", "get"])
        args.toggle("offline", offline)
        args.flag("--enforce-lockfile", enforceLockfile)
        args.flag("--dry-run", dryRun)
        args.toggle("precompile", precompile)
        args.toggle("example", example)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter pub upgrade [<packages>…]`: upgrades dependencies to the latest
    /// versions `pubspec.yaml` allows; every dependency when `packages` is empty.
    ///
    /// - Parameters:
    ///   - packages: The dependencies to upgrade.
    ///   - offline: `true` uses cached packages (`--offline`), `false` passes `--no-offline`.
    ///   - dryRun: Report what would change without changing it (`--dry-run`).
    ///   - precompile: Build executables of immediate dependencies (`--precompile`).
    ///   - tighten: Raise the lower bounds in `pubspec.yaml` to the resolved versions
    ///     (`--tighten`).
    ///   - unlockTransitive: Also upgrade the transitive dependencies of `packages`
    ///     (`--unlock-transitive`).
    ///   - majorVersions: Upgrade to the latest resolvable versions and rewrite `pubspec.yaml`
    ///     (`--major-versions`).
    ///   - example: `false` skips the `example/` package (`--no-example`).
    public func pubUpgrade(
        _ packages: [String] = [],
        offline: Bool? = nil,
        dryRun: Bool = false,
        precompile: Bool? = nil,
        tighten: Bool = false,
        unlockTransitive: Bool = false,
        majorVersions: Bool = false,
        example: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["pub", "upgrade"])
        args.toggle("offline", offline)
        args.flag("--dry-run", dryRun)
        args.toggle("precompile", precompile)
        args.flag("--tighten", tighten)
        args.flag("--unlock-transitive", unlockTransitive)
        args.flag("--major-versions", majorVersions)
        args.toggle("example", example)
        args.append(contentsOf: packages)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter pub downgrade [<packages>…]`: downgrades dependencies to the oldest
    /// versions `pubspec.yaml` allows; every dependency when `packages` is empty.
    ///
    /// - Parameters:
    ///   - packages: The dependencies to downgrade.
    ///   - offline: `true` uses cached packages (`--offline`), `false` passes `--no-offline`.
    ///   - dryRun: Report what would change without changing it (`--dry-run`).
    ///   - tighten: Raise the lower bounds in `pubspec.yaml` to the resolved versions
    ///     (`--tighten`).
    ///   - example: `false` skips the `example/` package (`--no-example`).
    public func pubDowngrade(
        _ packages: [String] = [],
        offline: Bool? = nil,
        dryRun: Bool = false,
        tighten: Bool = false,
        example: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["pub", "downgrade"])
        args.toggle("offline", offline)
        args.flag("--dry-run", dryRun)
        args.flag("--tighten", tighten)
        args.toggle("example", example)
        args.append(contentsOf: packages)
        return operation(args.arguments)
    }

    /// `flutter pub outdated`: lists dependencies that have newer versions.
    ///
    /// - Parameters:
    ///   - json: Print JSON (`--json`).
    ///   - dependencyOverrides: `false` ignores `dependency_overrides`
    ///     (`--no-dependency-overrides`).
    ///   - devDependencies: `false` ignores dev dependencies (`--no-dev-dependencies`).
    ///   - prereleases: Include prereleases as the latest version (`--prereleases`).
    ///   - showAll: Include dependencies that are already up to date (`--show-all`).
    ///   - transitive: `false` hides transitive dependencies (`--no-transitive`).
    public func pubOutdated(
        json: Bool = false,
        dependencyOverrides: Bool? = nil,
        devDependencies: Bool? = nil,
        prereleases: Bool? = nil,
        showAll: Bool? = nil,
        transitive: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["pub", "outdated"])
        args.flag("--json", json)
        args.toggle("dependency-overrides", dependencyOverrides)
        args.toggle("dev-dependencies", devDependencies)
        args.toggle("prereleases", prereleases)
        args.toggle("show-all", showAll)
        args.toggle("transitive", transitive)
        return operation(args.arguments)
    }

    /// `flutter pub deps`: prints the dependency graph.
    ///
    /// - Parameters:
    ///   - style: The output layout (`--style`); `nil` leaves the tool's default, a tree.
    ///   - dev: `false` leaves out dev dependencies (`--no-dev`).
    ///   - executables: List the executables the dependencies provide instead (`--executables`).
    ///   - json: Print JSON (`--json`).
    public func pubDeps(style: FlutterPubDepsStyle? = nil, dev: Bool? = nil, executables: Bool = false, json: Bool = false) -> Self {
        var args = ArgumentList(["pub", "deps"])
        args.equalsOption("--style", style?.rawValue)
        args.toggle("dev", dev)
        args.flag("--executables", executables)
        args.flag("--json", json)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter pub add <packages>…`: adds dependencies to `pubspec.yaml`.
    ///
    /// - Parameters:
    ///   - packages: The dependencies, each `[<section>:]<package>[@<descriptor>]`, for example
    ///     `dev:test` or `http@^1.2.0`.
    ///   - offline: `true` uses cached packages (`--offline`), `false` passes `--no-offline`.
    ///   - dryRun: Report what would change without changing it (`--dry-run`).
    ///   - precompile: Build executables of immediate dependencies (`--precompile`).
    ///   - example: `false` skips the `example/` package (`--no-example`).
    public func pubAdd(
        _ packages: [String], offline: Bool? = nil, dryRun: Bool = false, precompile: Bool? = nil, example: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["pub", "add"])
        args.toggle("offline", offline)
        args.flag("--dry-run", dryRun)
        args.toggle("precompile", precompile)
        args.toggle("example", example)
        args.append(contentsOf: packages)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter pub remove <packages>…`: removes dependencies from `pubspec.yaml`.
    ///
    /// - Parameters:
    ///   - packages: The dependencies to remove.
    ///   - offline: `true` uses cached packages (`--offline`), `false` passes `--no-offline`.
    ///   - dryRun: Report what would change without changing it (`--dry-run`).
    ///   - precompile: Build executables of immediate dependencies (`--precompile`).
    ///   - example: `false` skips the `example/` package (`--no-example`).
    public func pubRemove(
        _ packages: [String], offline: Bool? = nil, dryRun: Bool = false, precompile: Bool? = nil, example: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["pub", "remove"])
        args.toggle("offline", offline)
        args.flag("--dry-run", dryRun)
        args.toggle("precompile", precompile)
        args.toggle("example", example)
        args.append(contentsOf: packages)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter clean [--scheme <scheme>]`: deletes `build/` and `.dart_tool/`.
    ///
    /// - Parameter scheme: Clean only this Xcode scheme (`--scheme`).
    public func clean(scheme: String? = nil) -> Self {
        var args = ArgumentList(["clean"])
        args.option("--scheme", scheme)
        return operation(args.arguments)
    }

    /// `flutter analyze`: static analysis of the project's Dart code.
    ///
    /// `watch` keeps running until stopped, so spawn the command instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - currentPackage: `false` skips the current project (`--no-current-package`).
    ///   - watch: Analyze continuously as files change (`--watch`).
    ///   - write: Also write the results to this file (`--write`).
    ///   - suggestions: Show suggestions about the project (`--suggestions`).
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - congratulate: `false` prints nothing when there are no issues (`--no-congratulate`).
    ///   - fatalInfos: `false` stops treating info-level issues as fatal (`--no-fatal-infos`).
    ///   - fatalWarnings: `false` stops treating warnings as fatal (`--no-fatal-warnings`).
    public func analyze(
        currentPackage: Bool? = nil,
        watch: Bool = false,
        write: String? = nil,
        suggestions: Bool? = nil,
        pub: Bool? = nil,
        congratulate: Bool? = nil,
        fatalInfos: Bool? = nil,
        fatalWarnings: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["analyze"])
        args.toggle("current-package", currentPackage)
        args.flag("--watch", watch)
        args.equalsOption("--write", write)
        args.toggle("suggestions", suggestions)
        args.toggle("pub", pub)
        args.toggle("congratulate", congratulate)
        args.toggle("fatal-infos", fatalInfos)
        args.toggle("fatal-warnings", fatalWarnings)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter create [options] <path>`: creates a project in `path`.
    ///
    /// A path that starts with a dash is rendered after `--`.
    ///
    /// - Parameters:
    ///   - path: The directory the project is created in.
    ///   - template: The project type (`--template`); `nil` leaves Flutter's default, an app.
    ///   - org: The organization in reverse domain notation (`--org`), such as `com.example`.
    ///   - projectName: The Dart package name (`--project-name`); Flutter derives it from `path`.
    ///   - description: The `pubspec.yaml` description (`--description`).
    ///   - platforms: The platform folders to generate (`--platforms`), comma-separated; empty
    ///     leaves Flutter's default.
    ///   - androidLanguage: The language for Android code (`--android-language`).
    ///   - empty: Create a minimal app without comments (`--empty`).
    ///   - pub: `false` skips `flutter pub get` after creating (`--no-pub`).
    ///   - offline: Run that `flutter pub get` offline (`--offline`).
    ///   - overwrite: Overwrite existing files (`--overwrite`).
    public func create(
        _ path: String,
        template: FlutterCreateTemplate? = nil,
        org: String? = nil,
        projectName: String? = nil,
        description: String? = nil,
        platforms: [FlutterCreatePlatform] = [],
        androidLanguage: FlutterAndroidLanguage? = nil,
        empty: Bool? = nil,
        pub: Bool? = nil,
        offline: Bool? = nil,
        overwrite: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["create"])
        args.equalsOption("--template", template?.rawValue)
        args.equalsOption("--org", org)
        args.equalsOption("--project-name", projectName)
        args.equalsOption("--description", description)
        args.list("--platforms", platforms.map(\.rawValue))
        args.equalsOption("--android-language", androidLanguage?.rawValue)
        args.toggle("empty", empty)
        args.toggle("pub", pub)
        args.toggle("offline", offline)
        args.toggle("overwrite", overwrite)
        return operation(args.arguments, operands: [path])
    }

    /// **Mutating**: `flutter gen-l10n`: generates the localizations for the project. With no
    /// parameters, Flutter reads `l10n.yaml`.
    ///
    /// The deprecated `--synthetic-package` flag is not modelled.
    ///
    /// - Parameters:
    ///   - arbDir: The directory of the template and translated ARB files (`--arb-dir`).
    ///   - templateArbFile: The template ARB file (`--template-arb-file`).
    ///   - outputDir: The directory the classes are written to (`--output-dir`).
    ///   - outputLocalizationFile: The file name of the generated classes
    ///     (`--output-localization-file`).
    ///   - outputClass: The generated class name (`--output-class`).
    ///   - untranslatedMessagesFile: A file listing untranslated messages
    ///     (`--untranslated-messages-file`).
    ///   - preferredSupportedLocales: Locales listed first, one `--preferred-supported-locales`
    ///     each, in order.
    ///   - header: A header prepended to the generated files (`--header`).
    ///   - headerFile: A file in `arbDir` whose contents are prepended (`--header-file`).
    ///   - useDeferredLoading: Import locales as deferred, for web (`--use-deferred-loading`).
    ///   - genInputsAndOutputsList: A directory that receives a JSON list of the inputs and
    ///     outputs (`--gen-inputs-and-outputs-list`).
    ///   - projectDir: The project root (`--project-dir`).
    ///   - requiredResourceAttributes: Require a resource attribute for every resource id
    ///     (`--required-resource-attributes`).
    ///   - nullableGetter: `false` makes the localizations getter non-nullable
    ///     (`--no-nullable-getter`).
    ///   - format: Run `dart format` on the generated files (`--format`).
    ///   - useEscaping: Treat `'` as an escape in messages (`--use-escaping`).
    ///   - suppressWarnings: Suppress every warning (`--suppress-warnings`).
    ///   - relaxSyntax: Treat a lone `{` as text (`--relax-syntax`).
    ///   - useNamedParameters: Generate named parameters (`--use-named-parameters`).
    public func genL10n(
        arbDir: String? = nil,
        templateArbFile: String? = nil,
        outputDir: String? = nil,
        outputLocalizationFile: String? = nil,
        outputClass: String? = nil,
        untranslatedMessagesFile: String? = nil,
        preferredSupportedLocales: [String] = [],
        header: String? = nil,
        headerFile: String? = nil,
        useDeferredLoading: Bool? = nil,
        genInputsAndOutputsList: String? = nil,
        projectDir: String? = nil,
        requiredResourceAttributes: Bool? = nil,
        nullableGetter: Bool? = nil,
        format: Bool? = nil,
        useEscaping: Bool? = nil,
        suppressWarnings: Bool? = nil,
        relaxSyntax: Bool? = nil,
        useNamedParameters: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["gen-l10n"])
        args.equalsOption("--arb-dir", arbDir)
        args.equalsOption("--template-arb-file", templateArbFile)
        args.equalsOption("--output-dir", outputDir)
        args.equalsOption("--output-localization-file", outputLocalizationFile)
        args.equalsOption("--output-class", outputClass)
        args.equalsOption("--untranslated-messages-file", untranslatedMessagesFile)
        args.repeatedEquals("--preferred-supported-locales", preferredSupportedLocales)
        args.equalsOption("--header", header)
        args.equalsOption("--header-file", headerFile)
        args.toggle("use-deferred-loading", useDeferredLoading)
        args.equalsOption("--gen-inputs-and-outputs-list", genInputsAndOutputsList)
        args.equalsOption("--project-dir", projectDir)
        args.toggle("required-resource-attributes", requiredResourceAttributes)
        args.toggle("nullable-getter", nullableGetter)
        args.toggle("format", format)
        args.toggle("use-escaping", useEscaping)
        args.toggle("suppress-warnings", suppressWarnings)
        args.toggle("relax-syntax", relaxSyntax)
        args.toggle("use-named-parameters", useNamedParameters)
        return operation(args.arguments)
    }

    // MARK: - Build

    /// **Mutating**: `flutter build <artifact> [options]`.
    ///
    /// Options that only some artifacts accept are parameters of that ``FlutterBuildTarget``
    /// factory, so a combination Flutter rejects, such as `--simulator` with `apk` or `--flavor`
    /// with `web`, does not compile.
    ///
    /// ```swift
    /// // flutter build ios --no-codesign: a compile check without signing
    /// let compileCheck = Flutter(context: shell).build(.ios(codesign: false))
    ///
    /// // flutter build ipa --flavor prod --export-options-plist=ExportOptions.plist
    /// let ipa = Flutter(context: shell).build(.ipa(flavor: "prod", export: .optionsPlist("ExportOptions.plist")))
    /// ```
    ///
    /// - Parameter artifact: What to build, with the options that artifact accepts.
    public func build(_ artifact: FlutterBuildTarget) -> Self {
        operation(["build"] + artifact.arguments)
    }

    // MARK: - Devices, install, run

    /// `flutter devices`: lists connected devices.
    ///
    /// - Parameters:
    ///   - machine: Print JSON instead of the table (`--machine`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    public func devices(machine: Bool = false, deviceTimeout: Int? = nil, deviceConnection: FlutterDeviceConnection? = nil) -> Self {
        var args = ArgumentList(["devices"])
        args.flag("--machine", machine)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
        return operation(args.arguments)
    }

    /// `flutter emulators`: lists the available emulators and simulators.
    public func emulators() -> Self {
        operation(["emulators"])
    }

    /// **Mutating**: `flutter emulators --launch <device> [--cold]`: boots an emulator or
    /// simulator.
    ///
    /// - Parameters:
    ///   - device: The full or partial emulator id (`--launch`).
    ///   - cold: Cold boot an Android emulator (`--cold`).
    public func launchEmulator(device: String, cold: Bool = false) -> Self {
        var args = ArgumentList(["emulators", "--launch", device])
        args.flag("--cold", cold)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter emulators --create [--name <name>]`: creates an Android emulator
    /// based on a Pixel device.
    ///
    /// - Parameter name: The new emulator's name (`--name`).
    public func createEmulator(name: String? = nil) -> Self {
        var args = ArgumentList(["emulators", "--create"])
        args.option("--name", name)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter install [-d <device>] [options]`: installs the app.
    ///
    /// - Parameters:
    ///   - device: The target device id or name (`-d`); `nil` lets Flutter choose. With several
    ///     devices connected, Flutter prompts when stdin is a terminal and fails otherwise.
    ///   - mode: The build mode to install; `nil` leaves Flutter's default (release).
    ///   - useApplicationBinary: A prebuilt APK or IPA to install instead of building
    ///     (`--use-application-binary`).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - uninstallOnly: Only uninstall the app if it is on the device (`--uninstall-only`).
    ///   - deviceUser: The Android user or work profile id (`--device-user`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    public func install(
        device: String? = nil,
        mode: FlutterBuildMode? = nil,
        useApplicationBinary: String? = nil,
        flavor: String? = nil,
        uninstallOnly: Bool? = nil,
        deviceUser: Int? = nil,
        deviceTimeout: Int? = nil,
        deviceConnection: FlutterDeviceConnection? = nil
    ) -> Self {
        var args = ArgumentList(["install"])
        args.option("-d", device)
        args.append(contentsOf: mode?.arguments ?? [])
        args.equalsOption("--use-application-binary", useApplicationBinary)
        args.option("--flavor", flavor)
        args.toggle("uninstall-only", uninstallOnly)
        args.equalsOption("--device-user", deviceUser)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter run [-d <device>] [options]`: builds, installs, and launches the app.
    ///
    /// Named `runApp` because `run()` executes the command. `flutter run` stays attached to the
    /// app, so spawn it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - device: The target device id or name (`-d`); `nil` lets Flutter choose. With several
    ///     devices connected, Flutter prompts when stdin is a terminal and fails otherwise.
    ///   - mode: The build mode; `nil` leaves Flutter's default (debug).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered
    ///     in key order.
    ///   - dartDefineFromFiles: `.json` or `.env` files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - useApplicationBinary: A prebuilt APK or IPA to run instead of building
    ///     (`--use-application-binary`).
    ///   - route: The route to load at launch (`--route`).
    ///   - dartEntrypointArgs: Arguments for the Dart entry point, one `--dart-entrypoint-args`
    ///     each, in order.
    ///   - hot: `false` turns hot reload off (`--no-hot`).
    ///   - build: `false` runs without building first (`--no-build`).
    ///   - startPaused: Wait for a debugger before running (`--start-paused`).
    ///   - traceStartup: Trace startup, save the trace, and exit (`--trace-startup`).
    ///   - pidFile: A file Flutter writes its process id to; `SIGUSR1` then hot reloads and
    ///     `SIGUSR2` hot restarts (`--pid-file`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations
    ///     (`--no-track-widget-creation`).
    ///   - deviceUser: The Android user or work profile id (`--device-user`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    ///   - machine: Speak the JSON daemon protocol on stdin and stdout (`--machine`).
    public func runApp(
        device: String? = nil,
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        useApplicationBinary: String? = nil,
        route: String? = nil,
        dartEntrypointArgs: [String] = [],
        hot: Bool? = nil,
        build: Bool? = nil,
        startPaused: Bool? = nil,
        traceStartup: Bool = false,
        pidFile: String? = nil,
        trackWidgetCreation: Bool? = nil,
        deviceUser: Int? = nil,
        deviceTimeout: Int? = nil,
        deviceConnection: FlutterDeviceConnection? = nil,
        machine: Bool = false
    ) -> Self {
        var args = ArgumentList(["run"])
        args.option("-d", device)
        args.append(contentsOf: mode?.arguments ?? [])
        args.option("--flavor", flavor)
        args.option("--target", target)
        args.dartOptions(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles)
        args.toggle("pub", pub)
        args.equalsOption("--use-application-binary", useApplicationBinary)
        args.equalsOption("--route", route)
        args.repeatedEquals("--dart-entrypoint-args", dartEntrypointArgs)
        args.toggle("hot", hot)
        args.toggle("build", build)
        args.toggle("start-paused", startPaused)
        args.flag("--trace-startup", traceStartup)
        args.equalsOption("--pid-file", pidFile)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.equalsOption("--device-user", deviceUser)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
        args.flag("--machine", machine)
        return operation(args.arguments)
    }

    /// `flutter attach`: attaches to an app that is already running, for hot reload and
    /// debugging. It stays attached, so spawn it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - device: The device the app runs on (`-d`).
    ///   - appID: The Android package name or iOS bundle id of the app (`--app-id`).
    ///   - debugURL: The Dart VM service URL to attach to (`--debug-url`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - profile: Attach to a profile build instead of a debug build (`--profile`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered
    ///     in key order.
    ///   - dartDefineFromFiles: `.json` or `.env` files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order.
    ///   - pidFile: A file Flutter writes its process id to (`--pid-file`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations
    ///     (`--no-track-widget-creation`).
    ///   - deviceUser: The Android user or work profile id (`--device-user`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    ///   - machine: Speak the JSON daemon protocol on stdin and stdout (`--machine`).
    public func attach(
        device: String? = nil,
        appID: String? = nil,
        debugURL: String? = nil,
        target: String? = nil,
        profile: Bool = false,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pidFile: String? = nil,
        trackWidgetCreation: Bool? = nil,
        deviceUser: Int? = nil,
        deviceTimeout: Int? = nil,
        deviceConnection: FlutterDeviceConnection? = nil,
        machine: Bool = false
    ) -> Self {
        var args = ArgumentList(["attach"])
        args.option("-d", device)
        args.equalsOption("--app-id", appID)
        args.equalsOption("--debug-url", debugURL)
        args.option("--target", target)
        args.flag("--profile", profile)
        args.dartOptions(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles)
        args.equalsOption("--pid-file", pidFile)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.equalsOption("--device-user", deviceUser)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
        args.flag("--machine", machine)
        return operation(args.arguments)
    }

    /// `flutter logs`: streams the log output of running Flutter apps until stopped, so spawn it
    /// instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - device: The device to read (`-d`).
    ///   - clear: Clear the log history first (`--clear`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    public func logs(
        device: String? = nil,
        clear: Bool = false,
        deviceTimeout: Int? = nil,
        deviceConnection: FlutterDeviceConnection? = nil
    ) -> Self {
        var args = ArgumentList(["logs"])
        args.option("-d", device)
        args.flag("--clear", clear)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
        return operation(args.arguments)
    }

    /// `flutter screenshot`: captures a screenshot of a connected device.
    ///
    /// - Parameters:
    ///   - device: The device to capture (`-d`).
    ///   - out: The file the screenshot is written to (`--out`).
    ///   - type: What to capture (`--type`); `nil` leaves Flutter's default, the device screen.
    ///   - vmServiceURL: The Dart VM service URL, required for ``FlutterScreenshotType/skia``
    ///     (`--vm-service-url`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    public func screenshot(
        device: String? = nil,
        out: String? = nil,
        type: FlutterScreenshotType? = nil,
        vmServiceURL: String? = nil,
        deviceTimeout: Int? = nil,
        deviceConnection: FlutterDeviceConnection? = nil
    ) -> Self {
        var args = ArgumentList(["screenshot"])
        args.option("-d", device)
        args.equalsOption("--out", out)
        args.equalsOption("--type", type?.rawValue)
        args.equalsOption("--vm-service-url", vmServiceURL)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
        return operation(args.arguments)
    }

    /// `flutter symbolize --debug-info=<path>`: symbolizes a Dart stack trace from an app built
    /// with `splitDebugInfo`.
    ///
    /// - Parameters:
    ///   - debugInfo: The symbols file the build wrote (`--debug-info`).
    ///   - input: The file holding the stack trace (`--input`); Flutter reads stdin without it.
    ///   - output: The file the symbolized trace is written to (`--output`); Flutter writes to
    ///     stdout without it.
    ///   - unitIDDebugInfo: The symbols file of each deferred loading unit, by unit id, one
    ///     `--unit-id-debug-info=<id>:<path>` each, rendered in id order.
    public func symbolize(debugInfo: String, input: String? = nil, output: String? = nil, unitIDDebugInfo: [Int: String] = [:]) -> Self {
        var args = ArgumentList(["symbolize", "--debug-info=\(debugInfo)"])
        for (unit, path) in unitIDDebugInfo.sorted(by: { $0.key < $1.key }) {
            args.append("--unit-id-debug-info=\(unit):\(path)")
        }
        args.equalsOption("--input", input)
        args.equalsOption("--output", output)
        return operation(args.arguments)
    }

    // MARK: - Test

    /// `flutter test [options] [paths]`: unit, widget, and integration tests.
    ///
    /// The paths are rendered after `--` when one starts with a dash.
    ///
    /// With `device`, Flutter builds the app and installs it on that device to run integration
    /// tests there, which **mutates** the device.
    ///
    /// ```swift
    /// // Unit and widget tests with coverage, as one of four shards
    /// let shard = Flutter(context: shell).test(coverage: true, totalShards: 4, shardIndex: 0)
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
    ///   - plainName: A substring of the names of tests to run (`--plain-name`).
    ///   - tags: A tag expression selecting tests to run (`--tags`).
    ///   - excludeTags: A tag expression selecting tests to skip (`--exclude-tags`).
    ///   - reporter: How results are printed (`--reporter`); `nil` leaves Flutter's default.
    ///   - fileReporter: An extra reporter that writes to a file (`--file-reporter`).
    ///   - concurrency: How many test processes run at once (`--concurrency`); ignored for
    ///     integration tests.
    ///   - totalShards: How many shards the tests are split into (`--total-shards`).
    ///   - shardIndex: Which shard to run, from `0` (`--shard-index`).
    ///   - coveragePath: Where coverage is written (`--coverage-path`).
    ///   - branchCoverage: Collect branch coverage; implies coverage (`--branch-coverage`).
    ///   - mergeCoverage: Merge coverage with `coverage/lcov.base.info`; implies coverage and needs
    ///     `lcov` (`--merge-coverage`).
    ///   - coveragePackages: Regular expressions matching the packages included in coverage, one
    ///     `--coverage-package` each; Flutter defaults to the current package.
    ///   - updateGoldens: Rewrite golden files instead of comparing against them
    ///     (`--update-goldens`).
    ///   - failFast: Stop after the first failure (`--fail-fast`).
    ///   - runSkipped: Run skipped tests too (`--run-skipped`).
    ///   - timeout: The default per-test timeout: seconds such as `60s`, a multiple of the default
    ///     such as `2x`, or `none` (`--timeout`).
    ///   - ignoreTimeouts: Ignore every timeout (`--ignore-timeouts`).
    ///   - testRandomizeOrderingSeed: Shuffle tests within files with this 32-bit unsigned seed,
    ///     or `random` (`--test-randomize-ordering-seed`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered
    ///     in key order.
    ///   - dartDefineFromFiles: `.json` or `.env` files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - testAssets: `false` skips building the assets bundle (`--no-test-assets`).
    ///   - startPaused: Wait for a debugger; needs a single test file (`--start-paused`).
    ///   - uninstall: `false` keeps the app installed after integration tests
    ///     (`--no-uninstall`).
    ///   - wasm: Compile web tests to WebAssembly (`--wasm`).
    ///   - deviceUser: The Android user or work profile id (`--device-user`).
    public func test(
        paths: [String] = [],
        device: String? = nil,
        machine: Bool = false,
        coverage: Bool = false,
        name: String? = nil,
        flavor: String? = nil,
        plainName: String? = nil,
        tags: String? = nil,
        excludeTags: String? = nil,
        reporter: FlutterTestReporter? = nil,
        fileReporter: FlutterTestFileReporter? = nil,
        concurrency: Int? = nil,
        totalShards: Int? = nil,
        shardIndex: Int? = nil,
        coveragePath: String? = nil,
        branchCoverage: Bool = false,
        mergeCoverage: Bool = false,
        coveragePackages: [String] = [],
        updateGoldens: Bool = false,
        failFast: Bool? = nil,
        runSkipped: Bool? = nil,
        timeout: String? = nil,
        ignoreTimeouts: Bool = false,
        testRandomizeOrderingSeed: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        testAssets: Bool? = nil,
        startPaused: Bool = false,
        uninstall: Bool? = nil,
        wasm: Bool = false,
        deviceUser: Int? = nil
    ) -> Self {
        var args = ArgumentList(["test"])
        args.option("-d", device)
        args.flag("--machine", machine)
        args.flag("--coverage", coverage)
        args.option("--name", name)
        args.option("--flavor", flavor)
        args.equalsOption("--plain-name", plainName)
        args.equalsOption("--tags", tags)
        args.equalsOption("--exclude-tags", excludeTags)
        args.equalsOption("--reporter", reporter?.rawValue)
        args.append(contentsOf: fileReporter?.arguments ?? [])
        args.equalsOption("--concurrency", concurrency)
        args.equalsOption("--total-shards", totalShards)
        args.equalsOption("--shard-index", shardIndex)
        args.equalsOption("--coverage-path", coveragePath)
        args.flag("--branch-coverage", branchCoverage)
        args.flag("--merge-coverage", mergeCoverage)
        args.repeatedEquals("--coverage-package", coveragePackages)
        args.flag("--update-goldens", updateGoldens)
        args.toggle("fail-fast", failFast)
        args.toggle("run-skipped", runSkipped)
        args.equalsOption("--timeout", timeout)
        args.flag("--ignore-timeouts", ignoreTimeouts)
        args.equalsOption("--test-randomize-ordering-seed", testRandomizeOrderingSeed)
        args.dartOptions(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles)
        args.toggle("pub", pub)
        args.toggle("test-assets", testAssets)
        args.flag("--start-paused", startPaused)
        args.toggle("uninstall", uninstall)
        args.flag("--wasm", wasm)
        args.equalsOption("--device-user", deviceUser)
        return operation(args.arguments, operands: paths)
    }

    /// **Mutating**: `flutter drive [--driver <path>] [--target <path>] [-d <device>] [options]`:
    /// runs a `flutter_driver` test on the host against the app on a device.
    ///
    /// The deprecated `--[no-]build` flag is not modelled; pass `useApplicationBinary` to run a
    /// prebuilt app.
    ///
    /// - Parameters:
    ///   - driver: The test file that runs on the host (`--driver`); Flutter derives it from
    ///     `target` when omitted.
    ///   - target: The Dart entry point that runs on the device (`--target`); Flutter defaults to
    ///     `lib/main.dart`.
    ///   - device: The target device id or name (`-d`); `nil` lets Flutter choose. With several
    ///     devices connected, Flutter prompts when stdin is a terminal and fails otherwise.
    ///   - mode: The build mode; `nil` leaves Flutter's default (debug).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered
    ///     in key order.
    ///   - dartDefineFromFiles: `.json` or `.env` files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - useApplicationBinary: A prebuilt APK or IPA to test instead of building
    ///     (`--use-application-binary`).
    ///   - route: The route to load at launch (`--route`).
    ///   - keepAppRunning: Keep the app running after the test (`--keep-app-running`).
    ///   - useExistingApp: The Dart VM service URL of an app that is already running
    ///     (`--use-existing-app`).
    ///   - screenshot: A directory that receives screenshots when the test fails
    ///     (`--screenshot`).
    ///   - timeout: Fail the test after this many seconds (`--timeout`).
    ///   - browserName: The browser that runs a web test (`--browser-name`).
    ///   - browserDimension: The browser size, `<width>x<height>[@<pixel ratio>]`
    ///     (`--browser-dimension`).
    ///   - headless: `false` shows the browser window (`--no-headless`).
    ///   - androidEmulator: Run web tests on an Android emulator (`--android-emulator`).
    ///   - chromeBinary: The Chrome executable (`--chrome-binary`).
    ///   - driverPort: The WebDriver server port (`--driver-port`).
    ///   - profileMemory: A file that receives a DevTools memory profile (`--profile-memory`).
    ///   - deviceUser: The Android user or work profile id (`--device-user`).
    ///   - deviceTimeout: Seconds to wait for devices to attach (`--device-timeout`).
    ///   - deviceConnection: Which devices to discover (`--device-connection`).
    public func drive(
        driver: String? = nil,
        target: String? = nil,
        device: String? = nil,
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        useApplicationBinary: String? = nil,
        route: String? = nil,
        keepAppRunning: Bool? = nil,
        useExistingApp: String? = nil,
        screenshot: String? = nil,
        timeout: Int? = nil,
        browserName: FlutterDriveBrowser? = nil,
        browserDimension: String? = nil,
        headless: Bool? = nil,
        androidEmulator: Bool? = nil,
        chromeBinary: String? = nil,
        driverPort: Int? = nil,
        profileMemory: String? = nil,
        deviceUser: Int? = nil,
        deviceTimeout: Int? = nil,
        deviceConnection: FlutterDeviceConnection? = nil
    ) -> Self {
        var args = ArgumentList(["drive"])
        args.option("--driver", driver)
        args.option("--target", target)
        args.option("-d", device)
        args.append(contentsOf: mode?.arguments ?? [])
        args.option("--flavor", flavor)
        args.dartOptions(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles)
        args.toggle("pub", pub)
        args.equalsOption("--use-application-binary", useApplicationBinary)
        args.equalsOption("--route", route)
        args.toggle("keep-app-running", keepAppRunning)
        args.equalsOption("--use-existing-app", useExistingApp)
        args.equalsOption("--screenshot", screenshot)
        args.equalsOption("--timeout", timeout)
        args.equalsOption("--browser-name", browserName?.rawValue)
        args.equalsOption("--browser-dimension", browserDimension)
        args.toggle("headless", headless)
        args.toggle("android-emulator", androidEmulator)
        args.equalsOption("--chrome-binary", chromeBinary)
        args.equalsOption("--driver-port", driverPort)
        args.equalsOption("--profile-memory", profileMemory)
        args.equalsOption("--device-user", deviceUser)
        args.discovery(deviceTimeout: deviceTimeout, deviceConnection: deviceConnection)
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

    /// `flutter doctor`: reports on the installed tooling. Set ``verbose(_:)`` for the full
    /// diagnostic detail.
    ///
    /// - Parameter androidLicenses: **Mutating**: run the Android SDK manager to accept the SDK
    ///   licenses (`--android-licenses`); it prompts on stdin.
    public func doctor(androidLicenses: Bool = false) -> Self {
        var args = ArgumentList(["doctor"])
        args.flag("--android-licenses", androidLicenses)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter precache`: downloads binary artifacts into the Flutter SDK cache.
    ///
    /// - Parameters:
    ///   - allPlatforms: Artifacts for every host platform (`--all-platforms`).
    ///   - force: Download again even when cached (`--force`).
    ///   - ios: Artifacts for iOS (`--ios`), or not (`--no-ios`).
    ///   - web: Artifacts for web (`--web`), or not (`--no-web`).
    ///   - linux: Artifacts for Linux desktop (`--linux`), or not (`--no-linux`).
    ///   - windows: Artifacts for Windows desktop (`--windows`), or not (`--no-windows`).
    ///   - macos: Artifacts for macOS desktop (`--macos`), or not (`--no-macos`).
    ///   - fuchsia: Artifacts for Fuchsia (`--fuchsia`), or not (`--no-fuchsia`).
    ///   - universal: `false` skips the artifacts every platform needs (`--no-universal`).
    public func precache(
        allPlatforms: Bool = false,
        force: Bool = false,
        ios: Bool? = nil,
        web: Bool? = nil,
        linux: Bool? = nil,
        windows: Bool? = nil,
        macos: Bool? = nil,
        fuchsia: Bool? = nil,
        universal: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["precache"])
        args.flag("--all-platforms", allPlatforms)
        args.flag("--force", force)
        args.toggle("ios", ios)
        args.toggle("web", web)
        args.toggle("linux", linux)
        args.toggle("windows", windows)
        args.toggle("macos", macos)
        args.toggle("fuchsia", fuchsia)
        args.toggle("universal", universal)
        return operation(args.arguments)
    }

    /// `flutter config [settings]`: shows or changes Flutter's settings. Any setting other than
    /// ``FlutterConfigSetting/list`` **mutates** the user's Flutter configuration.
    ///
    /// ```swift
    /// let settings = Flutter(context: shell).config([.enableSwiftPackageManager(true), .jdkDir("/opt/jdk-21")])
    /// ```
    ///
    /// - Parameter settings: The settings to apply, in order.
    public func config(_ settings: [FlutterConfigSetting] = []) -> Self {
        operation(["config"] + settings.flatMap(\.arguments))
    }

    /// `flutter channel [<name>]`: lists the Flutter channels, or **mutates** the SDK by switching
    /// to `name`.
    ///
    /// - Parameters:
    ///   - name: The channel to switch to, such as `stable` or `beta`.
    ///   - cacheArtifacts: `false` skips downloading the new channel's artifacts
    ///     (`--no-cache-artifacts`).
    public func channel(_ name: String? = nil, cacheArtifacts: Bool? = nil) -> Self {
        var args = ArgumentList(["channel"])
        args.toggle("cache-artifacts", cacheArtifacts)
        if let name {
            args.append(name)
        }
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter upgrade`: upgrades the Flutter SDK.
    ///
    /// - Parameters:
    ///   - force: Upgrade even when it discards local changes to the SDK (`--force`).
    ///   - verifyOnly: Only check for a newer version (`--verify-only`), which mutates nothing.
    public func upgrade(force: Bool = false, verifyOnly: Bool = false) -> Self {
        var args = ArgumentList(["upgrade"])
        args.flag("--force", force)
        args.flag("--verify-only", verifyOnly)
        return operation(args.arguments)
    }

    /// **Mutating**: `flutter downgrade`: returns the Flutter SDK to the last version used on the
    /// current channel.
    public func downgrade() -> Self {
        operation(["downgrade"])
    }

    /// **Mutating**: `flutter --enable-analytics` or `flutter --disable-analytics`: turns
    /// telemetry for every later `flutter` and `dart` command on or off. To silence one invocation
    /// only, use ``suppressAnalytics(_:)``.
    ///
    /// - Parameter enabled: `true` enables telemetry, `false` disables it.
    public func analytics(enabled: Bool) -> Self {
        operation([enabled ? "--enable-analytics" : "--disable-analytics"])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the launcher and the global options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `flutter` command. Pure: launches nothing.
    ///
    /// Renders the launcher, the `flutter` executable after it, the global options, the operation,
    /// then the trailing arguments.
    public func command() -> Command {
        var globals = ArgumentList()
        globals.flag("--verbose", isVerbose)
        globals.flag("--suppress-analytics", isAnalyticsSuppressed)
        globals.toggle("color", colorEnabled)
        globals.toggle("version-check", versionCheckEnabled)
        return modified(spec) { $0.globalArguments = globals.arguments }.command()
    }

    /// Selects `values` as the operation, with `operands` last: after `--` when one starts with a
    /// dash, which Flutter would otherwise read as an option.
    private func operation(_ values: [String], operands: [String] = []) -> Self {
        modified(self) {
            if operands.contains(where: { $0.hasPrefix("-") }) {
                $0.spec.select(values)
                $0.spec.passthroughArguments = operands
            } else {
                $0.spec.select(values + operands)
            }
        }
    }
}

extension ArgumentList {
    /// `--dart-define=<name>=<value>` in key order, then `--dart-define-from-file=<path>` in order.
    mutating func dartOptions(dartDefines: [String: String], dartDefineFromFiles: [String]) {
        pairs("--dart-define", dartDefines)
        repeatedEquals("--dart-define-from-file", dartDefineFromFiles)
    }

    /// `name=<key>=<value>` once per entry, in key order.
    mutating func pairs(_ name: String, _ values: [String: String]) {
        for entry in sortedByKey(values) {
            append("\(name)=\(entry.key)=\(entry.value)")
        }
    }

    /// `name=<value>` once per value, in order, for a repeatable option.
    mutating func repeatedEquals(_ name: String, _ values: [String]) {
        for value in values {
            append("\(name)=\(value)")
        }
    }

    /// `name=<a>,<b>` for a comma-separated multi-value option; nothing when `values` is empty.
    mutating func list(_ name: String, _ values: [String]) {
        if !values.isEmpty {
            append("\(name)=\(values.joined(separator: ","))")
        }
    }

    /// `--device-timeout=<seconds>` and `--device-connection=<connection>`.
    mutating func discovery(deviceTimeout: Int?, deviceConnection: FlutterDeviceConnection?) {
        equalsOption("--device-timeout", deviceTimeout)
        equalsOption("--device-connection", deviceConnection?.rawValue)
    }

    /// The Android Gradle options of `flutter build apk`, `appbundle`, and `aar`.
    mutating func android(skipBuildDependencyValidation: Bool?, projectArgs: [String: String], projectCacheDir: String?) {
        toggle("android-skip-build-dependency-validation", skipBuildDependencyValidation)
        pairs("--android-project-arg", projectArgs)
        equalsOption("--android-project-cache-dir", projectCacheDir)
    }
}
