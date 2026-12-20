import SwiftyShell
import Testing

@testable import AndroidCLIKit

@Suite("AndroidCLI build, preview, and analyze")
struct AndroidCLIBuildTests {
    private static func cli() -> AndroidCLI {
        AndroidCLI(context: ShellContext(environment: [:]), executablePath: "android")
    }

    @Test(
        "Build references add the separator only when a system or path is set",
        arguments: [
            (AndroidCLIBuildReference(), ""),
            (AndroidCLIBuildReference(target: ":app"), ":app"),
            (AndroidCLIBuildReference(path: "./app"), "./app?"),
            (AndroidCLIBuildReference(system: .gradle), "gradle://?"),
            (AndroidCLIBuildReference(system: .gradle, path: "./app", target: ":app"), "gradle://./app?:app"),
            (AndroidCLIBuildReference(system: .bazel, target: "//app:app"), "bazel://?//app:app"),
            (AndroidCLIBuildReference(system: AndroidCLIBuildSystem("soong"), target: "app"), "soong://?app"),
            (AndroidCLIBuildReference("/work/app?:app@debug"), "/work/app?:app@debug"),
        ]
    )
    func references(reference: AndroidCLIBuildReference, expected: String) {
        #expect(reference.rawValue == expected)
        #expect(reference.arguments == (expected.isEmpty ? [] : [expected]))
    }

    @Test("An empty reference renders no argument")
    func emptyReference() {
        let cli = AndroidCLI(context: ShellContext(environment: [:]), executablePath: "android")
        #expect(cli.build(reference: AndroidCLIBuildReference()).command().arguments == ["build"])
        #expect(cli.build(reference: AndroidCLIBuildReference("")).command().arguments == ["build"])
        #expect(cli.previewList(reference: AndroidCLIBuildReference()).command().arguments == ["preview", "list"])
        #expect(cli.install(.build(AndroidCLIBuildReference())).command().arguments == ["install"])
    }

    @Test(
        "Every build operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.build() }, ["build"]),
            (
                { @Sendable in $0.build(reference: AndroidCLIBuildReference(path: "/work/my app", target: ":app@debug")) },
                ["build", "/work/my app?:app@debug"]
            ),
            ({ @Sendable in $0.build(buildArguments: ["--offline"]) }, ["build", "--", "--offline"]),
            (
                { @Sendable in $0.build(reference: AndroidCLIBuildReference(target: ":app"), buildArguments: ["--offline", "-Pdebug=true"])
                },
                ["build", ":app", "--", "--offline", "-Pdebug=true"]
            ),
            ({ @Sendable in $0.analyze(paths: ["app.apk"]) }, ["analyze", "--", "app.apk"]),
            (
                { @Sendable in $0.analyze(paths: ["app release.aab", "-lib.aar"], analysis: [.basic, .optimization], format: .json) },
                ["analyze", "--analysis=basic,optimization", "--format=json", "--", "app release.aab", "-lib.aar"]
            ),
            ({ @Sendable in $0.analyze(paths: ["lib.jar"], format: .textproto) }, ["analyze", "--format=textproto", "--", "lib.jar"]),
            ({ @Sendable in $0.previewList() }, ["preview", "list"]),
            (
                { @Sendable in
                    $0.previewList(
                        reference: AndroidCLIBuildReference(target: ":app"), buildArguments: ["--offline"], all: true, format: .json)
                },
                ["preview", "list", "--all", "--format=json", ":app", "--", "--offline"]
            ),
            (
                { @Sendable in $0.previewRender(fqns: ["com.example.app.HomeKt.HomePreview"]) },
                ["preview", "render", "--fqn=com.example.app.HomeKt.HomePreview"]
            ),
            (
                { @Sendable in
                    $0.previewRender(
                        reference: AndroidCLIBuildReference(target: ":app"), buildArguments: ["--offline"],
                        fqns: ["com.example.app.HomeKt.HomePreview", "com.example.app.SettingsKt.SettingsPreview"],
                        artifacts: .imageAndComponentTree, output: "/tmp/previews", daemon: true, format: .text)
                },
                [
                    "preview", "render", "--fqn=com.example.app.HomeKt.HomePreview", "--fqn=com.example.app.SettingsKt.SettingsPreview",
                    "--component-tree", "--output=/tmp/previews", "--daemon", "--format=text", ":app", "--", "--offline",
                ]
            ),
            (
                { @Sendable in $0.previewRender(fqns: ["com.example.app.HomeKt.HomePreview"], artifacts: .componentTree) },
                ["preview", "render", "--fqn=com.example.app.HomeKt.HomePreview", "--component-tree", "--no-image"]
            ),
            ({ @Sendable in $0.previewRender(fqns: []) }, ["preview", "render"]),
        ] as [(@Sendable (AndroidCLI) -> AndroidCLI, [String])]
    )
    func operations(build: @Sendable (AndroidCLI) -> AndroidCLI, expected: [String]) {
        let command = build(Self.cli()).command()
        #expect(command.executableName == "android")
        #expect(command.arguments == expected)
    }

    @Test("Global options persist and build arguments follow the trailing arguments")
    func placement() {
        #expect(
            Self.cli().verbose().build(buildArguments: ["--offline"]).trailingArguments(["--extra"]).command().arguments == [
                "--verbose", "build", "--extra", "--", "--offline",
            ])
        #expect(
            Self.cli().install(.build(buildArguments: ["--offline"])).sdk("/sdk").command().arguments == [
                "--sdk=/sdk", "install", "--", "--offline",
            ])
    }

    @Test("Selecting another operation drops the build arguments")
    func operationsReplace() {
        #expect(
            Self.cli().build(buildArguments: ["--offline"]).analyze(paths: ["a.apk"]).command().arguments == ["analyze", "--", "a.apk"])
        #expect(
            Self.cli().runApp(.build(buildArguments: ["--offline"])).custom(["describe"]).command().arguments == ["describe"])
    }

    @Test("Value sets carry the tool's values")
    func values() {
        #expect(AndroidCLIAnalysisCategory.allCases.map(\.rawValue) == ["basic", "optimization"])
        #expect(AndroidCLIAnalyzeFormat.allCases.map(\.rawValue) == ["json", "textproto"])
        #expect(AndroidCLIOutputFormat.allCases.map(\.rawValue) == ["text", "json"])
        #expect(AndroidCLIPreviewArtifacts.allCases.map(\.arguments) == [[], ["--component-tree"], ["--component-tree", "--no-image"]])
        #expect(AndroidCLIShell.allCases.map(\.rawValue) == ["bash", "zsh"])
        #expect(AndroidCLIAnnotationDistance.allCases.map(\.rawValue) == ["MIN_EUCLIDEAN", "MIN_ANISOTROPIC"])
        #expect(AndroidCLIAnnotationFeatures.allCases.map(\.rawValue) == ["GREEDY", "FH"])
    }
}
