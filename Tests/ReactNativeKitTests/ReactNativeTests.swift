import SwiftyShell
import Testing

@testable import ReactNativeKit

@Suite("JSPackageRunner")
struct JSPackageRunnerTests {
    @Test(
        "Each runner names its executable and the arguments ahead of the CLI",
        arguments: [
            (JSPackageRunner.npx, "npx", ["expo"]),
            (.yarn, "yarn", ["expo"]),
            (.pnpm, "pnpm", ["exec", "expo"]),
            (.bun, "bunx", ["expo"]),
            (.direct(path: "node_modules/.bin/expo"), "node_modules/.bin/expo", []),
            (.custom(executable: "npm", arguments: ["exec", "--"]), "npm", ["exec", "--", "expo"]),
            (.custom(executable: "corepack"), "corepack", ["expo"]),
        ] as [(JSPackageRunner, String, [String])]
    )
    func runners(runner: JSPackageRunner, executable: String, prefix: [String]) {
        #expect(runner.executable == executable)
        #expect(runner.prefix(cli: "expo") == prefix)
    }

    @Test("Runners compare and hash by case and payload")
    func equality() {
        #expect(JSPackageRunner.direct(path: "a") == .direct(path: "a"))
        #expect(JSPackageRunner.direct(path: "a") != .direct(path: "b"))
        #expect(Set([JSPackageRunner.npx, .npx, .pnpm]).count == 2)
    }

    @Test("Build modes render per platform and pass other names through")
    func buildModes() {
        #expect(NativeBuildMode.debug.xcodeConfiguration == "Debug")
        #expect(NativeBuildMode.release.xcodeConfiguration == "Release")
        #expect(NativeBuildMode.debug.gradleVariant == "debug")
        #expect(NativeBuildMode.release.gradleVariant == "release")
        #expect(NativeBuildMode.other("Staging").xcodeConfiguration == "Staging")
        #expect(NativeBuildMode.other("freeDebug").gradleVariant == "freeDebug")
    }
}

@Suite("ReactNative")
struct ReactNativeTests {
    private func reactNative(_ runner: JSPackageRunner = .npx) -> ReactNative {
        ReactNative(context: ShellContext(environment: [:]), runner: runner)
    }

    @Test(
        "Every operation emits its full argv at the tool's defaults",
        arguments: [
            ({ @Sendable in $0.buildIOS() }, ["react-native", "build-ios"]),
            ({ @Sendable in $0.buildAndroid() }, ["react-native", "build-android"]),
            (
                { @Sendable in $0.bundle(platform: .ios, entryFile: "index.js", bundleOutput: "main.jsbundle") },
                ["react-native", "bundle", "--platform", "ios", "--entry-file", "index.js", "--bundle-output", "main.jsbundle"]
            ),
            ({ @Sendable in $0.runIOS() }, ["react-native", "run-ios"]),
            ({ @Sendable in $0.runAndroid() }, ["react-native", "run-android"]),
            ({ @Sendable in $0.start() }, ["react-native", "start"]),
            ({ @Sendable in $0.config() }, ["react-native", "config"]),
            ({ @Sendable in $0.doctor() }, ["react-native", "doctor"]),
        ] as [(@Sendable (ReactNative) -> ReactNative, [String])]
    )
    func defaults(build: @Sendable (ReactNative) -> ReactNative, expected: [String]) {
        #expect(build(reactNative()).command().arguments == expected)
    }

    @Test("Both build commands pass --mode as two arguments")
    func builds() {
        let ios = reactNative().buildIOS(mode: .release, scheme: "ExampleApp").command()
        #expect(ios.executableName == "npx")
        #expect(ios.arguments == ["react-native", "build-ios", "--mode", "Release", "--scheme", "ExampleApp"])
        #expect(
            reactNative().buildAndroid(mode: .release, tasks: ["bundleRelease", "assembleRelease"]).command().arguments == [
                "react-native", "build-android", "--mode", "release", "--tasks", "bundleRelease,assembleRelease",
            ])
        #expect(
            reactNative().buildAndroid(mode: .other("freeDebug"), tasks: []).command().arguments == [
                "react-native", "build-android", "--mode", "freeDebug",
            ])
    }

    @Test("Bundle renders booleans as values only when set")
    func bundle() {
        #expect(
            reactNative().bundle(
                platform: .android, entryFile: "index.js", bundleOutput: "out/index.android.bundle", assetsDest: "out/res", dev: false,
                minify: true
            ).command().arguments == [
                "react-native", "bundle", "--platform", "android", "--entry-file", "index.js", "--bundle-output",
                "out/index.android.bundle", "--assets-dest", "out/res", "--dev", "false", "--minify", "true",
            ])
        #expect(ReactNativePlatform("windows").rawValue == "windows")
        #expect(ReactNativePlatform.ios.rawValue == "ios")
        #expect(ReactNativePlatform.android.rawValue == "android")
    }

    @Test("run-ios takes one typed device selector")
    func runIOS() {
        #expect(
            reactNative().runIOS(device: .udid("U"), mode: .debug, packager: false).command().arguments == [
                "react-native", "run-ios", "--mode", "Debug", "--udid", "U", "--no-packager",
            ])
        #expect(
            reactNative().runIOS(device: .simulator("iPhone 16 (18.2)"), scheme: "ExampleApp").command().arguments == [
                "react-native", "run-ios", "--simulator", "iPhone 16 (18.2)", "--scheme", "ExampleApp",
            ])
        #expect(ReactNativeIOSDevice.device("Example iPhone").arguments == ["--device", "Example iPhone"])
    }

    @Test("run-android and Metro")
    func runAndroidAndStart() {
        #expect(
            reactNative().runAndroid(device: "emulator-5554", mode: .debug, package: "com.example.app", packager: false)
                .command().arguments == [
                    "react-native", "run-android", "--mode", "debug", "--device", "emulator-5554", "--appId", "com.example.app",
                    "--no-packager",
                ])
        #expect(
            reactNative().start(port: 8082, resetCache: true).command().arguments == [
                "react-native", "start", "--port", "8082", "--reset-cache",
            ])
    }

    @Test("The runner selects the launcher and survives operation changes")
    func runners() {
        let pnpm = reactNative(.pnpm).doctor().config().command()
        #expect(pnpm.executableName == "pnpm")
        #expect(pnpm.arguments == ["exec", "react-native", "config"])
        #expect(reactNative(.yarn).doctor().command().arguments == ["react-native", "doctor"])
        #expect(reactNative(.bun).start().command().executableName == "bunx")
        let direct = reactNative(.direct(path: "node_modules/.bin/react-native")).config().command()
        #expect(direct.executableName == "node_modules/.bin/react-native")
        #expect(direct.arguments == ["config"])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplaces() {
        let command = reactNative().runIOS(device: .udid("U")).trailingArguments(["--verbose"]).doctor().command()
        #expect(command.arguments == ["react-native", "doctor"])
    }

    @Test("custom and trailingArguments")
    func escapeHatches() {
        #expect(reactNative().custom(["log-ios", "--verbose"]).command().arguments == ["react-native", "log-ios", "--verbose"])
        #expect(reactNative().custom([]).command().arguments == ["react-native"])
        let base = reactNative().buildIOS()
        #expect(base.trailingArguments(["--verbose"]).command().arguments == ["react-native", "build-ios", "--verbose"])
        #expect(
            base.trailingArguments(["--verbose"]).trailingArguments(["--extra-params", "-quiet"]).command().arguments == [
                "react-native", "build-ios", "--extra-params", "-quiet",
            ])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            reactNative().buildIOS(mode: .other("Ad Hoc"), scheme: "-Scheme").command().arguments == [
                "react-native", "build-ios", "--mode", "Ad Hoc", "--scheme", "-Scheme",
            ])
    }
}

