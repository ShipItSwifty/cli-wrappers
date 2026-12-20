import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the Expo CLI (`expo`), run through the project's package runner.
///
/// Expo apps without committed `ios/` and `android/` folders need `prebuild` before a native
/// build. Commands act on the project in the working directory; set it with
/// `workingDirectory(_:)`.
///
/// Expo has no `--non-interactive` flag. It prompts only when stdout is a terminal and `CI` is
/// unset; set `CI=1` when inheriting a terminal. A command whose stdout is captured never prompts.
/// `CI=1` also turns off file watching and Fast Refresh in `expo start`, so setting it there is a
/// decision about the caller's workflow, not only about prompts.
///
/// Options that Expo reads as strings render as one `--name=value` argument, because Expo's
/// parser rejects a separate value that starts with `-`. `runIOS`, `runAndroid`, and `export`
/// parse their arguments a second time and reject such a value in either form. `lint` and
/// `install` use a different parser: see ``lint(_:ext:config:cache:fix:fixTypes:ignore:ignorePatterns:quiet:maxWarnings:eslintArguments:)``.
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

    /// **Mutating**: `expo prebuild [options]`: generates the native projects.
    ///
    /// Prebuild can ask for a missing bundle identifier or package name, or whether to clear
    /// malformed native folders. It prompts only when stdout is a terminal and `CI` is unset; set
    /// `CI=1` when inheriting a terminal.
    ///
    /// - Parameters:
    ///   - platform: The platform to generate; `nil` leaves Expo's default (all).
    ///   - clean: `true` deletes and regenerates the native folders (`--clean`), `false` applies
    ///     changes to the existing ones (`--no-clean`, recent Expo CLI versions only), and `nil`
    ///     leaves the Expo CLI's default.
    ///   - install: `false` passes `--no-install`, which skips installing npm packages and
    ///     CocoaPods.
    ///   - packageManager: The package manager that installs dependencies (`--npm`, `--yarn`,
    ///     `--pnpm`, or `--bun`); `nil` leaves Expo's choice from the project's lockfile.
    ///   - template: The project template to clone the native folders from: a local tarball, an
    ///     npm package, or a GitHub repository (`--template`).
    ///   - skipDependencyUpdate: Packages whose versions in `package.json` stay as they are,
    ///     joined with commas into one `--skip-dependency-update`.
    public func prebuild(
        platform: ExpoPrebuildPlatform? = nil,
        clean: Bool? = nil,
        install: Bool = true,
        packageManager: ExpoPackageManager? = nil,
        template: String? = nil,
        skipDependencyUpdate: [String] = []
    ) -> Self {
        var args = ArgumentList(["prebuild"])
        args.equalsOption("--platform", platform?.rawValue)
        args.toggle("clean", clean)
        args.flag("--no-install", !install)
        args.append(contentsOf: packageManager?.arguments ?? [])
        args.equalsOption("--template", template)
        args.equalsOption("--skip-dependency-update", Self.commaList(skipDependencyUpdate))
        return operation(args.arguments)
    }

    /// **Mutating**: `expo run:ios [options]`: builds the app, installs it, and launches it.
    ///
    /// Named `runIOS` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - device: The simulator or device name or UDID, or `generic` for a build-only run
    ///     (`--device`); `nil` leaves Expo's choice. Expo rejects a name that starts with `-`.
    ///   - configuration: The Xcode build configuration (`--configuration`); `nil` leaves Expo's
    ///     default (Debug).
    ///   - bundler: `false` passes `--no-bundler`, which skips starting the dev server.
    ///   - scheme: The Xcode scheme to build (`--scheme`).
    ///   - binary: An existing `.app` or `.ipa` to install instead of building (`--binary`).
    ///   - output: The directory to copy the built app into (`--output`).
    ///   - port: The port the dev server starts on (`--port`); `nil` leaves Expo's default (8081).
    ///   - buildCache: `false` passes `--no-build-cache`, which clears the derived data first.
    ///   - install: `false` passes `--no-install`, which skips installing dependencies.
    public func runIOS(
        device: String? = nil,
        configuration: NativeBuildMode? = nil,
        bundler: Bool = true,
        scheme: String? = nil,
        binary: String? = nil,
        output: String? = nil,
        port: Int? = nil,
        buildCache: Bool = true,
        install: Bool = true
    ) -> Self {
        var args = ArgumentList(["run:ios"])
        args.equalsOption("--configuration", configuration?.xcodeConfiguration)
        args.option("--device", device)
        args.flag("--no-bundler", !bundler)
        args.option("--scheme", scheme)
        args.equalsOption("--binary", binary)
        args.equalsOption("--output", output)
        args.option("--port", port)
        args.flag("--no-build-cache", !buildCache)
        args.flag("--no-install", !install)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo run:android [options]`: builds the app, installs it, and launches it.
    ///
    /// Named `runAndroid` because `run()` executes the command.
    ///
    /// - Parameters:
    ///   - device: The emulator or device name (`--device`); `nil` leaves Expo's choice. Expo
    ///     rejects a name that starts with `-`.
    ///   - variant: The Gradle build variant (`--variant`); `nil` leaves Expo's default (debug).
    ///   - package: The application id to launch after the build (`--app-id`).
    ///   - bundler: `false` passes `--no-bundler`, which skips starting the dev server.
    ///   - binary: An existing `.apk` or `.aab` to install instead of building (`--binary`).
    ///   - port: The port the dev server starts on (`--port`); `nil` leaves Expo's default (8081).
    ///   - buildCache: `false` passes `--no-build-cache`, which clears the native build cache
    ///     first.
    ///   - install: `false` passes `--no-install`, which skips installing dependencies.
    public func runAndroid(
        device: String? = nil,
        variant: NativeBuildMode? = nil,
        package: String? = nil,
        bundler: Bool = true,
        binary: String? = nil,
        port: Int? = nil,
        buildCache: Bool = true,
        install: Bool = true
    ) -> Self {
        var args = ArgumentList(["run:android"])
        args.equalsOption("--variant", variant?.gradleVariant)
        args.option("--device", device)
        args.equalsOption("--app-id", package)
        args.flag("--no-bundler", !bundler)
        args.equalsOption("--binary", binary)
        args.option("--port", port)
        args.flag("--no-build-cache", !buildCache)
        args.flag("--no-install", !install)
        return operation(args.arguments)
    }

    // MARK: - Development

    /// `expo start [options]`: the dev server. It never exits on its own, so spawn it instead of
    /// awaiting `run()`.
    ///
    /// With `CI=1` in the environment, Expo turns off file watching and Fast Refresh.
    ///
    /// - Parameters:
    ///   - port: The port the dev server listens on (`--port`); Expo defaults to 8081.
    ///   - clear: Clear the bundler cache first (`--clear`).
    ///   - host: How devices reach the dev server (`--host`), or ``ExpoDevServerHost/offline``;
    ///     `nil` leaves Expo's default (`lan`).
    ///   - app: Launch in a development build or in Expo Go; `nil` leaves Expo's choice from the
    ///     project's dependencies.
    ///   - scheme: The custom URI scheme used to launch the app (`--scheme`).
    ///   - dev: `false` passes `--no-dev`, which bundles in production mode.
    ///   - minify: Minify JavaScript (`--minify`).
    ///   - maxWorkers: The most tasks Metro spawns (`--max-workers`).
    ///   - privateKeyPath: The private key that signs development manifests, for projects with an
    ///     `expo-updates` code signing certificate (`--private-key-path`).
    ///   - android: Open the app on a connected Android device (`--android`).
    ///   - ios: Open the app in an iOS simulator (`--ios`).
    ///   - web: Open the app in a web browser (`--web`).
    public func start(
        port: Int? = nil,
        clear: Bool = false,
        host: ExpoDevServerHost? = nil,
        app: ExpoStartApp? = nil,
        scheme: String? = nil,
        dev: Bool = true,
        minify: Bool = false,
        maxWorkers: Int? = nil,
        privateKeyPath: String? = nil,
        android: Bool = false,
        ios: Bool = false,
        web: Bool = false
    ) -> Self {
        var args = ArgumentList(["start"])
        args.option("--port", port)
        args.flag("--clear", clear)
        args.append(contentsOf: host?.arguments ?? [])
        args.append(contentsOf: app?.arguments ?? [])
        args.equalsOption("--scheme", scheme)
        args.flag("--no-dev", !dev)
        args.flag("--minify", minify)
        args.option("--max-workers", maxWorkers)
        args.equalsOption("--private-key-path", privateKeyPath)
        args.flag("--android", android)
        args.flag("--ios", ios)
        args.flag("--web", web)
        return operation(args.arguments)
    }

    /// `expo serve [--port <port>]`: hosts the exported production build locally. It never exits
    /// on its own, so spawn it instead of awaiting `run()`.
    ///
    /// - Parameter port: The port to host the server on (`--port`).
    public func serve(port: Int? = nil) -> Self {
        var args = ArgumentList(["serve"])
        args.option("--port", port)
        return operation(args.arguments)
    }

    // MARK: - Export and inspection

    /// **Mutating**: `expo export [options]`: writes the static bundle for hosting.
    ///
    /// - Parameters:
    ///   - platforms: The platforms to export, one `--platform` each; empty leaves Expo's default
    ///     (all).
    ///   - outputDir: The directory to export into (`--output-dir`); Expo defaults to `dist`.
    ///   - dev: Configure the files for local development over plain HTTP (`--dev`).
    ///   - minify: `false` passes `--no-minify`.
    ///   - bytecode: `false` passes `--no-bytecode`, which skips generating Hermes bytecode.
    ///   - ssg: `false` passes `--no-ssg`, which skips static HTML and exports only the web API
    ///     routes.
    ///   - sourceMaps: Emit JavaScript source maps (`--source-maps`); `nil` leaves Expo's default
    ///     (none).
    ///   - dumpAssetmap: Emit an asset map (`--dump-assetmap`).
    ///   - maxWorkers: The most tasks the bundler spawns (`--max-workers`).
    ///   - clear: Clear the bundler cache first (`--clear`).
    public func export(
        platforms: [ExpoExportPlatform] = [],
        outputDir: String? = nil,
        dev: Bool = false,
        minify: Bool = true,
        bytecode: Bool = true,
        ssg: Bool = true,
        sourceMaps: ExpoSourceMapMode? = nil,
        dumpAssetmap: Bool = false,
        maxWorkers: Int? = nil,
        clear: Bool = false
    ) -> Self {
        var args = ArgumentList(["export"])
        args.repeated("--platform", platforms.map(\.rawValue))
        args.equalsOption("--output-dir", outputDir)
        args.flag("--dev", dev)
        args.flag("--no-minify", !minify)
        args.flag("--no-bytecode", !bytecode)
        args.flag("--no-ssg", !ssg)
        args.option("--source-maps", sourceMaps?.rawValue)
        args.flag("--dump-assetmap", dumpAssetmap)
        args.option("--max-workers", maxWorkers)
        args.flag("--clear", clear)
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
        args.equalsOption("--type", type?.rawValue)
        return operation(args.arguments)
    }

    // MARK: - Dependencies and project files

    /// **Mutating**: `expo install [<package>…] [options] [-- <arguments>]`: installs packages at
    /// versions compatible with the project's Expo SDK, or checks or fixes the installed ones.
    ///
    /// Expo reads a package that starts with `-` as a flag; see the parser note on
    /// ``lint(_:ext:config:cache:fix:fixTypes:ignore:ignorePatterns:quiet:maxWarnings:eslintArguments:)``.
    ///
    /// - Parameters:
    ///   - packages: The packages to install; with `mode`, the packages to check or fix (all when
    ///     empty).
    ///   - mode: Check (`--check`) or fix (`--fix`) the installed versions instead of installing.
    ///   - dev: Save the packages as `devDependencies` (`--dev`).
    ///   - packageManager: The package manager to use (`--npm`, `--yarn`, `--pnpm`, or `--bun`);
    ///     `nil` leaves Expo's choice from the project's lockfile.
    ///   - packageManagerArguments: Arguments passed on to the package manager after `--`.
    public func install(
        _ packages: [String] = [],
        mode: ExpoInstallMode? = nil,
        dev: Bool = false,
        packageManager: ExpoPackageManager? = nil,
        packageManagerArguments: [String] = []
    ) -> Self {
        var args = ArgumentList(["install"])
        args.append(contentsOf: packages)
        args.append(contentsOf: mode?.arguments ?? [])
        args.flag("--dev", dev)
        args.append(contentsOf: packageManager?.arguments ?? [])
        return operation(args.arguments, passthrough: packageManagerArguments)
    }

    /// **Mutating**: `expo customize [<file>…] [-- <arguments>]`: generates project files, such as
    /// `metro.config.js`, from Expo's defaults.
    ///
    /// - Parameters:
    ///   - files: The files to generate. Empty makes Expo ask for them interactively.
    ///   - packageManagerArguments: Arguments passed on to the install command after `--`.
    public func customize(_ files: [String], packageManagerArguments: [String] = []) -> Self {
        operation(["customize"] + files, passthrough: packageManagerArguments)
    }

    /// `expo lint [<path>…] [options] [-- <arguments>]`: runs ESLint, by default over the `src`,
    /// `app`, and `components` directories.
    ///
    /// Expo reads `lint` and `install` arguments with its own variadic parser. A path, package, or
    /// option value that starts with `-` is read as a flag: `--config -x` becomes a bare
    /// `--config` followed by an unknown `-x`. Values render as separate arguments, because that
    /// parser cuts a `--name=a=b` value at its second `=`. Prefix a dash-leading path with `./`.
    ///
    /// - Parameters:
    ///   - paths: The files and directories to lint; empty leaves Expo's default.
    ///   - ext: Extra file extensions to lint, one `--ext` each.
    ///   - config: A custom ESLint config file (`--config`).
    ///   - cache: `false` passes `--no-cache`, which checks every file instead of the changes since
    ///     the last run.
    ///   - fix: **Mutating**: fix problems in place (`--fix`).
    ///   - fixTypes: The kinds of fixes to apply, such as `problem` or `layout`, one `--fix-type`
    ///     each.
    ///   - ignore: `false` passes `--no-ignore`, which turns off ignore files and patterns.
    ///   - ignorePatterns: Patterns of files to ignore, one `--ignore-pattern` each.
    ///   - quiet: Report errors only (`--quiet`).
    ///   - maxWarnings: The warning count that makes the run fail (`--max-warnings`).
    ///   - eslintArguments: Arguments passed on to ESLint after `--`.
    public func lint(
        _ paths: [String] = [],
        ext: [String] = [],
        config: String? = nil,
        cache: Bool = true,
        fix: Bool = false,
        fixTypes: [String] = [],
        ignore: Bool = true,
        ignorePatterns: [String] = [],
        quiet: Bool = false,
        maxWarnings: Int? = nil,
        eslintArguments: [String] = []
    ) -> Self {
        var args = ArgumentList(["lint"])
        args.append(contentsOf: paths)
        args.repeated("--ext", ext)
        args.option("--config", config)
        args.flag("--no-cache", !cache)
        args.flag("--fix", fix)
        args.repeated("--fix-type", fixTypes)
        args.flag("--no-ignore", !ignore)
        args.repeated("--ignore-pattern", ignorePatterns)
        args.flag("--quiet", quiet)
        args.option("--max-warnings", maxWarnings)
        return operation(args.arguments, passthrough: eslintArguments)
    }

    // MARK: - Account

    /// **Mutating**: `expo login [options]`: signs in to an Expo account and stores the session on
    /// the machine.
    ///
    /// - Parameters:
    ///   - username: The account's user name (`--username`).
    ///   - password: The password, rendered as `--password=<value>`. An ``ExpoPassword/plain(_:)``
    ///     password is visible to other local users in the process list; prefer
    ///     ``ExpoPassword/stdin`` and write the password to the command's standard input.
    ///   - otp: A one-time password from the account's two-factor device (`--otp`).
    ///   - sso: Sign in with single sign-on (`--sso`).
    ///   - browser: `true` signs in through a browser (`--browser`), `false` with the user name and
    ///     password (`--no-browser`), and `nil` leaves Expo's default (the browser).
    public func login(
        username: String? = nil,
        password: ExpoPassword? = nil,
        otp: String? = nil,
        sso: Bool = false,
        browser: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["login"])
        args.equalsOption("--username", username)
        args.equalsOption("--password", password?.argumentValue)
        args.equalsOption("--otp", otp)
        args.flag("--sso", sso)
        args.toggle("browser", browser)
        return operation(args.arguments)
    }

    /// **Mutating**: `expo logout`: signs out and removes the stored session.
    public func logout() -> Self {
        operation(["logout"])
    }

    /// `expo whoami`: prints the signed-in user name.
    public func whoami() -> Self {
        operation(["whoami"])
    }

    // MARK: - Recorded sessions

    /// `expo command:ps [<selector>] [--active] [--json]`: lists recorded Expo CLI sessions, such
    /// as `expo start` processes, newest first.
    ///
    /// - Parameters:
    ///   - selector: A session id, process id, or substring of the working directory or command.
    ///   - active: List running sessions only (`--active`).
    ///   - json: Print a JSON array (`--json`).
    public func commandPs(_ selector: String? = nil, active: Bool = false, json: Bool = false) -> Self {
        var args = ArgumentList(["command:ps"])
        args.append(contentsOf: selector.map { [$0] } ?? [])
        args.flag("--active", active)
        args.flag("--json", json)
        return operation(args.arguments)
    }

    /// `expo command:events [<selector>] [options]`: replays a recorded session's structured
    /// events as JSON lines, oldest first. With `tail` it follows the session until it stops, so
    /// spawn it instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - selector: A session id, process id, or substring of the working directory or command;
    ///     `nil` picks the only running session, or the only recorded one.
    ///   - since: The earliest events to replay: a duration such as `5m`, a Unix time, or an ISO
    ///     date (`--since`).
    ///   - filters: Event name prefixes to keep, such as `metro:bundling`, one `--filter` each.
    ///   - spans: Keep span events, the ones with a duration, only (`--spans`).
    ///   - tail: Follow live events after the replay (`--tail`).
    public func commandEvents(
        _ selector: String? = nil,
        since: String? = nil,
        filters: [String] = [],
        spans: Bool = false,
        tail: Bool = false
    ) -> Self {
        var args = ArgumentList(["command:events"])
        args.append(contentsOf: selector.map { [$0] } ?? [])
        args.option("--since", since)
        args.repeated("--filter", filters)
        args.flag("--spans", spans)
        args.flag("--tail", tail)
        return operation(args.arguments)
    }

    /// `expo --version`: prints the Expo CLI's version.
    public func version() -> Self {
        operation(["--version"])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the runner's arguments are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. They come before any `--` the operation adds. Selecting
    /// another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `expo` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String], passthrough: [String] = []) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.spec.passthroughArguments = passthrough
        }
    }

    private static func commaList(_ values: [String]) -> String? {
        values.isEmpty ? nil : values.joined(separator: ",")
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

/// The package manager `expo prebuild` and `expo install` use, selected with its own flag.
public enum ExpoPackageManager: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--npm`.
    case npm
    /// `--yarn`.
    case yarn
    /// `--pnpm`.
    case pnpm
    /// `--bun`.
    case bun

    /// The flag this package manager renders, such as `--yarn`.
    public var arguments: [String] {
        ["--\(rawValue)"]
    }
}

