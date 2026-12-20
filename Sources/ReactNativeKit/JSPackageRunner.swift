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
/// ```
public enum JSPackageRunner: Sendable, Equatable, Hashable {
    /// Runs `npx <cli> …`.
    case npx
    /// Runs `yarn <cli> …`.
    case yarn
    /// Runs `pnpm exec <cli> …`.
    case pnpm
    /// Runs `bunx <cli> …`.
    case bun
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
        case .bun: "bunx"
        case .direct(let path): path
        case .custom(let executable, _): executable
        }
    }

    /// The arguments that precede the CLI's own, given the name of the CLI's package binary.
    package func prefix(cli: String) -> [String] {
        switch self {
        case .npx, .yarn, .bun: [cli]
        case .pnpm: ["exec", cli]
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
