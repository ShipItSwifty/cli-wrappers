import SwiftyShell
import Testing
import XcrunKit

@testable import XcodeProjCLIKit

@Suite("XcodeProjCLI")
struct XcodeProjCLITests {
    private static let project = "/tmp/ExampleApp/ExampleApp.xcodeproj"

    private static func xcodeproj() -> XcodeProjCLI {
        XcodeProjCLI(context: ShellContext(environment: [:]))
    }

    /// Every leaf `xcodeproj --help` lists, each with ``project`` set: the subcommand path, then
    /// `--project`, then the operation's own arguments.
    @Test(
        "Every leaf emits its full argv behind xcrun xcodeproj",
        arguments: [
            // setting
            ({ @Sendable in $0.settingGet("SWIFT_VERSION") }, ["setting", "get"], ["--", "SWIFT_VERSION"]),
            (
                { @Sendable in $0.settingGet("SWIFT_VERSION", target: "ExampleApp", config: "Debug") },
                ["setting", "get"], ["--target=ExampleApp", "--config=Debug", "--", "SWIFT_VERSION"]
            ),
            ({ @Sendable in $0.settingList() }, ["setting", "list"], []),
            (
                { @Sendable in $0.settingList(target: "ExampleApp", config: "Release") }, ["setting", "list"],
                ["--target=ExampleApp", "--config=Release"]
            ),
            ({ @Sendable in $0.settingSet("SWIFT_VERSION", value: .string("6.0")) }, ["setting", "set"], ["--", "SWIFT_VERSION", "6.0"]),
            (
                { @Sendable in $0.settingSet("WARNING_CFLAGS", value: .string("-Wall"), target: "ExampleApp", config: "Debug") },
                ["setting", "set"], ["--target=ExampleApp", "--config=Debug", "--", "WARNING_CFLAGS", "-Wall"]
            ),
            (
                { @Sendable in $0.settingSet("OTHER_LDFLAGS", value: .list(["-lz", "-lsqlite3"])) }, ["setting", "set-multi"],
                ["--", "OTHER_LDFLAGS", "-lz", "-lsqlite3"]
            ),
            ({ @Sendable in $0.settingUnset("SWIFT_VERSION") }, ["setting", "unset"], ["--", "SWIFT_VERSION"]),
            (
                { @Sendable in $0.settingUnset("SWIFT_VERSION", target: "ExampleApp", config: "Debug") }, ["setting", "unset"],
                ["--target=ExampleApp", "--config=Debug", "--", "SWIFT_VERSION"]
            ),
            // config
            (
                { @Sendable in $0.configSet("Base.xcconfig", group: "/ExampleApp/Config") }, ["config", "set"],
                ["--group=/ExampleApp/Config", "--", "Base.xcconfig"]
            ),
            (
                { @Sendable in $0.configSet("Debug.xcconfig", group: "Config", target: "ExampleApp", config: "Debug") },
                ["config", "set"], ["--group=Config", "--target=ExampleApp", "--config=Debug", "--", "Debug.xcconfig"]
            ),
            ({ @Sendable in $0.configUnset() }, ["config", "unset"], []),
            (
                { @Sendable in $0.configUnset(target: "ExampleApp", config: "Debug") }, ["config", "unset"],
                ["--target=ExampleApp", "--config=Debug"]
            ),
            // target
            ({ @Sendable in $0.targetList() }, ["target", "list"], []),
            ({ @Sendable in $0.targetInfo("ExampleApp") }, ["target", "info"], ["--target=ExampleApp"]),
            (
                { @Sendable in $0.targetAdd("ExampleKit", productType: .framework) }, ["target", "add"],
                ["--product-type=framework", "--", "ExampleKit"]
            ),
            (
                { @Sendable in $0.targetAdd("ExampleTool", productType: XcodeProjProductType("com.apple.product-type.tool")) },
                ["target", "add"], ["--product-type=com.apple.product-type.tool", "--", "ExampleTool"]
            ),
            ({ @Sendable in $0.targetAddAggregate("All Tools") }, ["target", "add-aggregate"], ["--", "All Tools"]),
            ({ @Sendable in $0.targetRemove("ExampleKit") }, ["target", "remove"], ["--", "ExampleKit"]),
            (
                { @Sendable in $0.targetAddDependency("ExampleApp", dependency: "ExampleKit") }, ["target", "add-dependency"],
                ["--", "ExampleApp", "ExampleKit"]
            ),
            (
                { @Sendable in $0.targetRemoveDependency("ExampleApp", dependency: "ExampleKit") }, ["target", "remove-dependency"],
                ["--", "ExampleApp", "ExampleKit"]
            ),
            // target phase
            (
                { @Sendable in $0.phaseInfo(target: "ExampleApp", index: 2) }, ["target", "phase", "info"],
                ["--target=ExampleApp", "--", "2"]
            ),
            (
                { @Sendable in $0.phaseAdd(target: "ExampleApp", kind: .headers) }, ["target", "phase", "add"],
                ["--target=ExampleApp", "--", "headers"]
            ),
            (
                { @Sendable in $0.phaseAdd(target: "ExampleApp", kind: .sources, position: .at(1)) }, ["target", "phase", "add"],
                ["--target=ExampleApp", "--position=1", "--", "sources"]
            ),
            (
                { @Sendable in $0.phaseAddScript(target: "ExampleApp", script: .inline("echo hi")) }, ["target", "phase", "add-script"],
                ["--target=ExampleApp", "--script=echo hi"]
            ),
            (
                { @Sendable in
                    $0.phaseAddScript(
                        target: "ExampleApp",
                        script: .file("Scripts/lint.sh"),
                        name: "Lint",
                        shell: "/bin/zsh",
                        inputs: ["a.swift", "b.swift"],
                        outputs: ["out.txt"],
                        inputFileLists: ["in.xcfilelist"],
                        outputFileLists: ["out1.xcfilelist", "out2.xcfilelist"],
                        runOnlyWhenInstalling: true,
                        echoEnvVars: false,
                        position: .before(3)
                    )
                },
                ["target", "phase", "add-script"],
                [
                    "--target=ExampleApp", "--script=@Scripts/lint.sh", "--name=Lint", "--shell=/bin/zsh", "--input=a.swift",
                    "--input=b.swift", "--output=out.txt", "--input-file-list=in.xcfilelist", "--output-file-list=out1.xcfilelist",
                    "--output-file-list=out2.xcfilelist", "--run-only-when-installing", "--no-echo-env-vars", "--before=3",
                ]
            ),
            (
                { @Sendable in $0.phaseAddScript(target: "ExampleApp", script: .inline("x"), echoEnvVars: true) },
                ["target", "phase", "add-script"], ["--target=ExampleApp", "--script=x", "--echo-env-vars"]
            ),
            (
                { @Sendable in $0.phaseAddCopy(target: "ExampleApp", destination: XcodeProjCopyDestination(.frameworks)) },
                ["target", "phase", "add-copy"], ["--target=ExampleApp", "--destination=frameworks"]
            ),
            (
                { @Sendable in
                    $0.phaseAddCopy(
                        target: "ExampleApp",
                        destination: XcodeProjCopyDestination(.resources, subpath: "Fonts/Extra"),
                        name: "Copy Fonts",
                        position: .after(2)
                    )
                },
                ["target", "phase", "add-copy"],
                ["--target=ExampleApp", "--destination=resources Fonts/Extra", "--name=Copy Fonts", "--after=2"]
            ),
            (
                { @Sendable in $0.phaseMove(target: "ExampleApp", index: 4, to: 1) }, ["target", "phase", "move"],
                ["--target=ExampleApp", "--to=1", "--", "4"]
            ),
            (
                { @Sendable in $0.phaseRemove(target: "ExampleApp", index: 3) }, ["target", "phase", "remove"],
                ["--target=ExampleApp", "--", "3"]
            ),
            // group
            ({ @Sendable in $0.groupList() }, ["group", "ls"], []),
            (
                { @Sendable in $0.groupList("/ExampleApp/Sources", recursive: true) }, ["group", "ls"],
                ["--recursive", "--", "/ExampleApp/Sources"]
            ),
            ({ @Sendable in $0.groupAdd("Sources") }, ["group", "add"], ["--", "Sources"]),
            (
                { @Sendable in $0.groupAdd("Views", parent: "/ExampleApp", folder: .path("UI")) }, ["group", "add"],
                ["--parent=/ExampleApp", "--path=UI", "--", "Views"]
            ),
            ({ @Sendable in $0.groupAdd("Docs", folder: .withoutFolder) }, ["group", "add"], ["--without-folder", "--", "Docs"]),
            (
                { @Sendable in $0.groupAdd("Generated", folder: .filesystemPath("Generated")) }, ["group", "add"],
                ["--filesystem-path=Generated", "--", "Generated"]
            ),
            (
                { @Sendable in $0.groupAddFile("Foo.swift", group: "/ExampleApp/Sources") }, ["group", "add-file"],
                ["--group=/ExampleApp/Sources", "--", "Foo.swift"]
            ),
            (
                { @Sendable in $0.groupRemoveFile("Foo.swift", group: "Sources") }, ["group", "remove-file"],
                ["--group=Sources", "--", "Foo.swift"]
            ),
            (
                { @Sendable in $0.groupRemoveFile("Foo.swift", group: "Sources", force: true) }, ["group", "remove-file"],
                ["--group=Sources", "--force", "--", "Foo.swift"]
            ),
            ({ @Sendable in $0.groupRemove("/ExampleApp/Old") }, ["group", "remove"], ["--", "/ExampleApp/Old"]),
            ({ @Sendable in $0.groupRemove("/ExampleApp/Old", force: true) }, ["group", "remove"], ["--force", "--", "/ExampleApp/Old"]),
            (
                { @Sendable in $0.groupInclude(group: "Generated", target: "ExampleApp") }, ["group", "include"],
                ["--group=Generated", "--target=ExampleApp"]
            ),
            (
                { @Sendable in $0.groupInclude("Foo.swift", group: "Sources", target: "ExampleApp", phase: 1) },
                ["group", "include"], ["--group=Sources", "--target=ExampleApp", "--phase=1", "--", "Foo.swift"]
            ),
            (
                { @Sendable in $0.groupExclude(group: "Generated", target: "ExampleApp") }, ["group", "exclude"],
                ["--group=Generated", "--target=ExampleApp"]
            ),
            (
                { @Sendable in $0.groupExclude("Foo.swift", group: "Sources", target: "ExampleApp", phase: 2) },
                ["group", "exclude"], ["--group=Sources", "--target=ExampleApp", "--phase=2", "--", "Foo.swift"]
            ),
            (
                { @Sendable in $0.groupSetHeaderVisibility("Example.h", group: "Headers", target: "ExampleKit", visibility: .public) },
                ["group", "set-header-visibility"],
                ["--group=Headers", "--target=ExampleKit", "--visibility=public", "--", "Example.h"]
            ),
            // pkg
            ({ @Sendable in $0.packageList() }, ["pkg", "list"], []),
            (
                { @Sendable in $0.packageAdd("https://example.test/example-kit.git", requirement: .from("1.2.0")) },
                ["pkg", "add"], ["--from=1.2.0", "--", "https://example.test/example-kit.git"]
            ),
            (
                { @Sendable in
                    $0.packageAdd(
                        "https://example.test/example-kit.git",
                        requirement: .exact("2.0.0"),
                        link: XcodeProjProductLink(product: "ExampleKit", target: "ExampleApp")
                    )
                },
                ["pkg", "add"],
                ["--exact=2.0.0", "--product=ExampleKit", "--target=ExampleApp", "--", "https://example.test/example-kit.git"]
            ),
            ({ @Sendable in $0.packageAddLocal("../ExampleKit") }, ["pkg", "add-local"], ["--", "../ExampleKit"]),
            (
                { @Sendable in $0.packageAddLocal("../ExampleKit", link: XcodeProjProductLink(product: "ExampleKit", target: "ExampleApp"))
                },
                ["pkg", "add-local"], ["--product=ExampleKit", "--target=ExampleApp", "--", "../ExampleKit"]
            ),
            ({ @Sendable in $0.packageRemove("example-kit") }, ["pkg", "remove"], ["--", "example-kit"]),
            (
                { @Sendable in $0.packageLink("ExampleKit", package: "example-kit", target: "ExampleApp") },
                ["pkg", "link"], ["--package=example-kit", "--target=ExampleApp", "--", "ExampleKit"]
            ),
            (
                { @Sendable in $0.packageLink("ExampleKit", package: "example-kit", target: "ExampleApp", embed: .embedAndSign) },
                ["pkg", "link"], ["--package=example-kit", "--target=ExampleApp", "--embed", "--", "ExampleKit"]
            ),
            (
                { @Sendable in $0.packageLink("ExampleKit", package: "example-kit", target: "ExampleApp", embed: .embedWithoutSigning) },
                ["pkg", "link"], ["--package=example-kit", "--target=ExampleApp", "--embed", "--no-codesign", "--", "ExampleKit"]
            ),
            (
                { @Sendable in $0.packageUnlink("ExampleKit", target: "ExampleApp") }, ["pkg", "unlink"],
                ["--target=ExampleApp", "--", "ExampleKit"]
            ),
            (
                { @Sendable in $0.packageUnlink("ExampleKit", package: "example-kit", target: "ExampleApp") },
                ["pkg", "unlink"], ["--package=example-kit", "--target=ExampleApp", "--", "ExampleKit"]
            ),
            (
                { @Sendable in $0.packageLinkPlugin("ExampleLint", package: "example-kit", target: "ExampleApp") },
                ["pkg", "link-plugin"], ["--package=example-kit", "--target=ExampleApp", "--", "ExampleLint"]
            ),
            (
                { @Sendable in $0.packageUnlinkPlugin("ExampleLint", target: "ExampleApp") }, ["pkg", "unlink-plugin"],
                ["--target=ExampleApp", "--", "ExampleLint"]
            ),
            (
                { @Sendable in $0.packageUnlinkPlugin("ExampleLint", package: "example-kit", target: "ExampleApp") },
                ["pkg", "unlink-plugin"], ["--package=example-kit", "--target=ExampleApp", "--", "ExampleLint"]
            ),
        ] as [(@Sendable (XcodeProjCLI) -> XcodeProjCLI, [String], [String])]
    )
    func leaves(build: @Sendable (XcodeProjCLI) -> XcodeProjCLI, subcommand: [String], expected: [String]) {
        let bare = build(Self.xcodeproj()).command()
        #expect(bare.executableName == "xcrun")
        let prefix: [String] = ["xcodeproj"] + subcommand
        let expectedBare: [String] = prefix + expected
        #expect(bare.arguments == expectedBare)
        let configured = build(Self.xcodeproj().project(Self.project)).command()
        let projectOption: [String] = ["--project=\(Self.project)"]
        let expectedConfigured: [String] = prefix + projectOption + expected
        #expect(configured.arguments == expectedConfigured)
    }

