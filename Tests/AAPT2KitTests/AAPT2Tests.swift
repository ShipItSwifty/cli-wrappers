import SwiftyShell
import Testing

@testable import AAPT2Kit

@Suite("AAPT2")
struct AAPT2Tests {
    private static func aapt2() -> AAPT2 {
        AAPT2(context: ShellContext(environment: [:]), executablePath: "aapt2")
    }

    // MARK: - Executable

    @Test("A build-tools version resolves build-tools/<version>/aapt2 under the SDK root, else PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk/build-tools/37.0.0/aapt2" }
        #expect(
            AAPT2.resolveExecutable(buildToolsVersion: "37.0.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/sdk/build-tools/37.0.0/aapt2")
        #expect(
            AAPT2.resolveExecutable(buildToolsVersion: "37.0.0", environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: exists)
                == "/sdk/build-tools/37.0.0/aapt2")
        #expect(AAPT2.resolveExecutable(buildToolsVersion: "36.1.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists) == "aapt2")
        #expect(
            AAPT2.resolveExecutable(buildToolsVersion: nil, environment: ["ANDROID_HOME": "/sdk"], fileExists: { _ in true }) == "aapt2")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        #expect(
            AAPT2.resolveExecutable(
                "/opt/aapt2", buildToolsVersion: "37.0.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: { _ in true })
                == "/opt/aapt2")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(
            AAPT2(context: context, executablePath: "/opt/aapt2", buildToolsVersion: "37.0.0").version().command().executableName
                == "/opt/aapt2")
        #expect(Self.aapt2().version().command().executableName == "aapt2")
    }

    // MARK: - Operations

    @Test(
        "Every dump kind renders its subcommand and options before the file",
        arguments: [
            (AAPT2DumpKind.apc(), ["apc"]),
            (.apc(noValues: true, verbose: true), ["apc", "--no-values", "-v"]),
            (.badging(), ["badging"]),
            (.badging(includeMetaData: true), ["badging", "--include-meta-data"]),
            (.configurations, ["configurations"]),
            (.packageName, ["packagename"]),
            (.permissions, ["permissions"]),
            (.strings, ["strings"]),
            (.styleParents(style: "Theme.ExampleApp"), ["styleparents", "--style", "Theme.ExampleApp"]),
            (.resources(), ["resources"]),
            (.resources(noValues: true, verbose: true), ["resources", "--no-values", "-v"]),
            (.chunks, ["chunks"]),
            (.xmlStrings(file: "AndroidManifest.xml"), ["xmlstrings", "--file", "AndroidManifest.xml"]),
            (.xmlTree(file: "res/layout/main.xml"), ["xmltree", "--file", "res/layout/main.xml"]),
            (.overlayable, ["overlayable"]),
        ]
    )
    func dumpKinds(kind: AAPT2DumpKind, expected: [String]) {
        #expect(kind.arguments == expected)
        let command = Self.aapt2().dump(kind, path: "app.apk").command()
        #expect(command.executableName == "aapt2")
        #expect(command.arguments == ["dump"] + expected + ["app.apk"])
    }

    @Test("version renders its subcommand")
    func version() {
        #expect(Self.aapt2().version().command().arguments == ["version"])
    }

    @Test("Paths with spaces stay one argument and a leading-dash path is passed unchanged, since aapt2 has no --")
    func pathValues() {
        #expect(
            Self.aapt2().dump(.badging(), path: "/tmp/Example App/app.apk").command().arguments == [
                "dump", "badging", "/tmp/Example App/app.apk",
            ])
        #expect(Self.aapt2().dump(.packageName, path: "-app.apk").command().arguments == ["dump", "packagename", "-app.apk"])
        #expect(Self.aapt2().dump(.packageName, path: "./-app.apk").command().arguments == ["dump", "packagename", "./-app.apk"])
    }

    @Test("Selecting another operation drops the previous one, its file, and its trailing arguments")
    func operationsReplace() {
        #expect(Self.aapt2().dump(.badging(includeMetaData: true), path: "app.apk").version().command().arguments == ["version"])
        #expect(
            Self.aapt2().dump(.strings, path: "a.apk").trailingArguments(["b.apk"]).dump(.permissions, path: "c.apk").command().arguments
                == [
                    "dump", "permissions", "c.apk",
                ])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation")
    func custom() {
        let link = ["link", "-o", "out.apk", "-I", "android.jar", "compiled.flata"]
        #expect(Self.aapt2().custom(link).command().arguments == link)
        #expect(Self.aapt2().version().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments go before the file and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.aapt2().dump(.resources(), path: "app.apk").trailingArguments(["--new-flag"]).command().arguments == [
                "dump", "resources", "--new-flag", "app.apk",
            ])
        #expect(
            Self.aapt2().dump(.badging(), path: "a.apk").trailingArguments(["x.apk"]).trailingArguments(["y.apk"]).command().arguments == [
                "dump", "badging", "y.apk", "a.apk",
            ])
        #expect(Self.aapt2().dump(.strings, path: "a.apk").trailingArguments([]).command().arguments == ["dump", "strings", "a.apk"])
    }
}
