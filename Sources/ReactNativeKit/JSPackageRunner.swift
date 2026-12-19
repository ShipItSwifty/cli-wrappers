import Foundation

/// How a project's JavaScript CLI is started.
///
/// ```swift
/// // npx react-native config
/// ReactNative(context: shell)
///
/// // pnpm exec expo prebuild
/// Expo(context: shell, runner: .pnpm)
///
/// // node_modules/.bin/expo prebuild: no package-runner startup on every call
/// Expo(context: shell, runner: .direct(path: "node_modules/.bin/expo"))
/// ```
public enum JSPackageRunner: Sendable, Equatable, Hashable {
    /// `npx <cli>`.
    case npx
    /// `yarn <cli>`.
    case yarn
    /// `pnpm exec <cli>`.
    case pnpm
    /// `bunx <cli>`.
    case bun
    /// Runs the CLI's own executable at `path`, with no package runner in front.
    case direct(path: String)
    /// Runs `<executable> <arguments…> <cli>` for a runner the other cases do not model, e.g.
    /// `.custom(executable: "npm", arguments: ["exec", "--"])`.
    case custom(executable: String, arguments: [String] = [])

    /// The executable to launch.
    public var executable: String {
        switch self {
        case .npx: "npx"
        case .yarn: "yarn"
        case .pnpm: "pnpm"
        case .bun: "bunx"
        case .direct(let path): path
        case .custom(let executable, _): executable
        }
    }

    /// The arguments that precede the CLI's own, given the CLI's package binary name.
    ///
    /// - Parameter cli: The binary name the runner resolves, such as `expo` or `react-native`.
    public func prefix(cli: String) -> [String] {
        switch self {
        case .npx, .yarn, .bun: [cli]
        case .pnpm: ["exec", cli]
        case .direct: []
        case .custom(_, let arguments): arguments + [cli]
        }
    }
}

/// The mode of the native build a JavaScript CLI drives.
///
/// The iOS tools name it after the Xcode build configuration (`Debug`, `Release`) and the Android
/// tools after the Gradle build variant (`debug`, `release`); ``other(_:)`` passes any other
/// configuration or variant name through unchanged.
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