    @Test("init takes the new project's path and never renders --project")
    func initProject() {
        #expect(
            Self.xcodeproj().initProject("/tmp/ExampleApp/ExampleApp.xcodeproj").command().arguments == [
                "xcodeproj", "init", "--", Self.project,
            ])
        #expect(
            Self.xcodeproj().project("/tmp/Other.xcodeproj").initProject(Self.project).command().arguments == [
                "xcodeproj", "init", "--", Self.project,
            ])
    }

    @Test("project persists across operations in either call order, and nil removes it")
    func projectPersists() {
        let configured = Self.xcodeproj().targetList().project(Self.project)
        #expect(configured.command().arguments == ["xcodeproj", "target", "list", "--project=\(Self.project)"])
        #expect(
            configured.initProject("/tmp/New.xcodeproj").packageList().command().arguments == [
                "xcodeproj", "pkg", "list", "--project=\(Self.project)",
            ])
        #expect(
            configured.project("/tmp/B.xcodeproj").project("/tmp/C.xcodeproj").targetList().command().arguments == [
                "xcodeproj", "target", "list", "--project=/tmp/C.xcodeproj",
            ])
        #expect(configured.project(nil).targetList().command().arguments == ["xcodeproj", "target", "list"])
    }

    @Test("A direct launcher runs xcodeproj's own executable")
    func directLauncher() {
        let command = XcodeProjCLI(context: ShellContext(environment: [:]), launcher: .direct(path: "/opt/xcodeproj")).targetList()
            .command()
        #expect(command.executableName == "/opt/xcodeproj")
        #expect(command.arguments == ["target", "list"])
    }

    @Test(
        "Each package requirement renders its flags",
        arguments: [
            (XcodeProjPackageRequirement.from("1.0.0"), ["--from=1.0.0"]),
            (.upToNextMinor("1.2.0"), ["--up-to-next-minor=1.2.0"]),
            (.exact("1.2.3"), ["--exact=1.2.3"]),
            (.range(min: "1.0.0", max: "2.0.0"), ["--range-min=1.0.0", "--range-max=2.0.0"]),
            (.branch("main"), ["--branch=main"]),
            (.revision("abc123"), ["--revision=abc123"]),
        ]
    )
    func requirements(requirement: XcodeProjPackageRequirement, expected: [String]) {
        #expect(requirement.arguments == expected)
        #expect(
            Self.xcodeproj().packageAdd("https://example.test/p.git", requirement: requirement).command().arguments == [
                "xcodeproj", "pkg", "add",
            ] + expected + ["--", "https://example.test/p.git"])
    }

    @Test(
        "Each phase position renders its flag",
        arguments: [
            (XcodeProjPhasePosition.at(1), ["--position=1"]),
            (.before(2), ["--before=2"]),
            (.after(3), ["--after=3"]),
        ]
    )
    func positions(position: XcodeProjPhasePosition, expected: [String]) {
        #expect(position.arguments == expected)
        #expect(
            Self.xcodeproj().phaseAdd(target: "T", kind: .resources, position: position).command().arguments == [
                "xcodeproj", "target", "phase", "add", "--target=T",
            ] + expected + ["--", "resources"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        let first = Self.xcodeproj().settingSet("K", value: .list(["a", "b"]), target: "T").trailingArguments(["--extra"])
        #expect(first.targetList().command().arguments == ["xcodeproj", "target", "list"])
        #expect(first.groupList().command().arguments == ["xcodeproj", "group", "ls"])
    }

    @Test("custom and trailingArguments are the escape hatches; trailing arguments precede the positionals' --")
    func escapeHatches() {
        let configured = Self.xcodeproj().project(Self.project)
        #expect(
            configured.custom(["target", "future"]).command().arguments == ["xcodeproj", "target", "future", "--project=\(Self.project)"])
        #expect(Self.xcodeproj().custom([]).command().arguments == ["xcodeproj"])
        let get = Self.xcodeproj().settingGet("SWIFT_VERSION")
        #expect(
            get.trailingArguments(["--new", "v"]).command().arguments == [
                "xcodeproj", "setting", "get", "--new", "v", "--", "SWIFT_VERSION",
            ])
        #expect(
            get.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "xcodeproj", "setting", "get", "-b", "--", "SWIFT_VERSION",
            ])
        #expect(
            get.trailingArguments(["-a"]).trailingArguments([]).command().arguments == [
                "xcodeproj", "setting", "get", "--", "SWIFT_VERSION",
            ])
        let set = Self.xcodeproj().settingSet("K", value: .string("-v"))
        #expect(set.trailingArguments(["--x"]).command().arguments == ["xcodeproj", "setting", "set", "--x", "--", "K", "-v"])
    }

    @Test("Empty repeatable lists render nothing, and an empty set-multi list still separates the key")
    func emptyArrays() {
        #expect(
            Self.xcodeproj().phaseAddScript(target: "T", script: .inline("x"), inputs: [], outputs: []).command().arguments == [
                "xcodeproj", "target", "phase", "add-script", "--target=T", "--script=x",
            ])
        #expect(
            Self.xcodeproj().settingSet("ARCHS", value: .list([])).command().arguments == [
                "xcodeproj", "setting", "set-multi", "--", "ARCHS",
            ])
    }

    @Test("Values with spaces or a leading dash follow the -- that keeps them positionals")
    func awkwardValues() {
        #expect(
            Self.xcodeproj().project("/tmp/My Project/-App.xcodeproj").groupAddFile("-My File.swift", group: "My Group").command().arguments
                == [
                    "xcodeproj", "group", "add-file", "--project=/tmp/My Project/-App.xcodeproj", "--group=My Group",
                    "--", "-My File.swift",
                ])
        #expect(
            Self.xcodeproj().settingSet("OTHER_SWIFT_FLAGS", value: .string("-D DEBUG")).command().arguments == [
                "xcodeproj", "setting", "set", "--", "OTHER_SWIFT_FLAGS", "-D DEBUG",
            ])
        #expect(
            Self.xcodeproj().project("-App.xcodeproj").settingGet("SWIFT_VERSION", target: "-Lab", config: "-Debug").command().arguments
                == [
                    "xcodeproj", "setting", "get", "--project=-App.xcodeproj", "--target=-Lab", "--config=-Debug", "--", "SWIFT_VERSION",
                ])
    }

    @Test("Raw values match xcodeproj help")
    func rawValues() {
        #expect(XcodeProjPhaseKind.allCases.map(\.rawValue) == ["sources", "resources", "frameworks", "headers"])
        #expect(XcodeProjHeaderVisibility.allCases.map(\.rawValue) == ["public", "private", "project"])
        #expect(
            XcodeProjCopyDestination.Keyword.allCases.map(\.rawValue) == [
                "absolute-path", "wrapper", "info-plist", "pkg-info", "main-executable", "contents", "executables", "resources", "headers",
                "private-headers", "frameworks", "shared-frameworks", "shared-support", "plugins", "apple-scripts", "java", "product",
                "xpc-services", "system-extensions", "extensions", "app-clips", "main-executable-shallow",
            ])
        let productTypes: [XcodeProjProductType] = [
            .application, .appExtension, .framework, .dynamicLibrary, .staticLibrary, .bundle, .unitTestBundle, .uiTestBundle, .tool,
            .kernelExtension, .instrumentsPackage, .xcodeExtension, .watchApp, .watchExtension, .driverExtension,
        ]
        #expect(
            productTypes.map(\.rawValue) == [
                "application", "app-extension", "framework", "library.dynamic", "library.static", "bundle", "unit-test-bundle",
                "ui-test-bundle", "tool", "kernel-extension", "instruments-package", "xcode-extension", "watch-app", "watch-extension",
                "driver-extension",
            ])
        #expect(XcodeProjScript.inline("echo").argumentValue == "echo")
        #expect(XcodeProjScript.file("lint.sh").argumentValue == "@lint.sh")
        #expect(XcodeProjCopyDestination(.absolutePath, subpath: "/opt/example").argumentValue == "absolute-path /opt/example")
        #expect(XcodeProjEmbedding.allCases.map(\.arguments) == [["--embed"], ["--embed", "--no-codesign"]])
        #expect(XcodeProjGroupFolder.withoutFolder.arguments == ["--without-folder"])
    }
}
