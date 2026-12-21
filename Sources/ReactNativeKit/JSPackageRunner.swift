/// How a project's JavaScript CLI is started. ``Expo`` and ``ReactNative`` take one.
///
/// ```swift
/// // npx react-native config
/// let npx = ReactNative(context: shell).config()
///
/// // pnpm exec expo prebuild
/// let pnpm = Expo(context: shell, runner: .pnpm).prebuild()
///
/// // node_modules/.bin/expo prebuild: no package-runner startup on every call
/// let direct = Expo(context: shell, runner: .direct(path: "node_modules/.bin/expo")).prebuild()
///
/// // npm exec -- expo prebuild
/// let npm = Expo(context: shell, runner: .custom(executable: "npm", arguments: ["exec", "--"])).prebuild()
///
/// // npx --package @react-native-community/cli@latest -- rnc-cli init ExampleApp: no project needed
/// let community = ReactNative(
///     context: shell,
///     runner: .npxPackage("@react-native-community/cli@latest", executable: "rnc-cli")
/// ).initProject("ExampleApp")
/// ```
///
/// Most cases start a CLI that is installed in the project, so they need a project directory. The
/// four cases that download a package (``npxPackage(_:executable:)``, ``yarnDlx(_:executable:)``,
/// ``pnpmDlx(_:executable:)``, ``bunxPackage(_:executable:)``) run a named package's executable
/// instead, which works outside any project, for a command that creates one such as
/// ``ReactNative/initProject(_:version:template:pm:directory:title:skipInstall:installPods:skipSPM:packageName:skipGitInit:replaceDirectory:yarnConfigOptions:)``.
/// They ignore the CLI name the wrapper would otherwise run and start `executable` instead.
public enum JSPackageRunner: Sendable, Equatable, Hashable {
    /// Runs `npx <cli> …`.
    case npx
    /// Runs `yarn <cli> …`.
    case yarn
    /// Runs `pnpm exec <cli> …`.
    case pnpm
    /// Runs `bunx <cli> …`.
    case bun
    /// Downloads a package and runs one of its executables: `npx --package <package> -- <executable> …`.
    ///
    /// npm asks before installing a package that is not already present unless standard input is
    /// not a terminal or a CI environment is detected, in which case it assumes `--yes`.
    ///
    /// - Parameters:
    ///   - package: The package spec, such as `@react-native-community/cli@latest`.
    ///   - executable: The `bin` of that package to run, such as `rnc-cli`.
    case npxPackage(_ package: String, executable: String)
    /// Downloads a package and runs one of its executables: `yarn dlx --package <package> <executable> …`.
    ///
    /// `yarn dlx` exists in Yarn 2 and later, not in Yarn 1.
    ///
    /// - Parameters:
    ///   - package: The package spec, such as `@react-native-community/cli@latest`.
    ///   - executable: The `bin` of that package to run, such as `rnc-cli`.
    case yarnDlx(_ package: String, executable: String)
    /// Downloads a package and runs one of its executables: `pnpm dlx --package <package> <executable> …`.
    ///
    /// - Parameters:
    ///   - package: The package spec, such as `@react-native-community/cli@latest`.
    ///   - executable: The `bin` of that package to run, such as `rnc-cli`.
    case pnpmDlx(_ package: String, executable: String)
    /// Downloads a package and runs one of its executables: `bunx --package <package> <executable> …`.
    ///
    /// - Parameters:
    ///   - package: The package spec, such as `@react-native-community/cli@latest`.
    ///   - executable: The `bin` of that package to run, such as `rnc-cli`.
    case bunxPackage(_ package: String, executable: String)
    /// Runs the CLI's own executable, with no package runner in front.
    ///
    /// - Parameter path: The CLI's executable, such as `node_modules/.bin/expo`, resolved through
    ///   `PATH` when it has no slash.
    case direct(path: String)
    /// Runs `<executable> <arguments…> <cli> …`, for a package runner the other cases do not model.
    ///
    /// - Parameters:
    ///   - executable: The runner's executable, resolved through `PATH` when it has no slash.
    ///   - arguments: The runner's own arguments, placed before the CLI's name.
    case custom(executable: String, arguments: [String] = [])

    /// The executable to launch.
    package var executable: String {
        switch self {
        case .npx: "npx"
        case .yarn: "yarn"
        case .pnpm: "pnpm"
        case .bun, .bunxPackage: "bunx"
        case .npxPackage: "npx"
        case .yarnDlx: "yarn"
        case .pnpmDlx: "pnpm"
        case .direct(let path): path
        case .custom(let executable, _): executable
        }
    }

    /// The arguments that precede the CLI's own, given the name of the CLI's package binary. The
    /// package cases ignore `cli` and name their own executable.
    package func prefix(cli: String) -> [String] {
        switch self {
        case .npx, .yarn, .bun: [cli]
        case .pnpm: ["exec", cli]
        case .npxPackage(let package, let executable): ["--package", package, "--", executable]
        case .yarnDlx(let package, let executable): ["dlx", "--package", package, executable]
        case .pnpmDlx(let package, let executable): ["dlx", "--package", package, executable]
        case .bunxPackage(let package, let executable): ["--package", package, executable]
        case .direct: []
        case .custom(_, let arguments): arguments + [cli]
        }
    }
}

/// The native build configuration or variant a JavaScript CLI builds.
///
/// The iOS commands take an Xcode build configuration (`Debug`, `Release`) and the Android
/// commands a Gradle build variant (`debug`, `release`); ``other(_:)`` passes any other name the
/// project defines through unchanged.
public enum NativeBuildMode: Sendable, Equatable, Hashable {
    /// `Debug` on iOS, `debug` on Android.
    case debug
    /// `Release` on iOS, `release` on Android.
    case release
    /// A configuration or variant name the project defines, such as `Staging` or `freeDebug`.
    case other(String)

    /// A mode from a configuration or variant name held as a string: exactly ``other(_:)``.
    ///
    /// The name is passed through unchanged and is not matched against ``debug`` or ``release``, so
    /// `NativeBuildMode("Debug")` renders `Debug` on iOS and `Debug` on Android, and does not equal
    /// ``debug``. Use ``debug`` and ``release`` when the platform's own spelling matters.
    ///
    /// - Parameter name: The Xcode build configuration or Gradle build variant name.
    public init(_ name: String) {
        self = .other(name)
    }

    /// The Xcode build configuration name.
    public var xcodeConfiguration: String {
        switch self {
        case .debug: "Debug"
        case .release: "Release"
        case .other(let name): name
        }
    }

    /// The Gradle build variant name.
    public var gradleVariant: String {
        switch self {
        case .debug: "debug"
        case .release: "release"
        case .other(let name): name
        }
    }
}
