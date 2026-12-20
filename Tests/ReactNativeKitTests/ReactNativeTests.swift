import SwiftyShell
import Testing

@testable import ReactNativeKit

@Suite("ReactNative")
struct ReactNativeTests {
    private static func reactNative(_ runner: JSPackageRunner = .npx) -> ReactNative {
        ReactNative(context: ShellContext(environment: [:]), runner: runner)
    }

    @Test(
        "Every operation emits its full argv at the tool's defaults",
        arguments: [
            ({ @Sendable in $0.buildIOS() }, ["react-native", "build-ios"]),
            ({ @Sendable in $0.buildAndroid() }, ["react-native", "build-android"]),
            (
                { @Sendable in $0.bundle(entryFile: "index.js", bundleOutput: "main.jsbundle") },
                ["react-native", "bundle", "--entry-file", "index.js", "--bundle-output", "main.jsbundle"]
            ),
            ({ @Sendable in $0.runIOS() }, ["react-native", "run-ios"]),
            ({ @Sendable in $0.runAndroid() }, ["react-native", "run-android"]),
            ({ @Sendable in $0.start() }, ["react-native", "start"]),
            ({ @Sendable in $0.config() }, ["react-native", "config"]),
            ({ @Sendable in $0.doctor() }, ["react-native", "doctor"]),
        ] as [(@Sendable (ReactNative) -> ReactNative, [String])]
    )
    func defaults(build: @Sendable (ReactNative) -> ReactNative, expected: [String]) {
        let command = build(Self.reactNative()).command()
        #expect(command.executableName == "npx")
        #expect(command.arguments == expected)
    }

