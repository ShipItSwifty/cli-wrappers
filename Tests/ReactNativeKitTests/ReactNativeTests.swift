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
            ({ @Sendable in $0.logIOS() }, ["react-native", "log-ios"]),
            ({ @Sendable in $0.logAndroid() }, ["react-native", "log-android"]),
            ({ @Sendable in $0.config() }, ["react-native", "config"]),
            ({ @Sendable in $0.doctor() }, ["react-native", "doctor"]),
            ({ @Sendable in $0.info() }, ["react-native", "info"]),
            ({ @Sendable in $0.clean(include: []) }, ["react-native", "clean"]),
            ({ @Sendable in $0.spm() }, ["react-native", "spm"]),
            ({ @Sendable in $0.codegen() }, ["react-native", "codegen"]),
            ({ @Sendable in $0.initProject("ExampleApp") }, ["react-native", "init", "ExampleApp"]),
            ({ @Sendable in $0.version() }, ["react-native", "--version"]),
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
            (.device("Example iPhone"), ["--device=Example iPhone"]),
            (.device("-odd device"), ["--device=-odd device"]),
            (.firstPhysicalDevice, ["--device"]),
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

    @Test("build-ios and run-ios render every Xcode build option")
    func reactNativeAppleBuildOptions() {
        #expect(
            Self.reactNative().buildIOS(
                mode: .release,
                scheme: "ExampleApp",
                device: true,
                target: "ExampleTarget",
                destination: "arch=arm64",
                xcconfig: "Config/Release.xcconfig",
                buildFolder: "build dir",
                extraParams: ["-quiet", "-allowProvisioningUpdates"],
                forcePods: true,
                onlyPods: true
            ).command().arguments == [
                "react-native", "build-ios", "--mode", "Release", "--scheme", "ExampleApp", "--device", "--target", "ExampleTarget",
                "--destination", "arch=arm64", "--xcconfig=Config/Release.xcconfig", "--buildFolder", "build dir", "--extra-params",
                "-quiet -allowProvisioningUpdates", "--force-pods", "--only-pods",
            ])
        #expect(
            Self.reactNative().runIOS(
                device: .simulator("iPhone 16"),
                mode: .debug,
                packager: false,
                port: 8082,
                terminal: "iTerm",
                binaryPath: "build/ExampleApp.app",
                target: "ExampleTarget",
                destination: "arch=arm64",
                xcconfig: "a.xcconfig",
                buildFolder: "build",
                extraParams: ["-quiet"],
                forcePods: true
            ).command().arguments == [
                "react-native", "run-ios", "--mode", "Debug", "--simulator", "iPhone 16", "--no-packager", "--port", "8082", "--terminal",
                "iTerm", "--binary-path", "build/ExampleApp.app", "--target", "ExampleTarget", "--destination", "arch=arm64",
                "--xcconfig=a.xcconfig", "--buildFolder", "build", "--extra-params", "-quiet", "--force-pods",
            ])
        #expect(
            Self.reactNative().runIOS(device: .firstPhysicalDevice, onlyPods: true).command().arguments == [
                "react-native", "run-ios", "--device", "--only-pods",
            ])
        #expect(Self.reactNative().buildIOS(extraParams: []).command().arguments == ["react-native", "build-ios"])
    }

    @Test("build-android and run-android render every Gradle option")
    func reactNativeAndroidBuildOptions() {
        #expect(
            Self.reactNative().buildAndroid(
                mode: .release,
                tasks: ["bundleRelease"],
                activeArchOnly: true,
                extraParams: ["-x", "lint"]
            ).command().arguments == [
                "react-native", "build-android", "--mode", "release", "--tasks", "bundleRelease", "--active-arch-only", "--extra-params",
                "-x lint",
            ])
        #expect(
            Self.reactNative().runAndroid(
                device: "emulator-5554",
                mode: .other("freeDebug"),
                package: "com.example.app",
                packager: false,
                appIdSuffix: "debug",
                mainActivity: "MainActivity",
                port: 8082,
                terminal: "Terminal",
                binaryPath: "build/app.apk",
                user: 10,
                tasks: ["installFreeDebug"],
                activeArchOnly: true,
                extraParams: ["--offline"]
            ).command().arguments == [
                "react-native", "run-android", "--mode", "freeDebug", "--device", "emulator-5554", "--appId", "com.example.app",
                "--no-packager", "--appIdSuffix", "debug", "--main-activity", "MainActivity", "--port", "8082", "--terminal", "Terminal",
                "--binary-path", "build/app.apk", "--user", "10", "--tasks", "installFreeDebug", "--active-arch-only", "--extra-params",
                "--offline",
            ])
    }

    @Test("Bundle renders source map, cache, and resolver options")
    func reactNativeBundleOptions() {
        #expect(
            Self.reactNative().bundle(
                platform: .ios,
                entryFile: "index.js",
                bundleOutput: "main.jsbundle",
                transformer: "transformer.js",
                bundleEncoding: "utf8",
                maxWorkers: 4,
                sourcemapOutput: "main.map",
                sourcemapSourcesRoot: "/src",
                sourcemapUseAbsolutePath: true,
                assetCatalogDest: "ios/ExampleApp",
                resetCache: true,
                readGlobalCache: true,
                config: "metro.config.js",
                resolverOptions: ["z": "1", "a": "b=c"]
            ).command().arguments == [
                "react-native", "bundle", "--platform", "ios", "--entry-file", "index.js", "--bundle-output", "main.jsbundle",
                "--transformer", "transformer.js", "--bundle-encoding", "utf8", "--max-workers", "4", "--sourcemap-output", "main.map",
                "--sourcemap-sources-root", "/src", "--sourcemap-use-absolute-path", "--asset-catalog-dest", "ios/ExampleApp",
                "--reset-cache", "--read-global-cache", "--config", "metro.config.js", "--resolver-option", "a=b=c",
                "--resolver-option", "z=1",
            ])
    }

    @Test("Start renders every Metro option")
    func reactNativeStartOptions() {
        #expect(
            Self.reactNative().start(
                port: 8081,
                resetCache: true,
                host: "127.0.0.1",
                projectRoot: "app",
                watchFolders: ["../shared", "../lib"],
                assetPlugins: ["plugin.js"],
                sourceExts: ["ts", "tsx"],
                maxWorkers: 2,
                transformer: "transformer.js",
                customLogReporterPath: "reporter.js",
                https: true,
                key: "server.key",
                cert: "server.crt",
                config: "metro.config.js",
                interactive: false
            ).command().arguments == [
                "react-native", "start", "--port", "8081", "--reset-cache", "--host", "127.0.0.1", "--projectRoot", "app",
                "--watchFolders", "../shared,../lib", "--assetPlugins", "plugin.js", "--sourceExts", "ts,tsx", "--max-workers", "2",
                "--transformer", "transformer.js", "--custom-log-reporter-path", "reporter.js", "--https", "--key", "server.key",
                "--cert", "server.crt", "--config", "metro.config.js", "--no-interactive",
            ])
    }

    @Test("Inspection and maintenance commands render every option")
    func reactNativeInspectionAndMaintenance() {
        #expect(Self.reactNative().config(platform: .android).command().arguments == ["react-native", "config", "--platform", "android"])
        #expect(
            Self.reactNative().doctor(fix: true, contributor: true).command().arguments == [
                "react-native", "doctor", "--fix", "--contributor",
            ])
        #expect(
            Self.reactNative().clean(include: [.metro, .watchman, .npm], projectRoot: "app dir", verifyCache: true).command()
                .arguments == [
                    "react-native", "clean", "--include", "metro,watchman,npm", "--project-root", "app dir", "--verify-cache",
                ])
        #expect(
            Self.reactNative().codegen(path: "app", platform: .ios, outputPath: "build/generated", source: .library).command()
                .arguments == [
                    "react-native", "codegen", "--path", "app", "--platform", "ios", "--outputPath", "build/generated", "--source",
                    "library",
                ])
    }

    @Test(
        "spm renders its action and options",
        arguments: [
            (ReactNativeSPMAction?.none, ["spm"]),
            (.add(), ["spm", "add"]),
            (
                .add(xcodeproj: "ios/ExampleApp.xcodeproj", productName: "ExampleApp", deintegrate: true),
                ["spm", "add", "--xcodeproj", "ios/ExampleApp.xcodeproj", "--productName", "ExampleApp", "--deintegrate"]
            ),
            (.update, ["spm", "update"]),
            (.deinit, ["spm", "deinit"]),
            (.scaffold, ["spm", "scaffold"]),
            (.sync, ["spm", "sync"]),
        ] as [(ReactNativeSPMAction?, [String])]
    )
    func reactNativeSPMActions(action: ReactNativeSPMAction?, expected: [String]) {
        #expect(Self.reactNative().spm(action).command().arguments == ["react-native"] + expected)
    }

    @Test("spm renders its shared options after the action")
    func reactNativeSPMOptions() {
        #expect(
            Self.reactNative().spm(.update, version: "0.89.1", yes: true, artifacts: "artifacts", download: .skip, skipCodegen: true)
                .command().arguments == [
                    "react-native", "spm", "update", "--version", "0.89.1", "--yes", "--artifacts", "artifacts", "--download", "skip",
                    "--skipCodegen",
                ])
    }

    @Test("init renders the project name first and every option")
    func reactNativeInitProject() {
        #expect(
            Self.reactNative().initProject(
                "ExampleApp",
                version: "0.89.1",
                template: "example-template",
                pm: .bun,
                directory: "apps/example",
                title: "Example App",
                skipInstall: true,
                installPods: false,
                skipSPM: true,
                packageName: "com.example.app",
                skipGitInit: true,
                replaceDirectory: true,
                yarnConfigOptions: ["nodeLinker": "node-modules", "enableTelemetry": "false"]
            ).command().arguments == [
                "react-native", "init", "ExampleApp", "--version", "0.89.1", "--template", "example-template", "--pm", "bun",
                "--directory", "apps/example", "--title", "Example App", "--skip-install", "--install-pods", "false", "--skip-spm",
                "--package-name", "com.example.app", "--skip-git-init", "--replace-directory", "true", "--yarn-config-options",
                "enableTelemetry=false,nodeLinker=node-modules",
            ])
        #expect(
            Self.reactNative().initProject("ExampleApp", installPods: true).command().arguments == [
                "react-native", "init", "ExampleApp", "--install-pods", "true",
            ])
    }

    @Test("Verbose persists across operations, renders once, and stays off --version")
    func reactNativeVerbose() {
        let verbose = Self.reactNative().verbose()
        #expect(verbose.buildIOS(mode: .debug).command().arguments == ["react-native", "build-ios", "--mode", "Debug", "--verbose"])
        #expect(verbose.verbose().doctor().command().arguments == ["react-native", "doctor", "--verbose"])
        #expect(Self.reactNative().start().verbose().command().arguments == ["react-native", "start", "--verbose"])
        #expect(
            verbose.info().trailingArguments(["--extra"]).command().arguments == ["react-native", "info", "--verbose", "--extra"])
        #expect(verbose.custom(["link-assets"]).command().arguments == ["react-native", "link-assets", "--verbose"])
        #expect(verbose.version().command().arguments == ["react-native", "--version"])
        #expect(verbose.version().info().command().arguments == ["react-native", "info", "--verbose"])
        #expect(verbose.custom([]).command().arguments == ["react-native"])
        #expect(verbose.verbose(false).info().command().arguments == ["react-native", "info"])
        #expect(verbose.command().arguments == ["react-native"])
    }

    @Test("Closed value sets carry the tool's spellings")
    func reactNativeRawValues() {
        #expect(
            ReactNativeCleanGroup.allCases.map(\.rawValue) == ["android", "cocoapods", "metro", "bun", "watchman", "yarn", "npm"])
        #expect(ReactNativePackageManager.allCases.map(\.rawValue) == ["npm", "yarn", "bun"])
        #expect(ReactNativeSPMDownloadPolicy.allCases.map(\.rawValue) == ["auto", "skip", "force"])
        #expect(ReactNativeCodegenPlatform.allCases.map(\.rawValue) == ["android", "ios", "all"])
        #expect(ReactNativeCodegenSource.allCases.map(\.rawValue) == ["app", "library"])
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
        #expect(
            Self.reactNative().buildIOS(xcconfig: "-odd.xcconfig").command().arguments == [
                "react-native", "build-ios", "--xcconfig=-odd.xcconfig",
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
