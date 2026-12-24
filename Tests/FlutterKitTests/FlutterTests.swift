import SwiftyShell
import Testing

@testable import FlutterKit

@Suite("Flutter")
struct FlutterTests {
    private static func flutter() -> Flutter {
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
            ({ @Sendable in $0.build(.appbundle()) }, ["build", "appbundle"]),
            ({ @Sendable in $0.build(.iosFramework()) }, ["build", "ios-framework"]),
            ({ @Sendable in $0.build(.macos()) }, ["build", "macos"]),
            ({ @Sendable in $0.build(.web()) }, ["build", "web"]),
            ({ @Sendable in $0.devices() }, ["devices"]),
            ({ @Sendable in $0.emulators() }, ["emulators"]),
            ({ @Sendable in $0.install() }, ["install"]),
            ({ @Sendable in $0.install(device: "emulator-5554") }, ["install", "-d", "emulator-5554"]),
            ({ @Sendable in $0.runApp() }, ["run"]),
            ({ @Sendable in $0.runApp(device: "emulator-5554") }, ["run", "-d", "emulator-5554"]),
            ({ @Sendable in $0.test() }, ["test"]),
            ({ @Sendable in $0.drive() }, ["drive"]),
            ({ @Sendable in $0.drive(device: "D") }, ["drive", "-d", "D"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.doctor() }, ["doctor"]),
        ] as [(@Sendable (Flutter) -> Flutter, [String])]
    )
    func defaults(build: @Sendable (Flutter) -> Flutter, expected: [String]) {
        #expect(build(Self.flutter()).command().arguments == expected)
    }

    @Test(
        "Every build artifact renders its subcommand and only the options it accepts",
        arguments: [
            (
                FlutterBuildTarget.ios(
                    mode: .debug, flavor: "prod", buildName: "1.2.0", buildNumber: "7", simulator: true, codesign: false, configOnly: false),
                [
                    "ios", "--debug", "--flavor", "prod", "--build-name=1.2.0", "--build-number=7", "--simulator", "--no-codesign",
                    "--no-config-only",
                ]
            ),
            (.ios(simulator: false), ["ios", "--no-simulator"]),
            (.ios(codesign: false), ["ios", "--no-codesign"]),
            (.ios(codesign: true), ["ios", "--codesign"]),
            (.ios(configOnly: true), ["ios", "--config-only"]),
            (
                .ipa(mode: .release, flavor: "prod", buildName: "2.0.0", buildNumber: "42", codesign: false, export: .method(.adHoc)),
                [
                    "ipa", "--release", "--flavor", "prod", "--build-name=2.0.0", "--build-number=42", "--no-codesign", "--export-method",
                    "ad-hoc",
                ]
            ),
            (.ipa(export: .optionsPlist("ExportOptions.plist")), ["ipa", "--export-options-plist=ExportOptions.plist"]),
            (.ipa(codesign: true), ["ipa", "--codesign"]),
            (
                .apk(mode: .profile, flavor: "qa", buildName: "1.0", buildNumber: "3", splitPerABI: true),
                ["apk", "--profile", "--flavor", "qa", "--build-name=1.0", "--build-number=3", "--split-per-abi"]
            ),
            (
                .appbundle(mode: .release, flavor: "prod", buildName: "1.0", buildNumber: "3"),
                ["appbundle", "--release", "--flavor", "prod", "--build-name=1.0", "--build-number=3"]
            ),
            (.iosFramework(flavor: "prod", output: "Frameworks"), ["ios-framework", "--flavor", "prod", "--output=Frameworks"]),
            (
                .macos(mode: .debug, flavor: "dev", buildName: "1.0", buildNumber: "3"),
                ["macos", "--debug", "--flavor", "dev", "--build-name=1.0", "--build-number=3"]
            ),
            (.web(mode: .profile, buildName: "1.0", buildNumber: "3"), ["web", "--profile", "--build-name=1.0", "--build-number=3"]),
        ] as [(FlutterBuildTarget, [String])]
    )
    func artifacts(artifact: FlutterBuildTarget, expected: [String]) {
        #expect(artifact.arguments == expected)
        #expect(Self.flutter().build(artifact).command().arguments == ["build"] + expected)
    }

    @Test("Build places the entry point before the version and defines in key order")
    func buildSharedOptions() {
        let command = Self.flutter().build(
            .ios(mode: .release, target: "lib/main_prod.dart", dartDefines: ["B": "2", "A": "1"], codesign: false)
        ).command()
        #expect(
            command.arguments == [
                "build", "ios", "--release", "--target", "lib/main_prod.dart", "--dart-define=A=1", "--dart-define=B=2", "--no-codesign",
            ])
        #expect(Self.flutter().build(.web(dartDefines: [:])).command().arguments == ["build", "web"])
    }

    @Test("IPA export choices and build modes carry the tool's spellings")
    func rawValues() {
        #expect(FlutterExportMethod.allCases.map(\.rawValue) == ["app-store", "ad-hoc", "development", "enterprise"])
        #expect(
            FlutterExportMethod.allCases.map { FlutterIPAExport.method($0).arguments.last } == [
                "app-store", "ad-hoc", "development", "enterprise",
            ])
        #expect(FlutterIPAExport.optionsPlist("Export Options.plist").arguments == ["--export-options-plist=Export Options.plist"])
        #expect(FlutterBuildMode.allCases.map(\.arguments) == [["--debug"], ["--profile"], ["--release"]])
    }

    @Test("pub get renders the offline tri-state and the lockfile flag")
    func pubGet() {
        #expect(Self.flutter().pubGet(offline: true).command().arguments == ["pub", "get", "--offline"])
        #expect(Self.flutter().pubGet(offline: false).command().arguments == ["pub", "get", "--no-offline"])
        #expect(Self.flutter().pubGet(enforceLockfile: true).command().arguments == ["pub", "get", "--enforce-lockfile"])
        #expect(
            Self.flutter().pubGet(offline: true, enforceLockfile: true).command().arguments == [
                "pub", "get", "--offline", "--enforce-lockfile",
            ])
    }

    @Test("Machine-readable output is opt-in")
    func machineOutput() {
        #expect(Self.flutter().devices(machine: true).command().arguments == ["devices", "--machine"])
        #expect(Self.flutter().version(machine: true).command().arguments == ["--version", "--machine"])
        #expect(Self.flutter().test(machine: true).command().arguments == ["test", "--machine"])
        #expect(Self.flutter().runApp(device: "D", machine: true).command().arguments == ["run", "-d", "D", "--machine"])
        #expect(Self.flutter().verbose().doctor().command().arguments == ["--verbose", "doctor"])
    }

    @Test("Install, run, and drive render every option")
    func installRunDrive() {
        #expect(
            Self.flutter().install(device: "D", mode: .debug, useApplicationBinary: "build/app.apk").command().arguments == [
                "install", "-d", "D", "--debug", "--use-application-binary=build/app.apk",
            ])
        #expect(
            Self.flutter().runApp(
                device: "D", mode: .profile, flavor: "qa", target: "lib/main_qa.dart", dartDefines: ["K": "v", "A": "b"], machine: true
            )
            .command().arguments == [
                "run", "-d", "D", "--profile", "--flavor", "qa", "--target", "lib/main_qa.dart", "--dart-define=A=b", "--dart-define=K=v",
                "--machine",
            ])
        #expect(
            Self.flutter().drive(driver: "test_driver/app_test.dart", target: "lib/main.dart", device: "D", mode: .release).command()
                .arguments == [
                    "drive", "--driver", "test_driver/app_test.dart", "--target", "lib/main.dart", "-d", "D", "--release",
                ])
    }

    @Test("One test operation covers unit, machine, and device runs, with paths last")
    func testOperation() {
        #expect(
            Self.flutter().test(paths: ["integration_test"], device: "D", machine: true, coverage: true, name: "login", flavor: "qa")
                .command().arguments == [
                    "test", "-d", "D", "--machine", "--coverage", "--name", "login", "--flavor", "qa", "integration_test",
                ])
        #expect(
            Self.flutter().test(paths: ["test/a_test.dart", "test/b_test.dart"]).command().arguments == [
                "test", "test/a_test.dart", "test/b_test.dart",
            ])
        #expect(Self.flutter().test(paths: []).command().arguments == ["test"])
        #expect(
            Self.flutter().test(paths: ["a_test.dart", "-odd_test.dart"], pub: false).command().arguments == [
                "test", "--no-pub", "--", "a_test.dart", "-odd_test.dart",
            ])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            Self.flutter().build(.apk(flavor: "my flavor", buildName: "-1", dartDefines: ["NAME": "two words"])).command().arguments == [
                "build", "apk", "--flavor", "my flavor", "--build-name=-1", "--dart-define=NAME=two words",
            ])
        #expect(
            Self.flutter().test(paths: ["test/a b_test.dart"], name: "-x").command().arguments == [
                "test", "--name", "-x", "test/a b_test.dart",
            ])
        #expect(Self.flutter().install(device: "-odd device").command().arguments == ["install", "-d", "-odd device"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(Self.flutter().test(paths: ["test/a_test.dart"], device: "D").analyze().command().arguments == ["analyze"])
        #expect(
            Self.flutter().build(.ios(target: "lib/x.dart", simulator: true)).trailingArguments(["--obfuscate"]).clean().command().arguments
                == ["clean"])
    }

    @Test("Custom selects an unmodelled operation")
    func custom() {
        #expect(
            Self.flutter().custom(["build", "bundle", "--asset-dir=out"]).command().arguments == ["build", "bundle", "--asset-dir=out"])
        #expect(Self.flutter().clean().custom(["precache"]).command().arguments == ["precache"])
        #expect(Self.flutter().custom([]).command().arguments.isEmpty)
        #expect(Self.flutter().custom(["precache"]).trailingArguments(["--ios"]).command().arguments == ["precache", "--ios"])
    }

    @Test("Trailing arguments follow the operation and a second call replaces the first")
    func trailingArguments() {
        let base = Self.flutter().build(.apk())
        #expect(base.trailingArguments(["--obfuscate"]).command().arguments == ["build", "apk", "--obfuscate"])
        #expect(
            base.trailingArguments(["--obfuscate"]).trailingArguments(["--tree-shake-icons"]).command().arguments == [
                "build", "apk", "--tree-shake-icons",
            ])
        #expect(base.trailingArguments(["--x"]).trailingArguments([]).command().arguments == ["build", "apk"])
        #expect(
            Self.flutter().test(paths: ["test"]).trailingArguments(["--reporter", "json"]).command().arguments == [
                "test", "test", "--reporter", "json",
            ])
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = Flutter(context: ShellContext(environment: [:]), executablePath: "/opt/flutter/bin/flutter").doctor().command()
        #expect(command.executableName == "/opt/flutter/bin/flutter")
        #expect(command.arguments == ["doctor"])
        #expect(Self.flutter().doctor().command().executableName == "flutter")
        #expect(Flutter(context: ShellContext(environment: [:])).doctor().command().executableName == "flutter")
    }

    @Test(
        "A launcher runs flutter through a version manager and survives operation changes",
        arguments: [
            (["fvm"], "flutter", "fvm", ["flutter", "analyze"]),
            (["mise", "exec", "--"], "flutter", "mise", ["exec", "--", "flutter", "analyze"]),
            (["asdf", "exec"], "/opt/flutter/bin/flutter", "asdf", ["exec", "/opt/flutter/bin/flutter", "analyze"]),
            ([], "flutter", "flutter", ["analyze"]),
        ] as [([String], String, String, [String])]
    )
    func launcher(launcher: [String], executablePath: String, executable: String, expected: [String]) {
        let flutter = Flutter(context: ShellContext(environment: [:]), executablePath: executablePath, launcher: launcher)
        let command = flutter.clean().trailingArguments(["--scheme", "Runner"]).analyze().command()
        #expect(command.executableName == executable)
        #expect(command.arguments == expected)
        #expect(flutter.custom(["precache"]).command().arguments == Array(expected.dropLast()) + ["precache"])
    }

    @Test("SwiftyShell's executable override replaces the launcher, not flutter")
    func executableOverrideReplacesLauncher() {
        let command = Flutter(context: ShellContext(environment: [:]), launcher: ["fvm"]).executable("/opt/bin/fvm").analyze().command()
        #expect(command.executableName == "fvm")
        #expect(command.executableOverride == "/opt/bin/fvm")
        #expect(command.arguments == ["flutter", "analyze"])
    }

    @Test("Configuration and output destinations reach the command")
    func configuration() {
        let command = Self.flutter().workingDirectory("/work").env("CI", "1").stdout(.discard).stderr(.tee).doctor().command()
        #expect(command.workingDirectoryOverride == "/work")
        #expect(command.environmentOverrides == ["CI": "1"])
        #expect(command.arguments == ["doctor"])
    }

    @Test("Build artifacts compare and hash by case and payload")
    func artifactEquality() {
        #expect(FlutterBuildTarget.ios() == .ios(simulator: nil))
        #expect(FlutterBuildTarget.ios(codesign: false) != .ios(codesign: true))
        #expect(FlutterBuildTarget.ipa(export: .method(.adHoc)) != .ipa(export: .optionsPlist("ad-hoc")))
        #expect(Set([FlutterBuildTarget.web(), .web(), .macos()]).count == 2)
    }
}
