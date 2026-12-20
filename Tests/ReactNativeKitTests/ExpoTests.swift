import SwiftyShell
import Testing

@testable import ReactNativeKit

@Suite("Expo")
struct ExpoTests {
    private static func expo(_ runner: JSPackageRunner = .npx) -> Expo {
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
            ({ @Sendable in $0.serve() }, ["expo", "serve"]),
            ({ @Sendable in $0.install() }, ["expo", "install"]),
            ({ @Sendable in $0.customize([]) }, ["expo", "customize"]),
            ({ @Sendable in $0.lint() }, ["expo", "lint"]),
            ({ @Sendable in $0.login() }, ["expo", "login"]),
            ({ @Sendable in $0.logout() }, ["expo", "logout"]),
            ({ @Sendable in $0.whoami() }, ["expo", "whoami"]),
            ({ @Sendable in $0.commandPs() }, ["expo", "command:ps"]),
            ({ @Sendable in $0.commandEvents() }, ["expo", "command:events"]),
            ({ @Sendable in $0.version() }, ["expo", "--version"]),
        ] as [(@Sendable (Expo) -> Expo, [String])]
    )
    func defaults(build: @Sendable (Expo) -> Expo, expected: [String]) {
        let command = build(Self.expo()).command()
        #expect(command.executableName == "npx")
        #expect(command.arguments == expected)
    }

    @Test(
        "Prebuild renders the platform, the clean tri-state, and --no-install",
        arguments: [
            (ExpoPrebuildPlatform?.some(.ios), Bool?.some(true), false, ["--platform=ios", "--clean", "--no-install"]),
            (.android, false, true, ["--platform=android", "--no-clean"]),
            (.all, nil, true, ["--platform=all"]),
            (nil, nil, false, ["--no-install"]),
        ] as [(ExpoPrebuildPlatform?, Bool?, Bool, [String])]
    )
    func prebuild(platform: ExpoPrebuildPlatform?, clean: Bool?, install: Bool, expected: [String]) {
        #expect(
            Self.expo().prebuild(platform: platform, clean: clean, install: install).command().arguments == ["expo", "prebuild"] + expected)
    }

    @Test("run:ios and run:android render every option")
    func runs() {
        #expect(
            Self.expo().runIOS(device: "iPhone 16", configuration: .release, bundler: false).command().arguments == [
                "expo", "run:ios", "--configuration=Release", "--device", "iPhone 16", "--no-bundler",
            ])
        #expect(Self.expo().runIOS(configuration: .other("Staging")).command().arguments == ["expo", "run:ios", "--configuration=Staging"])
        #expect(
            Self.expo().runAndroid(device: "emulator-5554", variant: .other("freeDebug"), package: "com.example.app", bundler: false)
                .command().arguments == [
                    "expo", "run:android", "--variant=freeDebug", "--device", "emulator-5554", "--app-id=com.example.app", "--no-bundler",
                ])
    }

    @Test("start, export, and config render every option")
    func otherOperations() {
        #expect(Self.expo().start(port: 8081, clear: true).command().arguments == ["expo", "start", "--port", "8081", "--clear"])
        #expect(
            Self.expo().export(platforms: [.ios, .android], outputDir: "out dir").command().arguments == [
                "expo", "export", "--platform", "ios", "--platform", "android", "--output-dir=out dir",
            ])
        #expect(Self.expo().export(platforms: []).command().arguments == ["expo", "export"])
        #expect(
            Self.expo().config(json: true, full: true, type: .public).command().arguments == [
                "expo", "config", "--full", "--json", "--type=public",
            ])
        #expect(Self.expo().config(json: true).command().arguments == ["expo", "config", "--json"])
    }

    @Test("Closed value sets carry the tool's spellings")
    func rawValues() {
        #expect(ExpoPrebuildPlatform.allCases.map(\.rawValue) == ["ios", "android", "all"])
        #expect(ExpoExportPlatform.allCases.map(\.rawValue) == ["ios", "android", "web", "all"])
        #expect(ExpoConfigType.allCases.map(\.rawValue) == ["public", "prebuild", "introspect"])
        #expect(ExpoPackageManager.allCases.map(\.arguments) == [["--npm"], ["--yarn"], ["--pnpm"], ["--bun"]])
        #expect(
            ExpoDevServerHost.allCases.map(\.arguments) == [
                ["--host=lan"], ["--host=tunnel"], ["--host=localhost"], ["--offline"],
            ])
        #expect(ExpoStartApp.allCases.map(\.arguments) == [["--dev-client"], ["--go"]])
        #expect(ExpoSourceMapMode.allCases.map(\.rawValue) == ["external", "inline"])
    }

    @Test("prebuild renders the package manager, template, and pinned dependencies")
    func expoPrebuildOptions() {
        #expect(
            Self.expo().prebuild(
                platform: .android,
                packageManager: .pnpm,
                template: "template.tgz",
                skipDependencyUpdate: ["react-native", "react"]
            ).command().arguments == [
                "expo", "prebuild", "--platform=android", "--pnpm", "--template=template.tgz",
                "--skip-dependency-update=react-native,react",
            ])
        #expect(Self.expo().prebuild(skipDependencyUpdate: []).command().arguments == ["expo", "prebuild"])
    }

    @Test("run:ios and run:android render the build, binary, and port options")
    func expoRunOptions() {
        #expect(
            Self.expo().runIOS(
                device: "generic",
                configuration: .release,
                scheme: "ExampleApp",
                binary: "build/ExampleApp.app",
                output: "build",
                port: 8082,
                buildCache: false,
                install: false
            ).command().arguments == [
                "expo", "run:ios", "--configuration=Release", "--device", "generic", "--scheme", "ExampleApp",
                "--binary=build/ExampleApp.app", "--output=build", "--port", "8082", "--no-build-cache", "--no-install",
            ])
        #expect(
            Self.expo().runAndroid(variant: .release, binary: "app.aab", port: 8083, buildCache: false, install: false).command()
                .arguments == [
                    "expo", "run:android", "--variant=release", "--binary=app.aab", "--port", "8083", "--no-build-cache", "--no-install",
                ])
    }

    @Test("start renders every dev server option")
    func expoStartOptions() {
        #expect(
            Self.expo().start(
                port: 8081,
                clear: true,
                host: .tunnel,
                app: .devClient,
                scheme: "exampleapp",
                dev: false,
                minify: true,
                maxWorkers: 2,
                privateKeyPath: "keys/private-key.pem",
                android: true,
                ios: true,
                web: true
            ).command().arguments == [
                "expo", "start", "--port", "8081", "--clear", "--host=tunnel", "--dev-client", "--scheme=exampleapp", "--no-dev",
                "--minify", "--max-workers", "2", "--private-key-path=keys/private-key.pem", "--android", "--ios", "--web",
            ])
        #expect(Self.expo().start(host: .offline, app: .expoGo).command().arguments == ["expo", "start", "--offline", "--go"])
        #expect(Self.expo().serve(port: 3000).command().arguments == ["expo", "serve", "--port", "3000"])
    }

    @Test("export renders every bundling option")
    func expoExportOptions() {
        #expect(
            Self.expo().export(
                platforms: [.web],
                outputDir: "dist",
                dev: true,
                minify: false,
                bytecode: false,
                ssg: false,
                sourceMaps: .inline,
                dumpAssetmap: true,
                maxWorkers: 4,
                clear: true
            ).command().arguments == [
                "expo", "export", "--platform", "web", "--output-dir=dist", "--dev", "--no-minify", "--no-bytecode", "--no-ssg",
                "--source-maps", "inline", "--dump-assetmap", "--max-workers", "4", "--clear",
            ])
        #expect(Self.expo().export(sourceMaps: .external).command().arguments == ["expo", "export", "--source-maps", "external"])
    }

    @Test(
        "install renders packages, the check or fix mode, and package manager arguments after --",
        arguments: [
            (ExpoInstallMode?.none, ["expo", "install", "react-native-svg", "--yarn", "--", "--exact"]),
            (.check(), ["expo", "install", "react-native-svg", "--check", "--yarn", "--", "--exact"]),
            (.check(json: true), ["expo", "install", "react-native-svg", "--check", "--json", "--yarn", "--", "--exact"]),
            (.fix, ["expo", "install", "react-native-svg", "--fix", "--yarn", "--", "--exact"]),
        ] as [(ExpoInstallMode?, [String])]
    )
    func expoInstall(mode: ExpoInstallMode?, expected: [String]) {
        #expect(
            Self.expo().install(["react-native-svg"], mode: mode, packageManager: .yarn, packageManagerArguments: ["--exact"]).command()
                .arguments == expected)
    }

    @Test("install saves dev dependencies")
    func expoInstallDev() {
        #expect(
            Self.expo().install(["jest-expo", "jest"], dev: true).command().arguments == [
                "expo", "install", "jest-expo", "jest", "--dev",
            ])
    }

    @Test("install, customize, and lint keep trailing arguments before -- and drop both on a new operation")
    func expoPassthrough() {
        #expect(
            Self.expo().install(["expo-camera"], packageManagerArguments: ["--legacy-peer-deps"]).trailingArguments(["--npm"])
                .command().arguments == ["expo", "install", "expo-camera", "--npm", "--", "--legacy-peer-deps"])
        #expect(
            Self.expo().customize(["metro.config.js", "babel.config.js"], packageManagerArguments: ["--silent"]).command().arguments
                == ["expo", "customize", "metro.config.js", "babel.config.js", "--", "--silent"])
        #expect(Self.expo().install([], packageManagerArguments: ["--x"]).whoami().command().arguments == ["expo", "whoami"])
        #expect(Self.expo().install(packageManagerArguments: []).command().arguments == ["expo", "install"])
    }

    @Test("lint renders paths first, every option, and ESLint arguments after --")
    func expoLintOptions() {
        #expect(
            Self.expo().lint(
                ["src", "app dir"],
                ext: [".js", ".ts"],
                config: "eslint.config.js",
                cache: false,
                fix: true,
                fixTypes: ["problem", "layout"],
                ignore: false,
                ignorePatterns: ["build/**", "dist/**"],
                quiet: true,
                maxWarnings: 0,
                eslintArguments: ["--no-error-on-unmatched-pattern"]
            ).command().arguments == [
                "expo", "lint", "src", "app dir", "--ext", ".js", "--ext", ".ts", "--config", "eslint.config.js", "--no-cache", "--fix",
                "--fix-type", "problem", "--fix-type", "layout", "--no-ignore", "--ignore-pattern", "build/**", "--ignore-pattern",
                "dist/**", "--quiet", "--max-warnings", "0", "--", "--no-error-on-unmatched-pattern",
            ])
    }

    @Test("login renders credentials, SSO, and the browser tri-state")
    func expoLoginOptions() {
        #expect(
            Self.expo().login(username: "example-user", password: .stdin, otp: "123456", browser: false).command().arguments == [
                "expo", "login", "--username=example-user", "--password=-", "--otp=123456", "--no-browser",
            ])
        #expect(
            Self.expo().login(password: .plain("example-password")).command().arguments == [
                "expo", "login", "--password=example-password",
            ])
        #expect(Self.expo().login(sso: true, browser: true).command().arguments == ["expo", "login", "--sso", "--browser"])
        #expect(ExpoPassword.stdin.argumentValue == "-")
    }

    @Test("command:ps and command:events render the selector first and every option")
    func expoRecordedSessions() {
        #expect(
            Self.expo().commandPs("expo start", active: true, json: true).command().arguments == [
                "expo", "command:ps", "expo start", "--active", "--json",
            ])
        #expect(
            Self.expo().commandEvents("12345", since: "5m", filters: ["metro:bundling", "cli"], spans: true, tail: true).command()
                .arguments == [
                    "expo", "command:events", "12345", "--since", "5m", "--filter", "metro:bundling", "--filter", "cli", "--spans",
                    "--tail",
                ])
        #expect(Self.expo().commandEvents(filters: []).command().arguments == ["expo", "command:events"])
    }

    @Test("The runner selects the launcher and survives operation changes")
    func runners() {
        let pnpm = Self.expo(.pnpm).prebuild().config().command()
        #expect(pnpm.executableName == "pnpm")
        #expect(pnpm.arguments == ["exec", "expo", "config"])
        let direct = Self.expo(.direct(path: "node_modules/.bin/expo")).prebuild().config().command()
        #expect(direct.executableName == "node_modules/.bin/expo")
        #expect(direct.arguments == ["config"])
        let custom = Self.expo(.custom(executable: "npm", arguments: ["exec", "--"])).custom(["install", "--check"]).command()
        #expect(custom.executableName == "npm")
        #expect(custom.arguments == ["exec", "--", "expo", "install", "--check"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(Self.expo().prebuild(clean: true).trailingArguments(["--a"]).config().command().arguments == ["expo", "config"])
        #expect(Self.expo().export(platforms: [.web], outputDir: "dist").start().command().arguments == ["expo", "start"])
    }

    @Test("Custom selects an unmodelled operation")
    func custom() {
        #expect(Self.expo().custom(["install", "--check"]).command().arguments == ["expo", "install", "--check"])
        #expect(Self.expo().start().custom(["whoami"]).command().arguments == ["expo", "whoami"])
        #expect(Self.expo().custom([]).command().arguments == ["expo"])
    }

    @Test("Trailing arguments follow the operation and a second call replaces the first")
    func trailingArguments() {
        #expect(
            Self.expo().prebuild().trailingArguments(["--template", "t.tgz"]).command().arguments == [
                "expo", "prebuild", "--template", "t.tgz",
            ])
        #expect(
            Self.expo().prebuild().trailingArguments(["--a"]).trailingArguments(["--b"]).command().arguments == ["expo", "prebuild", "--b"])
        #expect(Self.expo().prebuild().trailingArguments(["--a"]).trailingArguments([]).command().arguments == ["expo", "prebuild"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            Self.expo().runIOS(device: "My iPhone", configuration: .other("Ad Hoc")).command().arguments == [
                "expo", "run:ios", "--configuration=Ad Hoc", "--device", "My iPhone",
            ])
        #expect(
            Self.expo().login(username: "-user", password: .plain("-secret=a=b"), otp: "-1").command().arguments == [
                "expo", "login", "--username=-user", "--password=-secret=a=b", "--otp=-1",
            ])
        #expect(
            Self.expo().prebuild(template: "-template dir/t.tgz", skipDependencyUpdate: ["-x"]).command().arguments == [
                "expo", "prebuild", "--template=-template dir/t.tgz", "--skip-dependency-update=-x",
            ])
        #expect(
            Self.expo().start(scheme: "-scheme", privateKeyPath: "-key.pem").command().arguments == [
                "expo", "start", "--scheme=-scheme", "--private-key-path=-key.pem",
            ])
    }
}