@Suite("Expo")
struct ExpoTests {
    private func expo(_ runner: JSPackageRunner = .npx) -> Expo {
        Expo(context: ShellContext(environment: [:]), runner: runner)
    }

    @Test(
        "Every operation emits its full argv at the tool's defaults",
        arguments: [
            ({ @Sendable in $0.prebuild() }, ["expo", "prebuild"]),
            ({ @Sendable in $0.runIOS() }, ["expo", "run:ios"]),
            ({ @Sendable in $0.runAndroid() }, ["expo", "run:android"]),
            ({ @Sendable in $0.start() }, ["expo", "start"]),
            ({ @Sendable in $0.export() }, ["expo", "export"]),
            ({ @Sendable in $0.config() }, ["expo", "config"]),
        ] as [(@Sendable (Expo) -> Expo, [String])]
    )
    func defaults(build: @Sendable (Expo) -> Expo, expected: [String]) {
        #expect(build(expo()).command().arguments == expected)
    }

    @Test("Prebuild, run, start, export, and config options")
    func options() {
        #expect(
            expo().prebuild(platform: .ios, clean: true, install: false).command().arguments == [
                "expo", "prebuild", "--platform", "ios", "--clean", "--no-install",
            ])
        #expect(
            expo().runIOS(device: "iPhone 16", configuration: .release, bundler: false).command().arguments == [
                "expo", "run:ios", "--configuration", "Release", "--device", "iPhone 16", "--no-bundler",
            ])
        #expect(
            expo().runAndroid(device: "emulator-5554", variant: .debug).command().arguments == [
                "expo", "run:android", "--variant", "debug", "--device", "emulator-5554",
            ])
        #expect(expo().start(port: 8081, clear: true).command().arguments == ["expo", "start", "--port", "8081", "--clear"])
        #expect(
            expo().export(platform: .web, outputDir: "out dir").command().arguments == [
                "expo", "export", "--platform", "web", "--output-dir", "out dir",
            ])
        #expect(expo().config(json: true).command().arguments == ["expo", "config", "--json"])
    }

    @Test("Platforms carry the tool's spellings and accept others")
    func platforms() {
        #expect([ExpoPlatform.ios, .android, .web, .all].map(\.rawValue) == ["ios", "android", "web", "all"])
        #expect(ExpoPlatform("tvos").rawValue == "tvos")
    }

    @Test("The runner selects the launcher")
    func runners() {
        let pnpm = expo(.pnpm).config().command()
        #expect(pnpm.executableName == "pnpm")
        #expect(pnpm.arguments == ["exec", "expo", "config"])
        let direct = expo(.direct(path: "node_modules/.bin/expo")).prebuild().config().command()
        #expect(direct.executableName == "node_modules/.bin/expo")
        #expect(direct.arguments == ["config"])
        #expect(expo().config().command().executableName == "npx")
    }

    @Test("Escape hatches and operation replacement")
    func escapeHatches() {
        #expect(expo().custom(["install", "--check"]).command().arguments == ["expo", "install", "--check"])
        #expect(expo().prebuild().trailingArguments(["--template", "t.tgz"]).command().arguments == ["expo", "prebuild", "--template", "t.tgz"])
        #expect(expo().prebuild().trailingArguments(["--a"]).trailingArguments(["--b"]).command().arguments == ["expo", "prebuild", "--b"])
        #expect(expo().prebuild(clean: true).trailingArguments(["--a"]).config().command().arguments == ["expo", "config"])
    }
}
