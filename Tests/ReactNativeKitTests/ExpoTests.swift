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
            (ExpoPrebuildPlatform?.some(.ios), Bool?.some(true), false, ["--platform", "ios", "--clean", "--no-install"]),
            (.android, false, true, ["--platform", "android", "--no-clean"]),
            (.all, nil, true, ["--platform", "all"]),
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
                "expo", "run:ios", "--configuration", "Release", "--device", "iPhone 16", "--no-bundler",
            ])
        #expect(
            Self.expo().runIOS(configuration: .other("Staging")).command().arguments == ["expo", "run:ios", "--configuration", "Staging"])
        #expect(
            Self.expo().runAndroid(device: "emulator-5554", variant: .other("freeDebug"), package: "com.example.app", bundler: false)
                .command().arguments == [
                    "expo", "run:android", "--variant", "freeDebug", "--device", "emulator-5554", "--app-id", "com.example.app",
                    "--no-bundler",
                ])
    }

    @Test("start, export, and config render every option")
    func otherOperations() {
        #expect(Self.expo().start(port: 8081, clear: true).command().arguments == ["expo", "start", "--port", "8081", "--clear"])
        #expect(
            Self.expo().export(platforms: [.ios, .android], outputDir: "out dir").command().arguments == [
                "expo", "export", "--platform", "ios", "--platform", "android", "--output-dir", "out dir",
            ])
        #expect(Self.expo().export(platforms: []).command().arguments == ["expo", "export"])
        #expect(
            Self.expo().config(json: true, full: true, type: .public).command().arguments == [
                "expo", "config", "--full", "--json", "--type", "public",
            ])
        #expect(Self.expo().config(json: true).command().arguments == ["expo", "config", "--json"])
    }

    @Test("Closed value sets carry the tool's spellings")
    func rawValues() {
        #expect(ExpoPrebuildPlatform.allCases.map(\.rawValue) == ["ios", "android", "all"])
        #expect(ExpoExportPlatform.allCases.map(\.rawValue) == ["ios", "android", "web", "all"])
        #expect(ExpoConfigType.allCases.map(\.rawValue) == ["public", "prebuild", "introspect"])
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
            Self.expo().runIOS(device: "-odd device", configuration: .other("Ad Hoc")).command().arguments == [
                "expo", "run:ios", "--configuration", "Ad Hoc", "--device", "-odd device",
            ])
    }
}