/// How devices reach the `expo start` dev server.
///
/// Expo accepts one of `--host` and `--offline`, so they are one choice here.
public enum ExpoDevServerHost: Sendable, Equatable, Hashable, CaseIterable {
    /// `--host=lan`: the local network (Expo's default).
    case lan
    /// `--host=tunnel`: any network, through an Expo tunnel.
    case tunnel
    /// `--host=localhost`: this machine only.
    case localhost
    /// `--offline`: the local network, skipping network requests and signing manifests
    /// anonymously.
    case offline

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .lan: ["--host=lan"]
        case .tunnel: ["--host=tunnel"]
        case .localhost: ["--host=localhost"]
        case .offline: ["--offline"]
        }
    }
}

/// The app `expo start` launches the project in.
public enum ExpoStartApp: Sendable, Equatable, Hashable, CaseIterable {
    /// `--dev-client`: a development build of the project's own native app.
    case devClient
    /// `--go`: Expo Go.
    case expoGo

    /// The flag this choice renders.
    public var arguments: [String] {
        switch self {
        case .devClient: ["--dev-client"]
        case .expoGo: ["--go"]
        }
    }
}

/// How `expo export --source-maps` emits source maps.
public enum ExpoSourceMapMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `external`: separate `.map` files, as a bare `--source-maps` does.
    case external
    /// `inline`: embedded in the bundles.
    case inline
}

/// What `expo install` does instead of installing packages.
public enum ExpoInstallMode: Sendable, Equatable, Hashable {
    /// `--check`: report the packages whose versions do not match the project's Expo SDK.
    ///
    /// - Parameter json: Print the report as JSON (`--json`).
    case check(json: Bool = false)
    /// `--fix`: update the packages whose versions do not match the project's Expo SDK.
    case fix

    /// The arguments this mode renders.
    public var arguments: [String] {
        switch self {
        case .check(let json): json ? ["--check", "--json"] : ["--check"]
        case .fix: ["--fix"]
        }
    }
}

/// The password `expo login --password` takes.
public enum ExpoPassword: Sendable, Equatable, Hashable {
    /// The password itself. Other local users can read it from the process list.
    case plain(String)
    /// `-`: Expo reads the password from the first line of standard input.
    case stdin

    /// The value after `--password=`.
    public var argumentValue: String {
        switch self {
        case .plain(let value): value
        case .stdin: "-"
        }
    }
}
