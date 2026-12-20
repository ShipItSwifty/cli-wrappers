import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the React Native community CLI (`react-native`), run through the project's
/// package runner.
///
/// `bundle`, `start`, `spm`, and `codegen` come from `@react-native/community-cli-plugin`, which a
/// project lists next to `react-native`; the other commands come from `@react-native-community/cli`.
///
/// ```swift
/// let app = try await ReactNative(context: shell).runIOS(device: .simulator("iPhone 16"), mode: .debug).run()
/// let metro = try await ReactNative(context: shell, runner: .yarn).start(port: 8081).spawn()
/// ```
public struct ReactNative: RunnableCommandFamily {
    private var spec: CommandSpec
    private var verbose = false
    private var operationTakesVerbose = true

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

    // MARK: - Options

    /// `--verbose`, which every `react-native` command accepts: more logging and, on `build-ios`
    /// and `run-ios`, the raw `xcodebuild` output instead of `xcbeautify` or `xcpretty`.
    ///
    /// It renders after the selected command's own arguments and stays off ``version()``, which
    /// takes no options.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.verbose = enabled }
    }

    // MARK: - Build

    /// **Mutating**: `react-native build-ios [options]`: installs CocoaPods when the project needs
    /// them and builds the app with `xcodebuild`.
    ///
    /// - Parameters:
    ///   - mode: The Xcode build configuration (`--mode`); `nil` leaves the CLI's default.
    ///   - scheme: The Xcode scheme to build (`--scheme`).
    ///   - device: Build for a generic physical iOS device instead of a simulator (`--device`).
    ///     The CLI also accepts a device name here, but `build-ios` ignores it and always builds
    ///     for `generic/platform=iOS`, so this is a flag.
    ///   - target: The Xcode target to build (`--target`).
    ///   - destination: Destination specifiers, such as `arch=x86_64`, appended to the one the CLI
    ///     picks (`--destination`).
    ///   - xcconfig: An `.xcconfig` file to build with, rendered as `--xcconfig=<path>` because the
    ///     CLI declares its value optional.
    ///   - buildFolder: The build products directory, passed to `xcodebuild -derivedDataPath`
    ///     (`--buildFolder`).
    ///   - extraParams: Extra `xcodebuild` arguments, joined with spaces into one `--extra-params`.
    ///     The CLI splits them on spaces again, so no argument may contain one.
    ///   - forcePods: Install CocoaPods even when the CLI would skip it (`--force-pods`).
    ///   - onlyPods: Install CocoaPods and stop before building (`--only-pods`).
    public func buildIOS(
        mode: NativeBuildMode? = nil,
        scheme: String? = nil,
        device: Bool = false,
        target: String? = nil,
        destination: String? = nil,
        xcconfig: String? = nil,
        buildFolder: String? = nil,
        extraParams: [String] = [],
        forcePods: Bool = false,
        onlyPods: Bool = false
    ) -> Self {
        var args = ArgumentList(["build-ios"])
        args.option("--mode", mode?.xcodeConfiguration)
        args.option("--scheme", scheme)
        args.flag("--device", device)
        args.append(
            contentsOf: Self.appleBuildArguments(
                target: target,
                destination: destination,
                xcconfig: xcconfig,
                buildFolder: buildFolder,
                extraParams: extraParams,
                forcePods: forcePods,
                onlyPods: onlyPods
            ))
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native build-android [options]`: builds the app with Gradle.
    ///
    /// - Parameters:
    ///   - mode: The Gradle build variant (`--mode`); `nil` leaves the CLI's default (debug).
    ///   - tasks: Gradle tasks to run instead of the CLI's default, joined with commas into one
    ///     `--tasks`; empty leaves the default. The CLI ignores `mode` when tasks are given.
    ///   - activeArchOnly: Build native libraries only for the connected device's architecture,
    ///     for debug builds (`--active-arch-only`).
    ///   - extraParams: Extra Gradle arguments, joined with spaces into one `--extra-params`. The
    ///     CLI splits them on spaces again, so no argument may contain one.
    public func buildAndroid(
        mode: NativeBuildMode? = nil,
        tasks: [String] = [],
        activeArchOnly: Bool = false,
        extraParams: [String] = []
    ) -> Self {
        var args = ArgumentList(["build-android"])
        args.option("--mode", mode?.gradleVariant)
        args.append(
            contentsOf: Self.androidBuildArguments(tasks: tasks, activeArchOnly: activeArchOnly, extraParams: extraParams))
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
    ///   - transformer: A custom transformer module (`--transformer`).
    ///   - bundleEncoding: The encoding the bundle is written in, a Node.js buffer encoding such
    ///     as `utf8` (`--bundle-encoding`); `nil` leaves the CLI's default (`utf8`).
    ///   - maxWorkers: The most workers the bundler spawns to transform files (`--max-workers`);
    ///     `nil` leaves the CLI's default (the number of cores).
    ///   - sourcemapOutput: Where to write the source map (`--sourcemap-output`).
    ///   - sourcemapSourcesRoot: The path the source map's `sources` entries are made relative to
    ///     (`--sourcemap-sources-root`).
    ///   - sourcemapUseAbsolutePath: Report the source map URL as a full path
    ///     (`--sourcemap-use-absolute-path`).
    ///   - assetCatalogDest: The directory to create an iOS asset catalog for images in
    ///     (`--asset-catalog-dest`).
    ///   - resetCache: Discard the bundler's cache first (`--reset-cache`).
    ///   - readGlobalCache: Try the configured global cache for transformed code first
    ///     (`--read-global-cache`).
    ///   - config: A Metro configuration file (`--config`).
    ///   - resolverOptions: Custom resolver options, one `--resolver-option <key>=<value>` each,
    ///     rendered in key order. The CLI URL-decodes them, so percent-encode reserved characters.
    public func bundle(
        platform: ReactNativePlatform? = nil,
        entryFile: String,
        bundleOutput: String,
        assetsDest: String? = nil,
        dev: Bool? = nil,
        minify: Bool? = nil,
        transformer: String? = nil,
        bundleEncoding: String? = nil,
        maxWorkers: Int? = nil,
        sourcemapOutput: String? = nil,
        sourcemapSourcesRoot: String? = nil,
        sourcemapUseAbsolutePath: Bool = false,
        assetCatalogDest: String? = nil,
        resetCache: Bool = false,
        readGlobalCache: Bool = false,
        config: String? = nil,
        resolverOptions: [String: String] = [:]
    ) -> Self {
        var args = ArgumentList(["bundle"])
        args.option("--platform", platform?.rawValue)
        args.option("--entry-file", entryFile)
        args.option("--bundle-output", bundleOutput)
        args.option("--assets-dest", assetsDest)
        args.trueFalse("--dev", dev)
        args.trueFalse("--minify", minify)
        args.option("--transformer", transformer)
        args.option("--bundle-encoding", bundleEncoding)
        args.option("--max-workers", maxWorkers)
        args.option("--sourcemap-output", sourcemapOutput)
        args.option("--sourcemap-sources-root", sourcemapSourcesRoot)
        args.flag("--sourcemap-use-absolute-path", sourcemapUseAbsolutePath)
        args.option("--asset-catalog-dest", assetCatalogDest)
        args.flag("--reset-cache", resetCache)
        args.flag("--read-global-cache", readGlobalCache)
        args.option("--config", config)
        args.repeated("--resolver-option", sortedByKey(resolverOptions).map { "\($0.key)=\($0.value)" })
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
    ///   - port: The port Metro runs on (`--port`); `nil` leaves the CLI's default
    ///     (`RCT_METRO_PORT`, else 8081).
    ///   - terminal: The terminal application Metro starts in (`--terminal`).
    ///   - binaryPath: A prebuilt `.app` to install instead of building, relative to the project
    ///     root (`--binary-path`).
    ///   - target: The Xcode target to build (`--target`).
    ///   - destination: Destination specifiers, such as `arch=x86_64`, appended to the one the CLI
    ///     picks (`--destination`).
    ///   - xcconfig: An `.xcconfig` file to build with, rendered as `--xcconfig=<path>` because the
    ///     CLI declares its value optional.
    ///   - buildFolder: The build products directory, passed to `xcodebuild -derivedDataPath`
    ///     (`--buildFolder`).
    ///   - extraParams: Extra `xcodebuild` arguments, joined with spaces into one `--extra-params`.
    ///     The CLI splits them on spaces again, so no argument may contain one.
    ///   - forcePods: Install CocoaPods even when the CLI would skip it (`--force-pods`).
    ///   - onlyPods: Install CocoaPods and stop before building (`--only-pods`).
    public func runIOS(
        device: ReactNativeIOSDevice? = nil,
        mode: NativeBuildMode? = nil,
        scheme: String? = nil,
        packager: Bool = true,
        port: Int? = nil,
        terminal: String? = nil,
        binaryPath: String? = nil,
        target: String? = nil,
        destination: String? = nil,
        xcconfig: String? = nil,
        buildFolder: String? = nil,
        extraParams: [String] = [],
        forcePods: Bool = false,
        onlyPods: Bool = false
    ) -> Self {
        var args = ArgumentList(["run-ios"])
        args.option("--mode", mode?.xcodeConfiguration)
        args.append(contentsOf: device?.arguments ?? [])
        args.option("--scheme", scheme)
        args.flag("--no-packager", !packager)
        args.option("--port", port)
        args.option("--terminal", terminal)
        args.option("--binary-path", binaryPath)
        args.append(
            contentsOf: Self.appleBuildArguments(
                target: target,
                destination: destination,
                xcconfig: xcconfig,
                buildFolder: buildFolder,
                extraParams: extraParams,
                forcePods: forcePods,
                onlyPods: onlyPods
            ))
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
    ///   - appIdSuffix: The `applicationIdSuffix` of the variant to launch (`--appIdSuffix`).
    ///   - mainActivity: The activity to start (`--main-activity`).
    ///   - port: The port Metro runs on (`--port`); `nil` leaves the CLI's default
    ///     (`RCT_METRO_PORT`, else 8081).
    ///   - terminal: The terminal application Metro starts in (`--terminal`).
    ///   - binaryPath: A prebuilt `.apk` to install instead of building, relative to the project
    ///     root (`--binary-path`).
    ///   - user: The id of the Android user profile to install the app for (`--user`).
    ///   - tasks: Gradle tasks to run instead of the CLI's default, joined with commas into one
    ///     `--tasks`; empty leaves the default. The CLI ignores `mode` when tasks are given.
    ///   - activeArchOnly: Build native libraries only for the device's architecture, for debug
    ///     builds (`--active-arch-only`).
    ///   - extraParams: Extra Gradle arguments, joined with spaces into one `--extra-params`. The
    ///     CLI splits them on spaces again, so no argument may contain one.
    public func runAndroid(
        device: String? = nil,
        mode: NativeBuildMode? = nil,
        package: String? = nil,
        packager: Bool = true,
        appIdSuffix: String? = nil,
        mainActivity: String? = nil,
        port: Int? = nil,
        terminal: String? = nil,
        binaryPath: String? = nil,
        user: Int? = nil,
        tasks: [String] = [],
        activeArchOnly: Bool = false,
        extraParams: [String] = []
    ) -> Self {
        var args = ArgumentList(["run-android"])
        args.option("--mode", mode?.gradleVariant)
        args.option("--device", device)
        args.option("--appId", package)
        args.flag("--no-packager", !packager)
        args.option("--appIdSuffix", appIdSuffix)
        args.option("--main-activity", mainActivity)
        args.option("--port", port)
        args.option("--terminal", terminal)
        args.option("--binary-path", binaryPath)
        args.option("--user", user)
        args.append(
            contentsOf: Self.androidBuildArguments(tasks: tasks, activeArchOnly: activeArchOnly, extraParams: extraParams))
        return operation(args.arguments)
    }

    /// `react-native start [options]`: the Metro dev server. It never exits on its own, so spawn
    /// it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - port: The port Metro listens on (`--port`); the CLI defaults to 8081.
    ///   - resetCache: Discard Metro's transform cache first (`--reset-cache`).
    ///   - host: The host name Metro binds to (`--host`).
    ///   - projectRoot: A custom project root (`--projectRoot`).
    ///   - watchFolders: Extra folders to watch, joined with commas into one `--watchFolders`.
    ///   - assetPlugins: Extra asset plugin module paths, joined with commas into one
    ///     `--assetPlugins`.
    ///   - sourceExts: Extra source file extensions, joined with commas into one `--sourceExts`.
    ///   - maxWorkers: The most workers Metro spawns to transform files (`--max-workers`); `nil`
    ///     leaves the CLI's default (the number of cores).
    ///   - transformer: A custom transformer module (`--transformer`).
    ///   - customLogReporterPath: A module that exports a log reporter to use instead of the
    ///     terminal reporter (`--custom-log-reporter-path`).
    ///   - https: Serve over HTTPS (`--https`).
    ///   - key: The SSL key file for HTTPS (`--key`).
    ///   - cert: The SSL certificate file for HTTPS (`--cert`).
    ///   - config: A Metro configuration file (`--config`).
    ///   - interactive: `false` passes `--no-interactive`, which turns off the keyboard shortcuts.
    public func start(
        port: Int? = nil,
        resetCache: Bool = false,
        host: String? = nil,
        projectRoot: String? = nil,
        watchFolders: [String] = [],
        assetPlugins: [String] = [],
        sourceExts: [String] = [],
        maxWorkers: Int? = nil,
        transformer: String? = nil,
        customLogReporterPath: String? = nil,
        https: Bool = false,
        key: String? = nil,
        cert: String? = nil,
        config: String? = nil,
        interactive: Bool = true
    ) -> Self {
        var args = ArgumentList(["start"])
        args.option("--port", port)
        args.flag("--reset-cache", resetCache)
        args.option("--host", host)
        args.option("--projectRoot", projectRoot)
        args.option("--watchFolders", Self.commaList(watchFolders))
        args.option("--assetPlugins", Self.commaList(assetPlugins))
        args.option("--sourceExts", Self.commaList(sourceExts))
        args.option("--max-workers", maxWorkers)
        args.option("--transformer", transformer)
        args.option("--custom-log-reporter-path", customLogReporterPath)
        args.flag("--https", https)
        args.option("--key", key)
        args.option("--cert", cert)
        args.option("--config", config)
        args.flag("--no-interactive", !interactive)
        return operation(args.arguments)
    }

    // MARK: - Logs

    /// `react-native log-ios`: tails the system log of the first booted simulator. It never exits
    /// on its own, so spawn it instead of awaiting `run()`.
    public func logIOS() -> Self {
        operation(["log-ios"])
    }

    /// `react-native log-android`: tails the `logcat` entries tagged `ReactNative` and
    /// `ReactNativeJS`. It never exits on its own, so spawn it instead of awaiting `run()`.
    public func logAndroid() -> Self {
        operation(["log-android"])
    }

    // MARK: - Inspection

    /// `react-native config [--platform <platform>]`: JSON describing the native projects and
    /// dependencies.
    ///
    /// - Parameter platform: Load and print only this platform's configuration (`--platform`).
    public func config(platform: ReactNativePlatform? = nil) -> Self {
        var args = ArgumentList(["config"])
        args.option("--platform", platform?.rawValue)
        return operation(args.arguments)
    }

    /// `react-native doctor [--fix] [--contributor]`: diagnoses the Node.js, iOS, and Android
    /// toolchains.
    ///
    /// - Parameters:
    ///   - fix: **Mutating**: try to fix every issue found, which can install or change tools on
    ///     the machine (`--fix`).
    ///   - contributor: Add the checks for contributing to React Native itself (`--contributor`).
    public func doctor(fix: Bool = false, contributor: Bool = false) -> Self {
        var args = ArgumentList(["doctor"])
        args.flag("--fix", fix)
        args.flag("--contributor", contributor)
        return operation(args.arguments)
    }

    /// `react-native info`: versions of the OS, toolchains, and libraries the project uses.
    public func info() -> Self {
        operation(["info"])
    }

    // MARK: - Project maintenance

    /// **Mutating**: `react-native clean [--include <group>,…] [--project-root <path>] [--verify-cache]`:
    /// deletes React Native related caches and modules.
    ///
    /// - Parameters:
    ///   - include: The cache groups to clear, joined with commas into one `--include`. Empty
    ///     passes no `--include`, and the CLI then asks for the groups interactively.
    ///   - projectRoot: The project root (`--project-root`); `nil` leaves the CLI's default (the
    ///     working directory).
    ///   - verifyCache: Verify the npm cache after clearing the `npm` group (`--verify-cache`).
    public func clean(include: [ReactNativeCleanGroup], projectRoot: String? = nil, verifyCache: Bool = false) -> Self {
        var args = ArgumentList(["clean"])
        args.option("--include", Self.commaList(include.map(\.rawValue)))
        args.option("--project-root", projectRoot)
        args.flag("--verify-cache", verifyCache)
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native spm [<action>] [options]`: sets up or maintains Swift Package
    /// Manager support in the iOS or macOS app, rewriting its Xcode project.
    ///
    /// - Parameters:
    ///   - action: What to do; `nil` lets the CLI choose `update` for a project already set up and
    ///     `add` otherwise.
    ///   - version: The React Native version whose prebuilt frameworks to use (`--version`); `nil`
    ///     leaves the CLI's default (the installed version, or one pinned by an earlier run).
    ///   - yes: Skip the prompt about uncommitted Xcode project changes (`--yes`).
    ///   - artifacts: A local artifact directory with complete `debug/` and `release/` slots
    ///     (`--artifacts`).
    ///   - download: When to download prebuilt artifacts (`--download`); `nil` leaves the CLI's
    ///     default (`auto`).
    ///   - skipCodegen: Skip the codegen step (`--skipCodegen`).
    public func spm(
        _ action: ReactNativeSPMAction? = nil,
        version: String? = nil,
        yes: Bool = false,
        artifacts: String? = nil,
        download: ReactNativeSPMDownloadPolicy? = nil,
        skipCodegen: Bool = false
    ) -> Self {
        var args = ArgumentList(["spm"])
        args.append(contentsOf: action?.arguments ?? [])
        args.option("--version", version)
        args.flag("--yes", yes)
        args.option("--artifacts", artifacts)
        args.option("--download", download?.rawValue)
        args.flag("--skipCodegen", skipCodegen)
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native codegen [options]`: generates the native code for the project's
    /// Turbo Modules and Fabric components.
    ///
    /// - Parameters:
    ///   - path: The React Native project root (`--path`); `nil` leaves the CLI's default (the
    ///     working directory).
    ///   - platform: The platform to generate for (`--platform`); `nil` leaves the CLI's default
    ///     (`all`).
    ///   - outputPath: Where to write the generated code (`--outputPath`).
    ///   - source: Whether the project is an app or a library (`--source`); `nil` leaves the CLI's
    ///     default (`app`).
    public func codegen(
        path: String? = nil,
        platform: ReactNativeCodegenPlatform? = nil,
        outputPath: String? = nil,
        source: ReactNativeCodegenSource? = nil
    ) -> Self {
        var args = ArgumentList(["codegen"])
        args.option("--path", path)
        args.option("--platform", platform?.rawValue)
        args.option("--outputPath", outputPath)
        args.option("--source", source?.rawValue)
        return operation(args.arguments)
    }

    /// **Mutating**: `react-native init <name> [options]`: creates a new app from a template.
    ///
    /// Named `initProject` because `init` declares an initializer. The `react-native` executable
    /// finds `@react-native-community/cli` from the working directory, so outside a project run the
    /// community CLI by package name instead, for example
    /// `ReactNative(runner: .npxPackage("@react-native-community/cli@latest", executable: "rnc-cli"))`
    /// (see ``JSPackageRunner``), or its own executable with `.direct(path: "rnc-cli")`.
    ///
    /// - Parameters:
    ///   - name: The project name; also the directory unless `directory` is set.
    ///   - version: The React Native version to install (`--version`).
    ///   - template: A custom template, in any form the package manager installs (`--template`).
    ///   - pm: The package manager that installs dependencies (`--pm`); `nil` leaves the CLI's
    ///     default (npm).
    ///   - directory: The directory to create instead of `name` (`--directory`).
    ///   - title: The app's display title (`--title`).
    ///   - skipInstall: Skip installing dependencies (`--skip-install`).
    ///   - installPods: `--install-pods true|false`; `nil` leaves the CLI's default. On macOS the
    ///     CLI uses Swift Package Manager instead unless `skipSPM` is set; `false` also keeps
    ///     CocoaPods, without installing pods.
    ///   - skipSPM: Use CocoaPods instead of Swift Package Manager for iOS dependencies
    ///     (`--skip-spm`).
    ///   - packageName: The Android package name and iOS bundle id, such as `com.example.app`
    ///     (`--package-name`).
    ///   - skipGitInit: Skip creating a Git repository (`--skip-git-init`).
    ///   - replaceDirectory: `--replace-directory true|false`, whether to replace an existing
    ///     directory; `nil` leaves the CLI's default.
    ///   - yarnConfigOptions: Settings for the generated `.yarnrc.yml`, rendered in key order as
    ///     one `--yarn-config-options <key>=<value>,…`.
    public func initProject(
        _ name: String,
        version: String? = nil,
        template: String? = nil,
        pm: ReactNativePackageManager? = nil,
        directory: String? = nil,
        title: String? = nil,
        skipInstall: Bool = false,
        installPods: Bool? = nil,
        skipSPM: Bool = false,
        packageName: String? = nil,
        skipGitInit: Bool = false,
        replaceDirectory: Bool? = nil,
        yarnConfigOptions: [String: String] = [:]
    ) -> Self {
        var args = ArgumentList(["init", name])
        args.option("--version", version)
        args.option("--template", template)
        args.option("--pm", pm?.rawValue)
        args.option("--directory", directory)
        args.option("--title", title)
        args.flag("--skip-install", skipInstall)
        args.trueFalse("--install-pods", installPods)
        args.flag("--skip-spm", skipSPM)
        args.option("--package-name", packageName)
        args.flag("--skip-git-init", skipGitInit)
        args.trueFalse("--replace-directory", replaceDirectory)
        args.option(
            "--yarn-config-options", Self.commaList(sortedByKey(yarnConfigOptions).map { "\($0.key)=\($0.value)" }))
        return operation(args.arguments)
    }

    /// `react-native --version`: prints the community CLI's version. Takes no options, so
    /// ``verbose(_:)`` stays off it.
    public func version() -> Self {
        operation(["--version"], takesVerbose: false)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the runner's arguments are kept, and ``verbose(_:)`` follows `arguments` when they are not
    /// empty.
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
        guard verbose, operationTakesVerbose, !spec.arguments.isEmpty else { return spec.command() }
        return modified(spec) { $0.arguments.append("--verbose") }.command()
    }

    private func operation(_ values: [String], takesVerbose: Bool = true) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.operationTakesVerbose = takesVerbose
        }
    }

    private static func appleBuildArguments(
        target: String?,
        destination: String?,
        xcconfig: String?,
        buildFolder: String?,
        extraParams: [String],
        forcePods: Bool,
        onlyPods: Bool
    ) -> [String] {
        var args = ArgumentList()
        args.option("--target", target)
        args.option("--destination", destination)
        args.equalsOption("--xcconfig", xcconfig)
        args.option("--buildFolder", buildFolder)
        args.option("--extra-params", spaceList(extraParams))
        args.flag("--force-pods", forcePods)
        args.flag("--only-pods", onlyPods)
        return args.arguments
    }

    private static func androidBuildArguments(tasks: [String], activeArchOnly: Bool, extraParams: [String]) -> [String] {
        var args = ArgumentList()
        args.option("--tasks", commaList(tasks))
        args.flag("--active-arch-only", activeArchOnly)
        args.option("--extra-params", spaceList(extraParams))
        return args.arguments
    }

    private static func commaList(_ values: [String]) -> String? {
        values.isEmpty ? nil : values.joined(separator: ",")
    }

    private static func spaceList(_ values: [String]) -> String? {
        values.isEmpty ? nil : values.joined(separator: " ")
    }
}

/// A platform accepted by `react-native bundle --platform` and `react-native config --platform`.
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
    /// `--device=<name>`: a physical device by name or UDID. The CLI declares the value optional,
    /// so it renders as one argument; a separate value that starts with `-` would be read as a
    /// flag.
    case device(String)
    /// `--device` with no name: the first available physical device.
    case firstPhysicalDevice

    /// The arguments this selector renders.
    public var arguments: [String] {
        switch self {
        case .simulator(let name): ["--simulator", name]
        case .udid(let udid): ["--udid", udid]
        case .device(let name): ["--device=\(name)"]
        case .firstPhysicalDevice: ["--device"]
        }
    }
}

/// A cache group accepted by `react-native clean --include`.
public enum ReactNativeCleanGroup: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `android`: Gradle build caches, through `gradlew clean`.
    case android
    /// `cocoapods`: the CocoaPods cache, `ios/Pods`, and the spec cache. The CLI offers it on macOS
    /// only.
    case cocoapods
    /// `metro`: the Metro, Haste map, and React Native caches in the temporary directory.
    case metro
    /// `bun`: the Bun cache.
    case bun
    /// `watchman`: stops Watchman and deletes its watches.
    case watchman
    /// `yarn`: the Yarn cache.
    case yarn
    /// `npm`: the project's `node_modules` folder, and the npm cache check with `--verify-cache`.
    case npm
}

/// A package manager accepted by `react-native init --pm`.
public enum ReactNativePackageManager: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `npm` (the CLI's default).
    case npm
    /// `yarn`.
    case yarn
    /// `bun`.
    case bun
}

/// The action `react-native spm` performs.
public enum ReactNativeSPMAction: Sendable, Equatable, Hashable {
    /// `add`: injects the Swift packages, build settings, and sync build phase into the existing
    /// Xcode project.
    ///
    /// - Parameters:
    ///   - xcodeproj: The `.xcodeproj` to inject into when there are several (`--xcodeproj`).
    ///   - productName: The app target to inject into when there are several (`--productName`).
    ///   - deintegrate: Run `pod deintegrate` first, keeping the Podfile, to move a CocoaPods
    ///     project to Swift Package Manager (`--deintegrate`).
    case add(xcodeproj: String? = nil, productName: String? = nil, deintegrate: Bool = false)
    /// `update`: refreshes an existing setup.
    case update
    /// `deinit`: removes exactly what `add` injected.
    case `deinit`
    /// `scaffold`: generates `Package.swift` files for dependencies without Swift Package Manager
    /// support.
    case scaffold
    /// `sync`: reruns the build-time autolinking sync and its checks.
    case sync

    /// The arguments this action renders: its name and, for `add`, its options.
    public var arguments: [String] {
        switch self {
        case .add(let xcodeproj, let productName, let deintegrate):
            var args = ArgumentList(["add"])
            args.option("--xcodeproj", xcodeproj)
            args.option("--productName", productName)
            args.flag("--deintegrate", deintegrate)
            return args.arguments
        case .update: return ["update"]
        case .deinit: return ["deinit"]
        case .scaffold: return ["scaffold"]
        case .sync: return ["sync"]
        }
    }
}

/// When `react-native spm` downloads prebuilt artifacts (`--download`).
public enum ReactNativeSPMDownloadPolicy: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `auto`: download what the cache lacks (the CLI's default).
    case auto
    /// `skip`: use the cached artifacts only.
    case skip
    /// `force`: clear the cached artifacts and download them again.
    case force
}

/// A platform accepted by `react-native codegen --platform`.
public enum ReactNativeCodegenPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `android`.
    case android
    /// `ios`.
    case ios
    /// `all` (the CLI's default).
    case all
}

/// What kind of project `react-native codegen --source` generates for.
public enum ReactNativeCodegenSource: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `app` (the CLI's default).
    case app
    /// `library`.
    case library
}
