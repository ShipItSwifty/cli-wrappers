import SwiftyShell
import Testing

@testable import FlutterKit

@Suite("Flutter operations")
struct FlutterOperationTests {
    private static func flutter() -> Flutter {
        Flutter(context: ShellContext(environment: [:]), executablePath: "flutter")
    }

    @Test(
        "Every added operation emits its full argv at the tool's defaults",
        arguments: [
            ({ @Sendable in $0.pubUpgrade() }, ["pub", "upgrade"]),
            ({ @Sendable in $0.pubDowngrade() }, ["pub", "downgrade"]),
            ({ @Sendable in $0.pubOutdated() }, ["pub", "outdated"]),
            ({ @Sendable in $0.pubDeps() }, ["pub", "deps"]),
            ({ @Sendable in $0.pubAdd(["http"]) }, ["pub", "add", "http"]),
            ({ @Sendable in $0.pubRemove(["http"]) }, ["pub", "remove", "http"]),
            ({ @Sendable in $0.create("example_app") }, ["create", "example_app"]),
            ({ @Sendable in $0.genL10n() }, ["gen-l10n"]),
            ({ @Sendable in $0.launchEmulator(device: "Pixel_9") }, ["emulators", "--launch", "Pixel_9"]),
            ({ @Sendable in $0.createEmulator() }, ["emulators", "--create"]),
            ({ @Sendable in $0.attach() }, ["attach"]),
            ({ @Sendable in $0.logs() }, ["logs"]),
            ({ @Sendable in $0.screenshot() }, ["screenshot"]),
            ({ @Sendable in $0.symbolize(debugInfo: "app.symbols") }, ["symbolize", "--debug-info=app.symbols"]),
            ({ @Sendable in $0.precache() }, ["precache"]),
            ({ @Sendable in $0.config() }, ["config"]),
            ({ @Sendable in $0.channel() }, ["channel"]),
            ({ @Sendable in $0.upgrade() }, ["upgrade"]),
            ({ @Sendable in $0.downgrade() }, ["downgrade"]),
            ({ @Sendable in $0.analytics(enabled: true) }, ["--enable-analytics"]),
            ({ @Sendable in $0.analytics(enabled: false) }, ["--disable-analytics"]),
        ] as [(@Sendable (Flutter) -> Flutter, [String])]
    )
    func defaults(build: @Sendable (Flutter) -> Flutter, expected: [String]) {
        #expect(build(Self.flutter()).command().arguments == expected)
    }

    // MARK: - Global options

