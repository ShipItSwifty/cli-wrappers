import Foundation
import ReactNativeKit
import SwiftyShell

/// Compiles the Swift samples in ReactNativeKit's DocC catalog and doc comments. Never called.
enum ReactNativeKitSnippets {
    /// A sample in `Sources/ReactNativeKit/Expo.swift`.
    static func expoSample1(shell: ShellContext) async throws {
        let prebuild = try await Expo(context: shell).prebuild(platform: .ios, clean: true).env("CI", "1").run()
        let server = try await Expo(context: shell, runner: .pnpm).start(port: 8081).spawn()
        _ = prebuild
        _ = server
    }

    /// A sample in `Sources/ReactNativeKit/JSPackageRunner.swift`.
    static func jsPackageRunnerSample1(shell: ShellContext) async throws {
        // npx react-native config
        let npx = ReactNative(context: shell).config()

        // pnpm exec expo prebuild
        let pnpm = Expo(context: shell, runner: .pnpm).prebuild()

        // node_modules/.bin/expo prebuild: no package-runner startup on every call
        let direct = Expo(context: shell, runner: .direct(path: "node_modules/.bin/expo")).prebuild()

        // npm exec -- expo prebuild
        let npm = Expo(context: shell, runner: .custom(executable: "npm", arguments: ["exec", "--"])).prebuild()

        // npx --package @react-native-community/cli@latest -- rnc-cli init ExampleApp: no project needed
        let community = ReactNative(
            context: shell,
            runner: .npxPackage("@react-native-community/cli@latest", executable: "rnc-cli")
        ).initProject("ExampleApp")
        _ = npx
        _ = pnpm
        _ = direct
        _ = npm
        _ = community
    }

    /// A sample in `Sources/ReactNativeKit/ReactNative.swift`.
    static func reactNativeSample1(shell: ShellContext) async throws {
        let app = try await ReactNative(context: shell).runIOS(device: .simulator("iPhone 16"), mode: .debug).run()
        let metro = try await ReactNative(context: shell, runner: .yarn).start(port: 8081).spawn()
        _ = app
        _ = metro
    }

    /// A sample in `Sources/ReactNativeKit/ReactNativeKit.docc/ReactNativeKit.md`.
    static func reactNativeKitCatalogSample1(shell: ShellContext) async throws {
        let expo = Expo(context: shell, runner: .direct(path: "node_modules/.bin/expo"))
        let prebuild = try await expo.prebuild(platform: .ios, clean: true).run()

        let reactNative = ReactNative(context: shell, runner: .yarn)
        let runIOS = try await reactNative.runIOS(device: .simulator("iPhone 16"), mode: .release).run()

        let community = ReactNative(
            context: shell,
            runner: .pnpmDlx("@react-native-community/cli@latest", executable: "rnc-cli")
        )
        let create = try await community.initProject("ExampleApp", pm: .yarn).run()
        _ = expo
        _ = prebuild
        _ = reactNative
        _ = runIOS
        _ = community
        _ = create
    }
}