    @Test("Both build commands render every option")
    func builds() {
        #expect(
            Self.reactNative().buildIOS(mode: .release, scheme: "ExampleApp").command().arguments == [
                "react-native", "build-ios", "--mode", "Release", "--scheme", "ExampleApp",
            ])
        #expect(
            Self.reactNative().buildAndroid(mode: .release, tasks: ["bundleRelease", "assembleRelease"]).command().arguments == [
                "react-native", "build-android", "--mode", "release", "--tasks", "bundleRelease,assembleRelease",
            ])
        #expect(
            Self.reactNative().buildAndroid(mode: .other("freeDebug"), tasks: []).command().arguments == [
                "react-native", "build-android", "--mode", "freeDebug",
            ])
        #expect(
            Self.reactNative().buildAndroid(tasks: ["assembleDebug"]).command().arguments == [
                "react-native", "build-android", "--tasks", "assembleDebug",
            ])
    }

    @Test(
        "Bundle renders booleans as values only when set",
        arguments: [
            (nil as Bool?, nil as Bool?, [String]()),
            (false, nil, ["--dev", "false"]),
            (true, false, ["--dev", "true", "--minify", "false"]),
            (nil, true, ["--minify", "true"]),
        ]
    )
    func bundleBooleans(dev: Bool?, minify: Bool?, expected: [String]) {
        #expect(
            Self.reactNative().bundle(entryFile: "index.js", bundleOutput: "out.bundle", dev: dev, minify: minify).command().arguments
                == ["react-native", "bundle", "--entry-file", "index.js", "--bundle-output", "out.bundle"] + expected)
    }

    @Test("Bundle renders every option and accepts out-of-tree platforms")
    func bundle() {
        #expect(
            Self.reactNative().bundle(
                platform: .android,
                entryFile: "index.js",
                bundleOutput: "out/index.android.bundle",
                assetsDest: "out/res",
                dev: false,
                minify: true
            ).command().arguments == [
                "react-native", "bundle", "--platform", "android", "--entry-file", "index.js", "--bundle-output",
                "out/index.android.bundle", "--assets-dest", "out/res", "--dev", "false", "--minify", "true",
            ])
        #expect(
            Self.reactNative().bundle(platform: ReactNativePlatform("windows"), entryFile: "index.js", bundleOutput: "o").command()
                .arguments == ["react-native", "bundle", "--platform", "windows", "--entry-file", "index.js", "--bundle-output", "o"])
        #expect([ReactNativePlatform.ios, .android].map(\.rawValue) == ["ios", "android"])
    }

    @Test(
        "run-ios takes one typed device selector",
        arguments: [
            (ReactNativeIOSDevice.simulator("iPhone 16 (18.2)"), ["--simulator", "iPhone 16 (18.2)"]),
            (.udid("00008110-000A1B2C3D4E5F60"), ["--udid", "00008110-000A1B2C3D4E5F60"]),
            (.device("Example iPhone"), ["--device", "Example iPhone"]),
        ] as [(ReactNativeIOSDevice, [String])]
    )
    func runIOSDevices(device: ReactNativeIOSDevice, expected: [String]) {
        #expect(device.arguments == expected)
        #expect(
            Self.reactNative().runIOS(device: device, mode: .debug, scheme: "ExampleApp", packager: false).command().arguments
                == ["react-native", "run-ios", "--mode", "Debug"] + expected + ["--scheme", "ExampleApp", "--no-packager"])
    }

    @Test("run-android and Metro render every option")
    func runAndroidAndStart() {
        #expect(
            Self.reactNative().runAndroid(device: "emulator-5554", mode: .debug, package: "com.example.app", packager: false)
                .command().arguments == [
                    "react-native", "run-android", "--mode", "debug", "--device", "emulator-5554", "--appId", "com.example.app",
                    "--no-packager",
                ])
        #expect(
            Self.reactNative().start(port: 8082, resetCache: true).command().arguments == [
                "react-native", "start", "--port", "8082", "--reset-cache",
            ])
    }

    @Test("The runner selects the launcher and survives operation changes")
    func runners() {
        let pnpm = Self.reactNative(.pnpm).doctor().config().command()
        #expect(pnpm.executableName == "pnpm")
        #expect(pnpm.arguments == ["exec", "react-native", "config"])
        #expect(Self.reactNative(.yarn).doctor().command().arguments == ["react-native", "doctor"])
        #expect(Self.reactNative(.bun).start().command().executableName == "bunx")
        let direct = Self.reactNative(.direct(path: "node_modules/.bin/react-native")).start().config().command()
        #expect(direct.executableName == "node_modules/.bin/react-native")
        #expect(direct.arguments == ["config"])
        #expect(Self.reactNative(.pnpm).custom(["log-ios"]).command().arguments == ["exec", "react-native", "log-ios"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.reactNative().runIOS(device: .udid("U")).trailingArguments(["--verbose"]).doctor().command().arguments == [
                "react-native", "doctor",
            ])
        #expect(
            Self.reactNative().bundle(entryFile: "index.js", bundleOutput: "o").start().command().arguments == ["react-native", "start"])
    }

    @Test("Custom selects an unmodelled operation")
    func custom() {
        #expect(Self.reactNative().custom(["log-ios", "--verbose"]).command().arguments == ["react-native", "log-ios", "--verbose"])
        #expect(Self.reactNative().doctor().custom(["info"]).command().arguments == ["react-native", "info"])
        #expect(Self.reactNative().custom([]).command().arguments == ["react-native"])
    }

    @Test("Trailing arguments follow the operation and a second call replaces the first")
    func trailingArguments() {
        let base = Self.reactNative().buildIOS()
        #expect(base.trailingArguments(["--verbose"]).command().arguments == ["react-native", "build-ios", "--verbose"])
        #expect(
            base.trailingArguments(["--verbose"]).trailingArguments(["--extra-params", "-quiet"]).command().arguments == [
                "react-native", "build-ios", "--extra-params", "-quiet",
            ])
        #expect(base.trailingArguments(["--verbose"]).trailingArguments([]).command().arguments == ["react-native", "build-ios"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            Self.reactNative().buildIOS(mode: .other("Ad Hoc"), scheme: "-Scheme").command().arguments == [
                "react-native", "build-ios", "--mode", "Ad Hoc", "--scheme", "-Scheme",
            ])
        #expect(
            Self.reactNative().runAndroid(device: "-odd device").command().arguments == [
                "react-native", "run-android", "--device", "-odd device",
            ])
    }

    @Test("Configuration and output destinations reach the command")
    func configuration() {
        let command = Self.reactNative().workingDirectory("/work").env("CI", "1").stdout(.discard).doctor().command()
        #expect(command.workingDirectoryOverride == "/work")
        #expect(command.environmentOverrides == ["CI": "1"])
        #expect(command.arguments == ["react-native", "doctor"])
    }
}
