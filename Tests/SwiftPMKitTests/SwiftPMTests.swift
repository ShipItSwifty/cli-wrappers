import SwiftyShell
import Testing

@testable import SwiftPMKit

@Suite("SwiftPM")
struct SwiftPMTests {
    static func swift() -> SwiftPM {
        SwiftPM(context: ShellContext(environment: [:]), executablePath: "swift")
    }

    @Test("Defaults to the swift executable with no arguments, and honours the executable path")
    func defaults() {
        let command = SwiftPM(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "swift")
        #expect(command.arguments.isEmpty)
        let custom = SwiftPM(context: ShellContext(environment: [:]), executablePath: "/opt/swift/bin/swift").version().command()
        #expect(custom.executableName == "/opt/swift/bin/swift")
        #expect(custom.arguments == ["--version"])
    }

    @Test(
        "Build, test, and run operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.build() }, ["build"]),
            ({ @Sendable in $0.build(subset: .product("example-cli")) }, ["build", "--product=example-cli"]),
            ({ @Sendable in $0.build(subset: .allIncludingTests) }, ["build", "--build-tests"]),
            (
                { @Sendable in
                    $0.build(
                        subset: .target("ExampleCore"), codeCoverage: true, staticSwiftStdlib: true, printManifestJobGraph: true,
                        printPIFManifestGraph: true,
                        sbom: SwiftPMSBOM(specs: [.cyclonedx, .spdx3], outputDir: "sbom dir", filter: .product, warningOnly: true))
                },
                [
                    "build", "--target=ExampleCore", "--enable-code-coverage", "--static-swift-stdlib", "--print-manifest-job-graph",
                    "--print-pif-manifest-graph", "--sbom-spec=cyclonedx", "--sbom-spec=spdx3", "--sbom-output-dir=sbom dir",
                    "--sbom-filter=product", "--sbom-warning-only",
                ]
            ),
            ({ @Sendable in $0.build(staticSwiftStdlib: false) }, ["build", "--no-static-swift-stdlib"]),
            ({ @Sendable in $0.build(sbom: SwiftPMSBOM(specs: [])) }, ["build"]),
            ({ @Sendable in $0.binPath() }, ["build", "--show-bin-path"]),
            ({ @Sendable in $0.test() }, ["test"]),
            ({ @Sendable in $0.test(parallel: .disabled) }, ["test", "--no-parallel"]),
            ({ @Sendable in $0.test(parallel: .enabled()) }, ["test", "--parallel"]),
            (
                { @Sendable in
                    $0.test(
                        parallel: .enabled(workers: 1), maximumRepetitions: 5, repeatUntil: .fail, eventStreamOutputPath: "events.jsonl",
                        eventStreamVersion: "6.3", xunitOutput: "xctest.xml", attachmentsPath: "attachments dir", codeCoverage: true,
                        testableImports: false,
                        xctest: false, swiftTesting: true, skipBuild: true, filter: ["Suite/test", "Other"], skip: ["Integration"])
                },
                [
                    "test", "--parallel", "--num-workers=1", "--maximum-repetitions=5", "--repeat-until=fail",
                    "--event-stream-output-path=events.jsonl", "--event-stream-version=6.3", "--xunit-output", "xctest.xml",
                    "--attachments-path=attachments dir",
                    "--enable-code-coverage", "--disable-testable-imports", "--disable-xctest", "--enable-swift-testing", "--skip-build",
                    "--filter=Suite/test", "--filter=Other", "--skip=Integration",
                ]
            ),
            (
                { @Sendable in $0.test(testableImports: true, xctest: true, swiftTesting: false) },
                [
                    "test", "--enable-testable-imports", "--enable-xctest", "--disable-swift-testing",
                ]
            ),
            ({ @Sendable in $0.codeCoveragePath() }, ["test", "--show-codecov-path"]),
            ({ @Sendable in $0.listTests() }, ["test", "list"]),
            (
                { @Sendable in $0.listTests(skipBuild: true, xctest: false, swiftTesting: true) },
                [
                    "test", "list", "--skip-build", "--disable-xctest", "--enable-swift-testing",
                ]
            ),
            ({ @Sendable in $0.runExecutable("example-cli") }, ["run", "example-cli"]),
            (
                { @Sendable in $0.runExecutable("example-cli", arguments: ["--flag", "two words", "-x"], skipBuild: true, buildTests: true)
                },
                ["run", "--skip-build", "--build-tests", "example-cli", "--flag", "two words", "-x"]
            ),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.custom(["package", "experimental-install"]) }, ["package", "experimental-install"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (SwiftPM) -> SwiftPM, [String])]
    )
    func operations(build: @Sendable (SwiftPM) -> SwiftPM, expected: [String]) {
        #expect(build(Self.swift()).command().arguments == expected)
    }

    @Test("xunitOutput renders as two arguments, so swift test's own command-line rewrite recognizes it")
    func xunitOutputIsTwoArguments() {
        #expect(
            Self.swift().test(parallel: .enabled(), xunitOutput: "build/xunit.xml").command().arguments == [
                "test", "--parallel", "--xunit-output", "build/xunit.xml",
            ])
        #expect(
            Self.swift().test(xunitOutput: "My Results/xunit.xml").command().arguments == [
                "test", "--xunit-output", "My Results/xunit.xml",
            ])
        #expect(Self.swift().test(xunitOutput: nil).command().arguments == ["test"])
        #expect(!Self.swift().test(xunitOutput: "x.xml").command().arguments.contains { $0.hasPrefix("--xunit-output=") })
    }

    @Test("A dash-leading xunitOutput path gets a ./ prefix so swift reads it as a value")
    func xunitOutputDashPath() {
        #expect(
            Self.swift().test(xunitOutput: "-results.xml").command().arguments == ["test", "--xunit-output", "./-results.xml"])
        #expect(Self.swift().test(xunitOutput: "./-results.xml").command().arguments == ["test", "--xunit-output", "./-results.xml"])
    }

    @Test("The other swift test options stay joined: swift test and Swift Testing both read them in either form")
    func otherTestOptionsStayJoined() {
        #expect(
            Self.swift().test(
                parallel: .enabled(workers: 2), eventStreamOutputPath: "e.jsonl", attachmentsPath: "att", filter: ["A"], skip: ["B"]
            ).command().arguments == [
                "test", "--parallel", "--num-workers=2", "--event-stream-output-path=e.jsonl", "--attachments-path=att", "--filter=A",
                "--skip=B",
            ])
    }

    @Test(
        "swift format operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.formatLint(paths: [], recursive: false, strict: false) }, ["format", "lint"]),
            (
                { @Sendable in $0.formatLint(paths: ["Sources", "-"], configuration: ".swift-format", recursive: true, strict: true) },
                ["format", "lint", "--configuration=.swift-format", "--recursive", "--strict", "--", "Sources", "-"]
            ),
            (
                { @Sendable in
                    $0.formatLint(
                        paths: ["Sources dir"], recursive: false, parallel: true, ignoreUnparsableFiles: true, followSymlinks: true,
                        colorDiagnostics: false, strict: false)
                },
                [
                    "format", "lint", "--parallel", "--ignore-unparsable-files", "--follow-symlinks", "--no-color-diagnostics", "--",
                    "Sources dir",
                ]
            ),
            ({ @Sendable in $0.format(paths: []) }, ["format", "format"]),
            (
                { @Sendable in
                    $0.format(
                        paths: ["Sources", "Tests"], inPlace: true, configuration: "{\"indentation\": {\"spaces\": 2}}", recursive: true,
                        parallel: true, ignoreUnparsableFiles: true, followSymlinks: true, colorDiagnostics: true)
                },
                [
                    "format", "format", "--in-place", "--configuration={\"indentation\": {\"spaces\": 2}}", "--recursive", "--parallel",
                    "--ignore-unparsable-files", "--follow-symlinks", "--color-diagnostics", "--", "Sources", "Tests",
                ]
            ),
            ({ @Sendable in $0.formatDumpConfiguration() }, ["format", "dump-configuration"]),
            (
                { @Sendable in $0.formatDumpConfiguration(effective: true, configuration: ".swift-format") },
                [
                    "format", "dump-configuration", "--effective", "--configuration=.swift-format",
                ]
            ),
        ] as [(@Sendable (SwiftPM) -> SwiftPM, [String])]
    )
    func formatOperations(build: @Sendable (SwiftPM) -> SwiftPM, expected: [String]) {
        #expect(build(Self.swift()).command().arguments == expected)
    }

    @Test(
        "Code coverage is a tri-state flag on build and test",
        arguments: [
            (true, ["--enable-code-coverage"]),
            (false, ["--disable-code-coverage"]),
            (nil, []),
        ] as [(Bool?, [String])]
    )
    func codeCoverage(value: Bool?, flag: [String]) {
        #expect(Self.swift().build(codeCoverage: value).command().arguments == ["build"] + flag)
        #expect(Self.swift().test(codeCoverage: value).command().arguments == ["test"] + flag)
    }

    @Test("Global options reach only the operations that take them")
    func optionsPerOperation() {
        let configured = Self.swift()
            .packagePath("package path")
            .scratchPath("scratch path")
            .configuration(.release)
            .options([.forceResolvedVersions, .xswiftc("-warnings-as-errors")])
        let global = [
            "--package-path=package path", "--scratch-path=scratch path", "--configuration=release", "--force-resolved-versions",
            "-Xswiftc", "-warnings-as-errors",
        ]
        #expect(configured.build(subset: .product("cli")).command().arguments == ["build"] + global + ["--product=cli"])
        #expect(configured.binPath().command().arguments == ["build"] + global + ["--show-bin-path"])
        #expect(configured.test(parallel: .enabled()).command().arguments == ["test"] + global + ["--parallel"])
        #expect(configured.codeCoveragePath().command().arguments == ["test"] + global + ["--show-codecov-path"])
        #expect(configured.listTests(skipBuild: true).command().arguments == ["test", "list"] + global + ["--skip-build"])
        #expect(configured.runExecutable("cli", arguments: ["-v"]).command().arguments == ["run"] + global + ["cli", "-v"])
        #expect(configured.describePackage(type: .json).command().arguments == ["package"] + global + ["describe", "--type=json"])
        #expect(configured.resolve().command().arguments == ["package"] + global + ["resolve"])
        #expect(configured.plugin("lint").command().arguments == ["package"] + global + ["plugin", "lint"])
        #expect(
            configured.formatLint(paths: ["Sources"], recursive: false, strict: false).command().arguments == [
                "format", "lint", "--", "Sources",
            ])
        #expect(configured.format(paths: ["Sources"]).command().arguments == ["format", "format", "--", "Sources"])
        #expect(configured.formatDumpConfiguration().command().arguments == ["format", "dump-configuration"])
        #expect(configured.version().command().arguments == ["--version"])
        #expect(configured.custom(["package", "update"]).command().arguments == ["package", "update"])
        #expect(configured.command().arguments.isEmpty)
    }

    @Test("Global options persist across operations, in either call order")
    func optionsPersist() {
        #expect(Self.swift().build().packagePath("p").command().arguments == ["build", "--package-path=p"])
        #expect(Self.swift().packagePath("p").build().resolve().command().arguments == ["package", "--package-path=p", "resolve"])
        #expect(Self.swift().test().option(.quiet).command().arguments == ["test", "--quiet"])
        #expect(
            Self.swift().option(.quiet).formatLint(paths: [], recursive: false, strict: false).clean().command().arguments == [
                "package", "--quiet", "clean",
            ])
    }

    @Test("Setters are idempotent; the option list appends in order")
    func settersTwice() {
        let arguments = Self.swift()
            .packagePath("one")
            .packagePath("two")
            .scratchPath("a")
            .scratchPath("b")
            .configuration(.debug)
            .configuration(.release)
            .build()
            .command()
            .arguments
        #expect(arguments == ["build", "--package-path=two", "--scratch-path=b", "--configuration=release"])
        let cleared = Self.swift().packagePath("p").packagePath(nil).scratchPath("s").scratchPath(nil).configuration(.release)
            .configuration(nil)
        #expect(cleared.build().command().arguments == ["build"])
        let repeated = Self.swift()
            .option(.xswiftc("-g"))
            .option(.xswiftc("-g"))
            .options([.sanitize(.address), .sanitize(.undefined)])
            .options([])
            .build()
            .command()
            .arguments
        #expect(repeated == ["build", "-Xswiftc", "-g", "-Xswiftc", "-g", "--sanitize=address", "--sanitize=undefined"])
    }

    @Test("A new operation drops the previous operation's arguments and trailing arguments")
    func operationsReplace() {
        #expect(Self.swift().test(filter: ["A"]).build().command().arguments == ["build"])
        #expect(
            Self.swift().formatLint(paths: ["Sources"], recursive: false, strict: false).trailingArguments(["--parallel"]).resolve()
                .command().arguments == [
                    "package", "resolve",
                ])
        #expect(Self.swift().runExecutable("cli", arguments: ["one"]).listTests().command().arguments == ["test", "list"])
        #expect(
            Self.swift().plugin("lint", arguments: ["one"]).trailingArguments(["-x"]).clean().command().arguments == ["package", "clean"])
        #expect(Self.swift().custom(["package", "update"]).version().command().arguments == ["--version"])
    }

    @Test("Trailing arguments come after the operation's own, and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.swift()
            .packagePath("p")
            .test(skipBuild: true)
            .trailingArguments(["--first"])
            .trailingArguments(["-Xswiftc", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["test", "--package-path=p", "--skip-build", "-Xswiftc", "two words", "-dash"])
        #expect(Self.swift().version().trailingArguments([]).command().arguments == ["--version"])
        #expect(Self.swift().trailingArguments(["--help"]).command().arguments == ["--help"])
    }

    @Test("Trailing arguments precede the executable of swift run and the verb of a plugin")
    func trailingArgumentsBeforePassthrough() {
        #expect(
            Self.swift().runExecutable("cli", arguments: ["--json"], skipBuild: true).trailingArguments(["--debugger"]).command().arguments
                == ["run", "--skip-build", "--debugger", "cli", "--json"])
        #expect(
            Self.swift().plugin("format-source", arguments: ["--fix"]).trailingArguments(["--allow-writing-to-directory", "docs"]).command()
                .arguments == ["package", "plugin", "--allow-writing-to-directory", "docs", "format-source", "--fix"])
        #expect(
            Self.swift().formatLint(paths: ["-dash.swift"], recursive: false, strict: false).trailingArguments(["--parallel"]).command()
                .arguments == [
                    "format", "lint", "--parallel", "--", "-dash.swift",
                ])
        #expect(
            Self.swift().computeChecksum("a.zip").trailingArguments(["--verbose"]).command().arguments == [
                "package", "compute-checksum", "--verbose", "--", "a.zip",
            ])
    }

    @Test("Values that start with a dash stay attached to their option, and paths follow a --")
    func dashLeadingValues() {
        let configured = Self.swift().packagePath("-p").scratchPath("-s")
        #expect(
            configured.build(subset: .product("-x")).command().arguments == [
                "build", "--package-path=-p", "--scratch-path=-s", "--product=-x",
            ])
        #expect(Self.swift().build(subset: .target("-t")).command().arguments == ["build", "--target=-t"])
        #expect(
            Self.swift().test(eventStreamOutputPath: "-e.jsonl", filter: ["-slow", "two words"], skip: ["-x"]).command().arguments == [
                "test", "--event-stream-output-path=-e.jsonl", "--filter=-slow", "--filter=two words", "--skip=-x",
            ])
        #expect(
            Self.swift().format(paths: ["-a.swift", "b c.swift"]).command().arguments == [
                "format", "format", "--", "-a.swift", "b c.swift",
            ])
        #expect(
            Self.swift().option(.xswiftc("-warnings-as-errors")).build().command().arguments == [
                "build", "-Xswiftc", "-warnings-as-errors",
            ])
    }

    @Test("Value sets match the values swift accepts")
    func rawValues() {
        #expect(SwiftPMConfiguration.allCases.map(\.rawValue) == ["debug", "release"])
        #expect(SwiftPMDescribeType.allCases.map(\.rawValue) == ["json", "text", "mermaid"])
        #expect(SwiftPMDependencyFormat.allCases.map(\.rawValue) == ["text", "dot", "json", "flatlist"])
        #expect(SwiftPMExecutablesFormat.allCases.map(\.rawValue) == ["flatlist", "json"])
        #expect(SwiftPMTraitsFormat.allCases.map(\.rawValue) == ["text", "json"])
        #expect(SwiftPMManifestCacheMode.allCases.map(\.rawValue) == ["shared", "local", "none"])
        #expect(SwiftPMCheckingMode.allCases.map(\.rawValue) == ["strict", "warn"])
        #expect(SwiftPMSanitizer.allCases.map(\.rawValue) == ["address", "thread", "undefined", "scudo", "fuzzer"])
        #expect(SwiftPMImportCheckMode.allCases.map(\.rawValue) == ["none", "warn", "error"])
        #expect(SwiftPMDebugInfoFormat.allCases.map(\.rawValue) == ["dwarf", "codeview", "none"])
        #expect(SwiftPMRepeatCondition.allCases.map(\.rawValue) == ["pass", "fail"])
        #expect(SwiftPMSBOMFilter.allCases.map(\.rawValue) == ["all", "product", "package"])
        #expect(
            SwiftPMPackageType.allCases.map(\.rawValue) == [
                "library", "executable", "tool", "build-tool-plugin", "command-plugin", "macro", "empty",
            ])
        #expect(SwiftPMDependencyType.allCases.map(\.rawValue) == ["url", "path", "registry"])
        #expect(
            SwiftPMProductType.allCases.map(\.rawValue) == ["executable", "library", "static-library", "dynamic-library", "plugin"])
        #expect(SwiftPMTargetType.allCases.map(\.rawValue) == ["library", "executable", "test", "macro"])
        #expect(SwiftPMTestingLibrary.allCases.map(\.rawValue) == ["xctest", "swift-testing", "none"])
        #expect(
            SwiftPMAccessLevel.allCases.map(\.rawValue) == ["private", "fileprivate", "internal", "package", "public", "open"])
        #expect(
            SwiftPMCompletionMode.allCases.map(\.rawValue) == [
                "generate-bash-script", "generate-zsh-script", "generate-fish-script", "list-dependencies", "list-executables",
                "list-snippets",
            ])
        #expect([SwiftPMSBOMSpec.cyclonedx, .spdx, .cyclonedx1, .spdx3].map(\.rawValue) == ["cyclonedx", "spdx", "cyclonedx1", "spdx3"])
        #expect(SwiftPMSBOMSpec("cyclonedx2").rawValue == "cyclonedx2")
        #expect(SwiftPMBuildSystem.swiftbuild.rawValue == "swiftbuild")
        #expect(SwiftPMBuildSystem("native").rawValue == "native")
    }
}