    @Test("Global options render before the subcommand and survive operation changes in either order")
    func globalOptions() {
        #expect(
            Self.flutter().verbose().suppressAnalytics().color(false).versionCheck(false).analyze().command().arguments == [
                "--verbose", "--suppress-analytics", "--no-color", "--no-version-check", "analyze",
            ])
        #expect(Self.flutter().analyze().verbose().command().arguments == ["--verbose", "analyze"])
        #expect(Self.flutter().verbose().pubGet().clean().command().arguments == ["--verbose", "clean"])
        #expect(
            Self.flutter().color(true).versionCheck(true).custom(["precache"]).command().arguments == [
                "--color", "--version-check", "precache",
            ])
        #expect(
            Self.flutter().suppressAnalytics().version(machine: true).command().arguments == [
                "--suppress-analytics", "--version", "--machine",
            ])
    }

    @Test("Global setters are idempotent and can be turned off again")
    func globalSettersTwice() {
        #expect(Self.flutter().verbose().verbose().doctor().command().arguments == ["--verbose", "doctor"])
        #expect(Self.flutter().verbose().verbose(false).doctor().command().arguments == ["doctor"])
        #expect(Self.flutter().suppressAnalytics().suppressAnalytics().doctor().command().arguments == ["--suppress-analytics", "doctor"])
        #expect(Self.flutter().color(false).color(nil).doctor().command().arguments == ["doctor"])
        #expect(Self.flutter().versionCheck(true).versionCheck(false).doctor().command().arguments == ["--no-version-check", "doctor"])
    }

    @Test("Global options follow the launcher and precede trailing arguments")
    func globalOptionsWithLauncher() {
        let command = Flutter(context: ShellContext(environment: [:]), launcher: ["fvm"]).verbose().build(.apk()).trailingArguments(["--x"])
            .command()
        #expect(command.executableName == "fvm")
        #expect(command.arguments == ["flutter", "--verbose", "build", "apk", "--x"])
    }

    // MARK: - Project

    @Test("pub subcommands render every option, with packages last")
    func pub() {
        #expect(
            Self.flutter().pubGet(offline: false, enforceLockfile: true, dryRun: true, precompile: false, example: false).command()
                .arguments
                == ["pub", "get", "--no-offline", "--enforce-lockfile", "--dry-run", "--no-precompile", "--no-example"])
        #expect(
            Self.flutter().pubUpgrade(
                ["http", "path"], offline: true, dryRun: true, precompile: true, tighten: true, unlockTransitive: true, majorVersions: true,
                example: true
            ).command().arguments == [
                "pub", "upgrade", "--offline", "--dry-run", "--precompile", "--tighten", "--unlock-transitive", "--major-versions",
                "--example", "http", "path",
            ])
        #expect(
            Self.flutter().pubDowngrade(["http"], offline: false, dryRun: true, tighten: true, example: false).command().arguments == [
                "pub", "downgrade", "--no-offline", "--dry-run", "--tighten", "--no-example", "http",
            ])
        #expect(
            Self.flutter().pubOutdated(
                json: true, dependencyOverrides: false, devDependencies: false, prereleases: true, showAll: true, transitive: false
            ).command().arguments == [
                "pub", "outdated", "--json", "--no-dependency-overrides", "--no-dev-dependencies", "--prereleases", "--show-all",
                "--no-transitive",
            ])
        #expect(
            Self.flutter().pubDeps(style: .compact, dev: false, executables: true, json: true).command().arguments == [
                "pub", "deps", "--style=compact", "--no-dev", "--executables", "--json",
            ])
        #expect(
            Self.flutter().pubAdd(["dev:test", "http@^1.2.0"], offline: true, dryRun: true, precompile: false, example: false).command()
                .arguments == ["pub", "add", "--offline", "--dry-run", "--no-precompile", "--no-example", "dev:test", "http@^1.2.0"])
        #expect(
            Self.flutter().pubRemove(["http"], offline: false, dryRun: true, precompile: true, example: true).command().arguments == [
                "pub", "remove", "--no-offline", "--dry-run", "--precompile", "--example", "http",
            ])
        #expect(Self.flutter().pubUpgrade([]).command().arguments == ["pub", "upgrade"])
    }

    @Test("clean, analyze, and create render every option")
    func projectCommands() {
        #expect(Self.flutter().clean(scheme: "Runner").command().arguments == ["clean", "--scheme", "Runner"])
        #expect(
            Self.flutter().analyze(
                currentPackage: false, watch: true, write: "analysis.txt", suggestions: true, pub: false, congratulate: false,
                fatalInfos: false, fatalWarnings: true
            ).command().arguments == [
                "analyze", "--no-current-package", "--watch", "--write=analysis.txt", "--suggestions", "--no-pub", "--no-congratulate",
                "--no-fatal-infos", "--fatal-warnings",
            ])
        #expect(
            Self.flutter().create(
                "example_app", template: .plugin, org: "com.example", projectName: "example_app", description: "An example",
                platforms: [.ios, .android], androidLanguage: .kotlin, empty: true, pub: false, offline: true, overwrite: true
            ).command().arguments == [
                "create", "--template=plugin", "--org=com.example", "--project-name=example_app", "--description=An example",
                "--platforms=ios,android", "--android-language=kotlin", "--empty", "--no-pub", "--offline", "--overwrite", "example_app",
            ])
        #expect(Self.flutter().create("-odd dir", platforms: []).command().arguments == ["create", "--", "-odd dir"])
        #expect(
            Self.flutter().create("-odd", pub: false).trailingArguments(["--quiet"]).command().arguments == [
                "create", "--no-pub", "--quiet", "--", "-odd",
            ])
    }

    @Test("gen-l10n renders every option, with repeated locales in order")
    func genL10n() {
        let command = Self.flutter().genL10n(
            arbDir: "lib/l10n", templateArbFile: "app_en.arb", outputDir: "lib/gen", outputLocalizationFile: "app_localizations.dart",
            outputClass: "AppStrings", untranslatedMessagesFile: "untranslated.json", preferredSupportedLocales: ["en", "fr"],
            header: "/// Generated", headerFile: "header.txt", useDeferredLoading: true, genInputsAndOutputsList: "build",
            projectDir: "/work/app", requiredResourceAttributes: true, nullableGetter: false, format: true, useEscaping: true,
            suppressWarnings: true, relaxSyntax: true, useNamedParameters: false
        ).command()
        #expect(
            command.arguments == [
                "gen-l10n", "--arb-dir=lib/l10n", "--template-arb-file=app_en.arb", "--output-dir=lib/gen",
                "--output-localization-file=app_localizations.dart", "--output-class=AppStrings",
                "--untranslated-messages-file=untranslated.json", "--preferred-supported-locales=en", "--preferred-supported-locales=fr",
                "--header=/// Generated", "--header-file=header.txt", "--use-deferred-loading", "--gen-inputs-and-outputs-list=build",
                "--project-dir=/work/app", "--required-resource-attributes", "--no-nullable-getter", "--format", "--use-escaping",
                "--suppress-warnings", "--relax-syntax", "--no-use-named-parameters",
            ])
    }

    // MARK: - Devices, install, run

    @Test("Device commands render discovery options and their own options")
    func deviceCommands() {
        #expect(
            Self.flutter().devices(machine: true, deviceTimeout: 30, deviceConnection: .attached).command().arguments == [
                "devices", "--machine", "--device-timeout=30", "--device-connection=attached",
            ])
        #expect(
            Self.flutter().launchEmulator(device: "Pixel_9", cold: true).command().arguments == [
                "emulators", "--launch", "Pixel_9", "--cold",
            ])
        #expect(Self.flutter().createEmulator(name: "ci").command().arguments == ["emulators", "--create", "--name", "ci"])
        #expect(
            Self.flutter().install(
                device: "D", mode: .release, useApplicationBinary: "app.apk", flavor: "prod", uninstallOnly: true, deviceUser: 10,
                deviceTimeout: 20, deviceConnection: .wireless
            ).command().arguments == [
                "install", "-d", "D", "--release", "--use-application-binary=app.apk", "--flavor", "prod", "--uninstall-only",
                "--device-user=10", "--device-timeout=20", "--device-connection=wireless",
            ])
        #expect(
            Self.flutter().logs(device: "D", clear: true, deviceTimeout: 10, deviceConnection: .attached).command().arguments == [
                "logs", "-d", "D", "--clear", "--device-timeout=10", "--device-connection=attached",
            ])
        #expect(
            Self.flutter().screenshot(
                device: "D", out: "shot.png", type: .skia, vmServiceURL: "http://127.0.0.1:8181/", deviceTimeout: 10,
                deviceConnection: .wireless
            ).command().arguments == [
                "screenshot", "-d", "D", "--out=shot.png", "--type=skia", "--vm-service-url=http://127.0.0.1:8181/", "--device-timeout=10",
                "--device-connection=wireless",
            ])
    }

    @Test("run renders every option, with the machine flag last")
    func runApp() {
        let command = Self.flutter().runApp(
            device: "D", mode: .debug, flavor: "dev", target: "lib/main_dev.dart", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["env.json"], pub: false, useApplicationBinary: "app.ipa", route: "/settings",
            dartEntrypointArgs: ["--flag", "two words"], hot: false, build: false, startPaused: true, traceStartup: true,
            pidFile: "flutter.pid", trackWidgetCreation: false, deviceUser: 10, deviceTimeout: 30, deviceConnection: .attached,
            machine: true
        ).command()
        #expect(
            command.arguments == [
                "run", "-d", "D", "--debug", "--flavor", "dev", "--target", "lib/main_dev.dart", "--dart-define=A=1",
                "--dart-define-from-file=env.json", "--no-pub", "--use-application-binary=app.ipa", "--route=/settings",
                "--dart-entrypoint-args=--flag", "--dart-entrypoint-args=two words", "--no-hot", "--no-build", "--start-paused",
                "--trace-startup", "--pid-file=flutter.pid", "--no-track-widget-creation", "--device-user=10", "--device-timeout=30",
                "--device-connection=attached", "--machine",
            ])
        #expect(
            Self.flutter().runApp(device: "D", hot: true, build: true, startPaused: false).command().arguments == [
                "run", "-d", "D", "--hot", "--build", "--no-start-paused",
            ])
    }

    @Test("attach renders every option")
    func attach() {
        let command = Self.flutter().attach(
            device: "D", appID: "com.example.app", debugURL: "http://127.0.0.1:8181/abc=/", target: "lib/main.dart", profile: true,
            dartDefines: ["A": "1"], dartDefineFromFiles: ["env.json"], pidFile: "p.pid", trackWidgetCreation: true, deviceUser: 0,
            deviceTimeout: 5, deviceConnection: .both, machine: true
        ).command()
        #expect(
            command.arguments == [
                "attach", "-d", "D", "--app-id=com.example.app", "--debug-url=http://127.0.0.1:8181/abc=/", "--target", "lib/main.dart",
                "--profile", "--dart-define=A=1", "--dart-define-from-file=env.json", "--pid-file=p.pid", "--track-widget-creation",
                "--device-user=0", "--device-timeout=5", "--device-connection=both", "--machine",
            ])
    }

    @Test("symbolize renders unit symbols in id order")
    func symbolize() {
        #expect(
            Self.flutter().symbolize(
                debugInfo: "symbols/app.android-arm64.symbols", input: "crash.txt", output: "out.txt",
                unitIDDebugInfo: [3: "u3.so", 2: "u2.so"]
            ).command().arguments == [
                "symbolize", "--debug-info=symbols/app.android-arm64.symbols", "--unit-id-debug-info=2:u2.so",
                "--unit-id-debug-info=3:u3.so", "--input=crash.txt", "--output=out.txt",
            ])
    }

    // MARK: - Test and drive

    @Test("test renders every option, with paths last")
    func test() {
        let command = Self.flutter().test(
            paths: ["test/unit"], device: "D", machine: true, coverage: true, name: "login", flavor: "qa", plainName: "signs in",
            tags: "fast && !flaky", excludeTags: "slow", reporter: .expanded,
            fileReporter: FlutterTestFileReporter(.json, path: "reports/tests.json"), concurrency: 4, totalShards: 3, shardIndex: 1,
            coveragePath: "cov/lcov.info", branchCoverage: true, mergeCoverage: true, coveragePackages: ["^example_", "core"],
            updateGoldens: true, failFast: true, runSkipped: false, timeout: "2x", ignoreTimeouts: true,
            testRandomizeOrderingSeed: "random", dartDefines: ["A": "1"], dartDefineFromFiles: ["env.json"], pub: false, testAssets: false,
            startPaused: true, uninstall: false, wasm: true, deviceUser: 10
        ).command()
        #expect(
            command.arguments == [
                "test", "-d", "D", "--machine", "--coverage", "--name", "login", "--flavor", "qa", "--plain-name=signs in",
                "--tags=fast && !flaky", "--exclude-tags=slow", "--reporter=expanded", "--file-reporter=json:reports/tests.json",
                "--concurrency=4", "--total-shards=3", "--shard-index=1", "--coverage-path=cov/lcov.info", "--branch-coverage",
                "--merge-coverage", "--coverage-package=^example_", "--coverage-package=core", "--update-goldens", "--fail-fast",
                "--no-run-skipped", "--timeout=2x", "--ignore-timeouts", "--test-randomize-ordering-seed=random", "--dart-define=A=1",
                "--dart-define-from-file=env.json", "--no-pub", "--no-test-assets", "--start-paused", "--no-uninstall", "--wasm",
                "--device-user=10", "test/unit",
            ])
        #expect(Self.flutter().test(coveragePackages: [], dartDefines: [:], dartDefineFromFiles: []).command().arguments == ["test"])
    }

    @Test("drive renders every option")
    func drive() {
        let command = Self.flutter().drive(
            driver: "test_driver/app_test.dart", target: "integration_test/app_test.dart", device: "chrome", mode: .profile, flavor: "qa",
            dartDefines: ["A": "1"], dartDefineFromFiles: ["env.json"], pub: false, useApplicationBinary: "app.apk", route: "/home",
            keepAppRunning: true, useExistingApp: "http://127.0.0.1:8181/", screenshot: "shots", timeout: 600, browserName: .firefox,
            browserDimension: "1600x1024@2", headless: false, androidEmulator: false, chromeBinary: "/opt/chrome", driverPort: 4444,
            profileMemory: "memory.json", deviceUser: 10, deviceTimeout: 30, deviceConnection: .attached
        ).command()
        #expect(
            command.arguments == [
                "drive", "--driver", "test_driver/app_test.dart", "--target", "integration_test/app_test.dart", "-d", "chrome", "--profile",
                "--flavor", "qa", "--dart-define=A=1", "--dart-define-from-file=env.json", "--no-pub", "--use-application-binary=app.apk",
                "--route=/home", "--keep-app-running", "--use-existing-app=http://127.0.0.1:8181/", "--screenshot=shots", "--timeout=600",
                "--browser-name=firefox", "--browser-dimension=1600x1024@2", "--no-headless", "--no-android-emulator",
                "--chrome-binary=/opt/chrome", "--driver-port=4444", "--profile-memory=memory.json", "--device-user=10",
                "--device-timeout=30", "--device-connection=attached",
            ])
    }

    // MARK: - Toolchain

    @Test("SDK commands render every option")
    func sdkCommands() {
        #expect(Self.flutter().doctor(androidLicenses: true).command().arguments == ["doctor", "--android-licenses"])
        #expect(
            Self.flutter().precache(
                allPlatforms: true, force: true, ios: true, web: false, linux: false, windows: false, macos: true, fuchsia: false,
                universal: false
            ).command().arguments == [
                "precache", "--all-platforms", "--force", "--ios", "--no-web", "--no-linux", "--no-windows", "--macos", "--no-fuchsia",
                "--no-universal",
            ])
        #expect(Self.flutter().channel("beta", cacheArtifacts: false).command().arguments == ["channel", "--no-cache-artifacts", "beta"])
        #expect(Self.flutter().upgrade(force: true, verifyOnly: true).command().arguments == ["upgrade", "--force", "--verify-only"])
    }

    @Test("config renders its settings in order")
    func config() {
        let settings: [FlutterConfigSetting] = [
            .list, .clearFeatures, .clearIOSSigningSettings, .androidSDK("/opt/android-sdk"), .androidStudioDir("/opt/studio"),
            .jdkDir("/opt/jdk"), .buildDir("out"), .enableWeb(false), .enableLinuxDesktop(true), .enableMacOSDesktop(false),
            .enableWindowsDesktop(true), .enableAndroid(true), .enableIOS(false), .enableCustomDevices(true), .cliAnimations(false),
            .enableNativeAssets(true), .enableSwiftPackageManager(true), .omitLegacyVersionFile(false), .enableLLDBDebugging(true),
            .enableUISceneMigration(false), .enableRISCV64(true), FlutterConfigSetting("--no-analytics"),
        ]
        #expect(
            Self.flutter().config(settings).command().arguments == [
                "config", "--list", "--clear-features", "--clear-ios-signing-settings", "--android-sdk", "/opt/android-sdk",
                "--android-studio-dir", "/opt/studio", "--jdk-dir", "/opt/jdk", "--build-dir=out", "--no-enable-web",
                "--enable-linux-desktop", "--no-enable-macos-desktop", "--enable-windows-desktop", "--enable-android", "--no-enable-ios",
                "--enable-custom-devices", "--no-cli-animations", "--enable-native-assets", "--enable-swift-package-manager",
                "--no-omit-legacy-version-file", "--enable-lldb-debugging", "--no-enable-uiscene-migration", "--enable-riscv64",
                "--no-analytics",
            ])
        #expect(Self.flutter().config([.androidSDK("")]).command().arguments == ["config", "--android-sdk", ""])
    }

    @Test("Selecting another operation drops the previous one's options and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.flutter().runApp(device: "D", route: "/x").trailingArguments(["--trace-skia"]).logs(device: "E").command().arguments == [
                "logs", "-d", "E",
            ])
        #expect(Self.flutter().pubAdd(["http"]).pubRemove(["path"]).command().arguments == ["pub", "remove", "path"])
    }

    @Test("Value sets carry the tool's spellings")
    func rawValues() {
        #expect(FlutterDeviceConnection.allCases.map(\.rawValue) == ["both", "attached", "wireless"])
        #expect(FlutterTestReporter.allCases.map(\.rawValue) == ["compact", "expanded", "failures-only", "github", "json", "silent"])
        #expect(FlutterDriveBrowser.allCases.map(\.rawValue) == ["android-chrome", "chrome", "edge", "firefox", "ios-safari", "safari"])
        #expect(FlutterScreenshotType.allCases.map(\.rawValue) == ["device", "skia"])
        #expect(FlutterCreateTemplate.allCases.map(\.rawValue) == ["app", "module", "package", "package_ffi", "plugin"])
        #expect(FlutterCreatePlatform.allCases.map(\.rawValue) == ["ios", "android", "windows", "linux", "macos", "web", "darwin"])
        #expect(FlutterAndroidLanguage.allCases.map(\.rawValue) == ["java", "kotlin"])
        #expect(FlutterPubDepsStyle.allCases.map(\.rawValue) == ["compact", "tree", "list"])
        #expect(FlutterTestFileReporter(.github, path: "a b.txt").arguments == ["--file-reporter=github:a b.txt"])
    }
}
