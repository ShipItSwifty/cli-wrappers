import SwiftyShell
import Testing

@testable import ApkAnalyzerKit

@Suite("ApkAnalyzer")
struct ApkAnalyzerTests {
    private static func analyzer() -> ApkAnalyzer {
        ApkAnalyzer(context: ShellContext(environment: [:]), executablePath: "apkanalyzer")
    }

    // MARK: - Executable

    @Test("The bare default resolves cmdline-tools/latest before the legacy tools directory, then PATH")
    func executableResolution() {
        let both: (String) -> Bool = {
            ["/sdk/cmdline-tools/latest/bin/apkanalyzer", "/sdk/tools/bin/apkanalyzer"].contains($0)
        }
        let legacy: (String) -> Bool = { $0 == "/sdk/tools/bin/apkanalyzer" }
        #expect(
            ApkAnalyzer.resolveExecutable(environment: ["ANDROID_HOME": "/sdk"], fileExists: both)
                == "/sdk/cmdline-tools/latest/bin/apkanalyzer")
        #expect(
            ApkAnalyzer.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: legacy)
                == "/sdk/tools/bin/apkanalyzer")
        #expect(ApkAnalyzer.resolveExecutable(environment: [:], fileExists: both) == "apkanalyzer")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            ApkAnalyzer.resolveExecutable("/opt/apkanalyzer", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/opt/apkanalyzer")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(
            ApkAnalyzer(context: context, executablePath: "/opt/apkanalyzer").apkSummary("a.apk").command().executableName
                == "/opt/apkanalyzer")
        #expect(Self.analyzer().apkSummary("a.apk").command().executableName == "apkanalyzer")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.apkSummary("app.apk") }, ["apk", "summary", "app.apk"]),
            ({ @Sendable in $0.apkFileSize("app.apk") }, ["apk", "file-size", "app.apk"]),
            ({ @Sendable in $0.apkDownloadSize("app.apk") }, ["apk", "download-size", "app.apk"]),
            ({ @Sendable in $0.apkFeatures("app.apk") }, ["apk", "features", "app.apk"]),
            ({ @Sendable in $0.apkFeatures("app.apk", notRequired: true) }, ["apk", "features", "--not-required", "app.apk"]),
            ({ @Sendable in $0.apkCompare("old.apk", to: "new.apk") }, ["apk", "compare", "old.apk", "new.apk"]),
            (
                { @Sendable in $0.apkCompare("old.apk", to: "new.apk", differentOnly: true, filesOnly: true, patchSize: true) },
                ["apk", "compare", "--different-only", "--files-only", "--patch-size", "old.apk", "new.apk"]
            ),
            ({ @Sendable in $0.filesList("app.apk") }, ["files", "list", "app.apk"]),
            (
                { @Sendable in $0.filesList("app.apk", rawSize: true, downloadSize: true, filesOnly: true) },
                ["files", "list", "--raw-size", "--download-size", "--files-only", "app.apk"]
            ),
            (
                { @Sendable in $0.filesCat("app.apk", file: "/AndroidManifest.xml") },
                ["files", "cat", "--file", "/AndroidManifest.xml", "app.apk"]
            ),
            ({ @Sendable in $0.dexList("app.apk") }, ["dex", "list", "app.apk"]),
            ({ @Sendable in $0.dexReferences("app.apk") }, ["dex", "references", "app.apk"]),
            (
                { @Sendable in $0.dexReferences("app.apk", files: ["classes.dex", "classes2.dex"]) },
                ["dex", "references", "--files", "classes.dex", "--files", "classes2.dex", "app.apk"]
            ),
            ({ @Sendable in $0.dexPackages("app.apk") }, ["dex", "packages", "app.apk"]),
            (
                { @Sendable in
                    $0.dexPackages(
                        "app.apk", definedOnly: true, showRemoved: true, files: ["classes.dex"], proguardFolder: "build/pg",
                        proguardMappings: "mapping.txt", proguardSeeds: "seeds.txt", proguardUsages: "usage.txt")
                },
                [
                    "dex", "packages", "--defined-only", "--show-removed", "--files", "classes.dex", "--proguard-folder", "build/pg",
                    "--proguard-mappings", "mapping.txt", "--proguard-seeds", "seeds.txt", "--proguard-usages", "usage.txt",
                    "app.apk",
                ]
            ),
            (
                { @Sendable in $0.dexCode("app.apk", class: "com.example.app.MainActivity") },
                ["dex", "code", "--class", "com.example.app.MainActivity", "app.apk"]
            ),
            (
                { @Sendable in
                    $0.dexCode(
                        "app.apk", class: "com.example.app.MainActivity", method: "onCreate(Landroid/os/Bundle;)V",
                        proguardFolder: "build/pg", proguardMappings: "mapping.txt")
                },
                [
                    "dex", "code", "--class", "com.example.app.MainActivity", "--method", "onCreate(Landroid/os/Bundle;)V",
                    "--proguard-folder", "build/pg", "--proguard-mappings", "mapping.txt", "app.apk",
                ]
            ),
            ({ @Sendable in $0.resourcesPackages("app.apk") }, ["resources", "packages", "app.apk"]),
            ({ @Sendable in $0.resourcesConfigs("app.apk", type: "string") }, ["resources", "configs", "--type", "string", "app.apk"]),
            (
                { @Sendable in $0.resourcesConfigs("app.apk", type: "string", package: "com.example.app") },
                ["resources", "configs", "--type", "string", "--package", "com.example.app", "app.apk"]
            ),
            (
                { @Sendable in $0.resourcesValue("app.apk", type: "string", name: "app_name", config: "default") },
                ["resources", "value", "--type", "string", "--name", "app_name", "--config", "default", "app.apk"]
            ),
            (
                { @Sendable in $0.resourcesValue("app.apk", type: "string", name: "app_name", config: "default", package: "com.example.app")
                },
                [
                    "resources", "value", "--type", "string", "--name", "app_name", "--config", "default", "--package",
                    "com.example.app", "app.apk",
                ]
            ),
            (
                { @Sendable in $0.resourcesNames("app.apk", type: "string", config: "default") },
                ["resources", "names", "--type", "string", "--config", "default", "app.apk"]
            ),
            (
                { @Sendable in $0.resourcesNames("app.apk", type: "string", config: "default", package: "com.example.app") },
                ["resources", "names", "--type", "string", "--config", "default", "--package", "com.example.app", "app.apk"]
            ),
            (
                { @Sendable in $0.resourcesXML("app.apk", file: "/res/layout/main.xml") },
                ["resources", "xml", "--file", "/res/layout/main.xml", "app.apk"]
            ),
        ] as [(@Sendable (ApkAnalyzer) -> ApkAnalyzer, [String])]
    )
    func operations(build: @Sendable (ApkAnalyzer) -> ApkAnalyzer, expected: [String]) {
        let command = build(Self.analyzer()).command()
        #expect(command.executableName == "apkanalyzer")
        #expect(command.arguments == expected)
    }

    @Test("Every manifest query renders its verb", arguments: ApkManifestQuery.allCases)
    func manifestQueries(query: ApkManifestQuery) {
        #expect(Self.analyzer().manifest("app.apk", query: query).command().arguments == ["manifest", query.rawValue, "app.apk"])
    }

    @Test("Manifest query verbs match the tool's help")
    func manifestQueryValues() {
        #expect(
            ApkManifestQuery.allCases.map(\.rawValue) == [
                "print", "application-id", "version-name", "version-code", "min-sdk", "target-sdk", "permissions", "debuggable",
            ])
    }

    @Test("A path with spaces stays one argument and leading-dash paths follow --")
    func pathValues() {
        #expect(
            Self.analyzer().apkSummary("/tmp/Example App/app.apk").command().arguments == ["apk", "summary", "/tmp/Example App/app.apk"])
        #expect(Self.analyzer().apkSummary("-app.apk").command().arguments == ["apk", "summary", "--", "-app.apk"])
        #expect(
            Self.analyzer().humanReadable().apkCompare("old.apk", to: "-new.apk", differentOnly: true).command().arguments == [
                "--human-readable", "apk", "compare", "--different-only", "--", "old.apk", "-new.apk",
            ])
        #expect(
            Self.analyzer().filesCat("-app.apk", file: "-x.xml").trailingArguments(["--y"]).command().arguments == [
                "files", "cat", "--file", "-x.xml", "--y", "--", "-app.apk",
            ])
    }

    @Test("Selecting another operation drops the previous one, its APKs, and its trailing arguments")
    func operationsReplace() {
        #expect(
            Self.analyzer().apkCompare("old.apk", to: "new.apk", patchSize: true).dexList("app.apk").command().arguments == [
                "dex", "list", "app.apk",
            ])
        #expect(
            Self.analyzer().apkSummary("a.apk").trailingArguments(["--x"]).filesList("b.apk").command().arguments == [
                "files", "list", "b.apk",
            ])
    }

    // MARK: - Options

    @Test("humanReadable renders before the subject and persists in either call order")
    func humanReadable() {
        #expect(
            Self.analyzer().humanReadable().apkFileSize("app.apk").command().arguments == [
                "--human-readable", "apk", "file-size", "app.apk",
            ])
        #expect(
            Self.analyzer().apkFileSize("app.apk").humanReadable().command().arguments == [
                "--human-readable", "apk", "file-size", "app.apk",
            ])
        #expect(
            Self.analyzer().humanReadable().apkFileSize("a.apk").filesList("b.apk").command().arguments == [
                "--human-readable", "files", "list", "b.apk",
            ])
    }

    @Test("humanReadable is idempotent and can be turned off")
    func humanReadableTwice() {
        #expect(
            Self.analyzer().humanReadable().humanReadable().apkFileSize("a.apk").command().arguments == [
                "--human-readable", "apk", "file-size", "a.apk",
            ])
        #expect(
            Self.analyzer().humanReadable().humanReadable(false).apkFileSize("a.apk").command().arguments == ["apk", "file-size", "a.apk"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation and keeps the global option")
    func custom() {
        let tree = ["dex", "reference-tree", "--references-to", "com.example.app.Main", "app.apk"]
        #expect(Self.analyzer().humanReadable().custom(tree).command().arguments == ["--human-readable"] + tree)
        #expect(Self.analyzer().apkSummary("a.apk").custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments go before the APK and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.analyzer().dexPackages("app.apk").trailingArguments(["--new-flag", "v"]).command().arguments == [
                "dex", "packages", "--new-flag", "v", "app.apk",
            ])
        #expect(
            Self.analyzer().apkSummary("app.apk").trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "apk", "summary", "-b", "app.apk",
            ])
        #expect(Self.analyzer().apkSummary("app.apk").trailingArguments([]).command().arguments == ["apk", "summary", "app.apk"])
        #expect(Self.analyzer().custom(["dex", "list"]).trailingArguments(["app.apk"]).command().arguments == ["dex", "list", "app.apk"])
    }
}
