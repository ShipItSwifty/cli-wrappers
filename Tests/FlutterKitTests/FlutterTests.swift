import SwiftyShell
import Testing

@testable import FlutterKit

@Suite("Flutter")
struct FlutterTests {
    private func flutter() -> Flutter {
        Flutter(context: ShellContext(environment: [:]), executablePath: "flutter")
    }

    @Test(
        "Every operation emits its full argv at the tool's defaults",
        arguments: [
            ({ @Sendable in $0.pubGet() }, ["pub", "get"]),
            ({ @Sendable in $0.clean() }, ["clean"]),
            ({ @Sendable in $0.analyze() }, ["analyze"]),
            ({ @Sendable in $0.build(.ios()) }, ["build", "ios"]),
            ({ @Sendable in $0.build(.ipa()) }, ["build", "ipa"]),
            ({ @Sendable in $0.build(.apk()) }, ["build", "apk"]),
            ({ @Sendable in $0.build(.appbundle) }, ["build", "appbundle"]),
            ({ @Sendable in $0.build(.iosFramework) }, ["build", "ios-framework"]),
            ({ @Sendable in $0.build(.macos) }, ["build", "macos"]),
            ({ @Sendable in $0.build(.web) }, ["build", "web"]),
            ({ @Sendable in $0.devices() }, ["devices"]),
            ({ @Sendable in $0.emulators() }, ["emulators"]),
            ({ @Sendable in $0.install(device: "emulator-5554") }, ["install", "-d", "emulator-5554"]),
            ({ @Sendable in $0.runApp(device: "emulator-5554") }, ["run", "-d", "emulator-5554"]),
            ({ @Sendable in $0.test() }, ["test"]),
            (
                { @Sendable in $0.drive(driver: "test_driver/app_test.dart", target: "lib/main.dart", device: "D") },
                ["drive", "--driver", "test_driver/app_test.dart", "--target", "lib/main.dart", "-d", "D"]
            ),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.doctor() }, ["doctor"]),
        ] as [(@Sendable (Flutter) -> Flutter, [String])]
    )
    func defaults(build: @Sendable (Flutter) -> Flutter, expected: [String]) {
        #expect(build(flutter()).command().arguments == expected)
    }

    @Test("pub get renders the offline tri-state and the lockfile flag")
    func pubGet() {
        #expect(flutter().pubGet(offline: true).command().arguments == ["pub", "get", "--offline"])
        #expect(flutter().pubGet(offline: false).command().arguments == ["pub", "get", "--no-offline"])
        #expect(flutter().pubGet(enforceLockfile: true).command().arguments == ["pub", "get", "--enforce-lockfile"])
    }

    @Test("Build renders artifact options, mode, flavor, defines in key order, target, and version overrides")
    func buildOptions() {
        let command = flutter().build(
            .ios(simulator: true, codesign: false, configOnly: false),
            mode: .debug,
            flavor: "prod",
            target: "lib/main_prod.dart",
            dartDefines: ["B": "2", "A": "1"],
            buildName: "1.2.0",
            buildNumber: "7"
        ).command()
        #expect(
            command.arguments == [
                "build", "ios", "--simulator", "--no-codesign", "--no-config-only", "--debug", "--flavor", "prod", "--dart-define=A=1",
                "--dart-define=B=2", "--target", "lib/main_prod.dart", "--build-name=1.2.0", "--build-number=7",
            ])
    }

    @Test("Each artifact renders only its own options")
    func artifactOptions() {
        #expect(FlutterBuildTarget.ios().arguments.isEmpty)
        #expect(FlutterBuildTarget.ios(simulator: false).arguments == ["--no-simulator"])
        #expect(FlutterBuildTarget.ios(codesign: true).arguments == ["--codesign"])
        #expect(FlutterBuildTarget.ios(configOnly: true).arguments == ["--config-only"])
        #expect(
            FlutterBuildTarget.ipa(codesign: false, exportMethod: .adHoc, exportOptionsPlist: "Export Options.plist").arguments == [
                "--no-codesign", "--export-method", "ad-hoc", "--export-options-plist=Export Options.plist",
            ])
        #expect(FlutterBuildTarget.apk(splitPerABI: true).arguments == ["--split-per-abi"])
        #expect(FlutterBuildTarget.appbundle.arguments.isEmpty)
        #expect(FlutterBuildTarget.web.subcommand == "web")
        #expect(FlutterBuildTarget.iosFramework.subcommand == "ios-framework")
    }

    @Test("Export methods and build modes carry the tool's spellings")
    func rawValues() {
        #expect(FlutterExportMethod.allCases.map(\.rawValue) == ["app-store", "ad-hoc", "development", "enterprise"])
        #expect(FlutterBuildMode.allCases.map(\.flag) == ["--debug", "--profile", "--release"])
    }

    @Test("Machine-readable output is opt-in")
    func machineOutput() {
        #expect(flutter().devices(machine: true).command().arguments == ["devices", "--machine"])
        #expect(flutter().version(machine: true).command().arguments == ["--version", "--machine"])
        #expect(flutter().test(machine: true).command().arguments == ["test", "--machine"])
        #expect(flutter().runApp(device: "D", machine: true).command().arguments == ["run", "-d", "D", "--machine"])
    }

    @Test("Install and run take a mode and a prebuilt binary or entry point")
    func installAndRun() {
        #expect(
            flutter().install(device: "D", mode: .debug, useApplicationBinary: "build/app.apk").command().arguments == [
                "install", "-d", "D", "--debug", "--use-application-binary=build/app.apk",
            ])
        #expect(
            flutter().runApp(device: "D", mode: .profile, flavor: "qa", target: "lib/main_qa.dart", dartDefines: ["K": "v"])
                .command().arguments == [
                    "run", "-d", "D", "--profile", "--flavor", "qa", "--target", "lib/main_qa.dart", "--dart-define=K=v",
                ])
        #expect(
            flutter().drive(driver: "d.dart", target: "t.dart", device: "D", mode: .release).command().arguments == [
                "drive", "--driver", "d.dart", "--target", "t.dart", "-d", "D", "--release",
            ])
    }

    @Test("One test operation covers unit, machine, and device runs")
    func tests() {
        #expect(
            flutter().test(paths: ["integration_test"], device: "D", machine: true, name: "login", flavor: "qa").command().arguments == [
                "test", "integration_test", "-d", "D", "--machine", "--name", "login", "--flavor", "qa",
            ])
        #expect(flutter().test(coverage: true, name: "x").command().arguments == ["test", "--coverage", "--name", "x"])
        #expect(flutter().test(paths: []).command().arguments == ["test"])
        #expect(flutter().doctor(verbose: true).command().arguments == ["doctor", "-v"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            flutter().build(.apk(), flavor: "my flavor", dartDefines: ["NAME": "two words"], buildName: "-1").command().arguments == [
                "build", "apk", "--flavor", "my flavor", "--dart-define=NAME=two words", "--build-name=-1",
            ])
        #expect(flutter().test(paths: ["test/a b_test.dart"], name: "-x").command().arguments == ["test", "test/a b_test.dart", "--name", "-x"])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplaces() {
        let command = flutter().build(.ios(simulator: true), flavor: "prod").trailingArguments(["--obfuscate"]).analyze().command()
        #expect(command.arguments == ["analyze"])
    }

    @Test("custom selects an unmodelled operation")
    func custom() {
        #expect(flutter().custom(["build", "aar", "--no-debug"]).command().arguments == ["build", "aar", "--no-debug"])
        #expect(flutter().clean().custom(["precache"]).command().arguments == ["precache"])
        #expect(flutter().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and replace earlier ones")
    func trailingArguments() {
        let base = flutter().build(.apk())
        #expect(base.trailingArguments(["--obfuscate"]).command().arguments == ["build", "apk", "--obfuscate"])
        #expect(
            base.trailingArguments(["--obfuscate"]).trailingArguments(["--tree-shake-icons"]).command().arguments == [
                "build", "apk", "--tree-shake-icons",
            ])
        #expect(base.trailingArguments(["--x"]).trailingArguments([]).command().arguments == ["build", "apk"])
    }

    @Test("A prefix runs flutter through a version manager and survives operation changes")
    func prefix() {
        let fvm = Flutter(context: ShellContext(environment: [:]), executablePath: "fvm", prefix: ["flutter"])
        let command = fvm.clean().analyze().command()
        #expect(command.executableName == "fvm")
        #expect(command.arguments == ["flutter", "analyze"])
        #expect(flutter().analyze().command().executableName == "flutter")
    }

    @Test("Configuration and output destinations reach the command")
    func configuration() {
        let command = flutter().workingDirectory("/work").env("CI", "1").stdout(.discard).stderr(.tee).doctor().command()
        #expect(command.workingDirectoryOverride == "/work")
        #expect(command.environmentOverrides == ["CI": "1"])
        #expect(command.arguments == ["doctor"])
    }
}
