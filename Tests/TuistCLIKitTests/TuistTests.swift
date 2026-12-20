import SwiftyShell
import Testing

@testable import TuistCLIKit

@Suite("Tuist")
struct TuistTests {
    private static func tuist() -> Tuist {
        Tuist(context: ShellContext(environment: [:]), executablePath: "tuist")
    }

    @Test("Defaults to the tuist executable with no arguments, and honours the executable path")
    func defaults() {
        let command = Tuist(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "tuist")
        #expect(command.arguments.isEmpty)
        let custom = Tuist(context: ShellContext(environment: [:]), executablePath: "/opt/bin/tuist").version().command()
        #expect(custom.executableName == "/opt/bin/tuist")
        #expect(custom.arguments == ["version"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.install() }, ["install"]),
            ({ @Sendable in $0.install(update: true) }, ["install", "--update"]),
            (
                { @Sendable in $0.install(swiftPackageArguments: ["--replace-scm-with-registry"]) },
                ["install", "--replace-scm-with-registry"]
            ),
            ({ @Sendable in $0.generate() }, ["generate"]),
            ({ @Sendable in $0.generate(open: false) }, ["generate", "--no-open"]),
            (
                { @Sendable in $0.generate(open: true, binaryCache: false, focusTargets: ["ExampleApp", "tag:feature"]) },
                ["generate", "run", "--open", "--no-binary-cache", "ExampleApp", "tag:feature"]
            ),
            ({ @Sendable in $0.generate(binaryCache: true) }, ["generate", "--binary-cache"]),
            (
                { @Sendable in $0.generate(cacheProfile: .sourcesOnly, destination: .simulator) },
                ["generate", "--cache-profile", "none", "--destination", "simulator"]
            ),
            (
                { @Sendable in $0.generate(cacheProfile: TuistCacheProfile("ci-profile")) },
                ["generate", "--cache-profile", "ci-profile"]
            ),
            ({ @Sendable in $0.edit() }, ["edit"]),
            ({ @Sendable in $0.edit(permanent: true, onlyCurrentDirectory: true) }, ["edit", "--permanent", "--only-current-directory"]),
            ({ @Sendable in $0.dump() }, ["dump"]),
            ({ @Sendable in $0.dump(.workspace) }, ["dump", "workspace"]),
            ({ @Sendable in $0.build() }, ["build"]),
            ({ @Sendable in $0.build(clean: true) }, ["build", "--clean"]),
            ({ @Sendable in $0.build(scheme: "ExampleApp", clean: true) }, ["build", "run", "--clean", "ExampleApp"]),
            ({ @Sendable in $0.test() }, ["test"]),
            ({ @Sendable in $0.test(scheme: "ExampleApp", testPlan: "CI") }, ["test", "run", "ExampleApp", "--test-plan", "CI"]),
            (
                { @Sendable in $0.test(xcodebuildArguments: ["-destination", "platform=iOS Simulator,name=iPhone 16"]) },
                ["test", "--", "-destination", "platform=iOS Simulator,name=iPhone 16"]
            ),
            ({ @Sendable in $0.runApp("ExampleApp") }, ["run", "ExampleApp"]),
            (
                { @Sendable in $0.runApp("ExampleApp", arguments: ["--help", "two words"], generate: true, clean: true, rosetta: true) },
                ["run", "--generate", "--clean", "--rosetta", "ExampleApp", "--", "--help", "two words"]
            ),
            ({ @Sendable in $0.clean() }, ["clean"]),
            ({ @Sendable in $0.clean([.plugins, .dependencies]) }, ["clean", "plugins", "dependencies"]),
            ({ @Sendable in $0.clean([TuistCleanCategory("futureCategory")], remote: true) }, ["clean", "--remote", "futureCategory"]),
            ({ @Sendable in $0.graph() }, ["graph"]),
            (
                { @Sendable in $0.graph(format: .json, open: false, outputPath: "build/graph") },
                ["graph", "--format", "json", "--no-open", "--output-path", "build/graph"]
            ),
            (
                {
                    @Sendable in
                    $0.graph(
                        targets: ["ExampleApp"],
                        skipTestTargets: true,
                        skipExternalDependencies: true,
                        skipMacroSupportTargets: true,
                        algorithm: .circo
                    )
                },
                [
                    "graph", "--skip-test-targets", "--skip-external-dependencies", "--skip-macro-support-targets", "--algorithm", "circo",
                    "ExampleApp",
                ]
            ),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.custom(["auth", "whoami"]) }, ["auth", "whoami"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (Tuist) -> Tuist, [String])]
    )
    func operations(build: @Sendable (Tuist) -> Tuist, expected: [String]) {
        #expect(build(Self.tuist()).command().arguments == expected)
    }

    @Test("Options render after the subcommand's own options and before its positionals")
    func optionPlacement() {
        let arguments = Self.tuist()
            .path("Example App")
            .configuration("Debug")
            .platform(.iOS)
            .device("iPhone 16")
            .os("18.2")
            .verbose()
            .quiet()
            .build(scheme: "ExampleApp", clean: true)
            .command()
            .arguments
        #expect(
            arguments == [
                "build", "run", "--clean", "--path", "Example App", "--configuration", "Debug", "--platform", "ios", "--device",
                "iPhone 16",
                "--os", "18.2", "--verbose", "--quiet", "ExampleApp",
            ])
    }

    @Test("Each option reaches only the subcommands that take it")
    func optionsPerOperation() {
        let configured = Self.tuist().path("Proj").configuration("Debug").platform(.macOS).device("Mac").os("15.0").verbose()
        #expect(configured.install().command().arguments == ["install", "--path", "Proj", "--verbose"])
        #expect(configured.clean().command().arguments == ["clean", "--path", "Proj", "--verbose"])
        #expect(configured.edit().command().arguments == ["edit", "--path", "Proj", "--verbose"])
        #expect(configured.dump().command().arguments == ["dump", "--path", "Proj", "--verbose"])
        #expect(
            configured.generate(focusTargets: ["App"]).command().arguments == [
                "generate", "run", "--path", "Proj", "--configuration", "Debug", "--verbose", "App",
            ])
        #expect(
            configured.test().command().arguments == [
                "test", "--path", "Proj", "--configuration", "Debug", "--platform", "macos", "--device", "Mac", "--os", "15.0",
                "--verbose",
            ])
        #expect(
            configured.runApp("App").command().arguments == [
                "run", "--path", "Proj", "--configuration", "Debug", "--device", "Mac", "--os", "15.0", "--verbose", "App",
            ])
        #expect(configured.graph().command().arguments == ["graph", "--path", "Proj", "--platform", "macos", "--verbose"])
        #expect(configured.version().command().arguments == ["version", "--verbose"])
        #expect(configured.custom(["cache"]).command().arguments == ["cache", "--verbose"])
        #expect(configured.command().arguments == ["--verbose"])
    }

    @Test("Options persist across subcommands, in either call order")
    func optionsPersist() {
        #expect(Self.tuist().install().path("Proj").command().arguments == ["install", "--path", "Proj"])
        #expect(Self.tuist().path("Proj").install().generate().command().arguments == ["generate", "--path", "Proj"])
        #expect(Self.tuist().runApp("App").quiet().command().arguments == ["run", "--quiet", "App"])
    }

    @Test("Setters are idempotent: a second call replaces the first")
    func settersTwice() {
        let arguments = Self.tuist()
            .path("one")
            .path("two")
            .configuration("Debug")
            .configuration("Release")
            .platform(.iOS)
            .platform(.tvOS)
            .device("A")
            .device("B")
            .os("17.0")
            .os("18.0")
            .verbose()
            .verbose()
            .quiet()
            .quiet()
            .test()
            .command()
            .arguments
        #expect(
            arguments == [
                "test", "--path", "two", "--configuration", "Release", "--platform", "tvos", "--device", "B", "--os", "18.0",
                "--verbose",
                "--quiet",
            ])
        let cleared = Self.tuist()
            .path("a").path(nil)
            .configuration("a").configuration(nil)
            .platform(.iOS).platform(nil)
            .device("a").device(nil)
            .os("a").os(nil)
            .verbose().verbose(false)
            .quiet().quiet(false)
        #expect(cleared.test().command().arguments == ["test"])
    }

    @Test("A scheme or focus target named like a sibling subcommand stays a positional of run")
    func runSubcommands() {
        #expect(Self.tuist().test(scheme: "list").command().arguments == ["test", "run", "list"])
        #expect(Self.tuist().build(scheme: "xcode").command().arguments == ["build", "run", "xcode"])
        #expect(Self.tuist().generate(focusTargets: ["show"]).command().arguments == ["generate", "run", "show"])
    }

    @Test("Without a scheme or focus target, run is left to the group's default subcommand")
    func defaultSubcommand() {
        #expect(Self.tuist().path("Proj").generate(open: false).command().arguments == ["generate", "--no-open", "--path", "Proj"])
        #expect(Self.tuist().build(clean: true).command().arguments == ["build", "--clean"])
        #expect(Self.tuist().test(testPlan: "CI").command().arguments == ["test", "--test-plan", "CI"])
        #expect(Self.tuist().generate(focusTargets: []).command().arguments == ["generate"])
    }

    @Test("runApp renders trailing arguments before the runnable, so they reach tuist run and not the app")
    func runAppTrailingArguments() {
        #expect(
            Self.tuist().runApp("ExampleApp", arguments: ["--launch-flag"]).trailingArguments(["--future-flag"]).command().arguments == [
                "run", "--future-flag", "ExampleApp", "--", "--launch-flag",
            ])
        #expect(
            Self.tuist().path("Proj").runApp("ExampleApp").trailingArguments(["--a"]).trailingArguments(["--b"]).command().arguments == [
                "run", "--path", "Proj", "--b", "ExampleApp",
            ])
    }

    @Test("A new subcommand drops the previous positionals, pass-through, and trailing arguments")
    func operationsReplace() {
        #expect(Self.tuist().build(scheme: "ExampleApp").version().command().arguments == ["version"])
        #expect(Self.tuist().generate(focusTargets: ["App"]).trailingArguments(["--raw"]).install().command().arguments == ["install"])
        #expect(Self.tuist().custom(["cache", "warm"]).clean().command().arguments == ["clean"])
        #expect(Self.tuist().test(xcodebuildArguments: ["-quiet"]).generate().command().arguments == ["generate"])
        #expect(Self.tuist().runApp("App", arguments: ["--flag"]).dump().command().arguments == ["dump"])
    }

    @Test("Trailing arguments come after the positionals and before the pass-through separator")
    func trailingArguments() {
        let arguments = Self.tuist()
            .path("Proj")
            .test(scheme: "ExampleApp", xcodebuildArguments: ["-destination", "platform=macOS"])
            .trailingArguments(["--first"])
            .trailingArguments(["--skip-ui-tests", "two words", "-dash"])
            .command()
            .arguments
        #expect(
            arguments == [
                "test", "run", "ExampleApp", "--path", "Proj", "--skip-ui-tests", "two words", "-dash", "--", "-destination",
                "platform=macOS",
            ])
        #expect(Self.tuist().version().trailingArguments([]).command().arguments == ["version"])
        #expect(
            Self.tuist().generate(focusTargets: ["App"]).trailingArguments(["--extra"]).command().arguments == [
                "generate", "run", "App", "--extra",
            ])
    }

    @Test("Value sets match the names tuist accepts")
    func rawValues() {
        #expect(TuistPlatform.allCases.map(\.rawValue) == ["ios", "macos", "tvos", "watchos", "visionos"])
        #expect(TuistGraphFormat.allCases.map(\.rawValue) == ["dot", "json", "png", "svg"])
        #expect(TuistGraphLayoutAlgorithm.allCases.map(\.rawValue) == ["dot", "neato", "twopi", "circo", "fdp", "sfdp", "patchwork"])
        #expect(TuistManifest.allCases.map(\.rawValue) == ["project", "workspace", "config", "template", "plugin", "package"])
        #expect(TuistCacheDestination.allCases.map(\.rawValue) == ["all", "simulator", "device"])
        #expect([TuistCacheProfile.onlyExternal, .allPossible, .sourcesOnly].map(\.rawValue) == ["only-external", "all-possible", "none"])
        #expect(TuistShardGranularity.allCases.map(\.rawValue) == ["module", "suite"])
        #expect(TuistTestProcessingMode.allCases.map(\.rawValue) == ["local", "remote", "off"])
        #expect(TuistStressNewTestsMode.allCases.map(\.rawValue) == ["report", "enforce"])
        #expect(TuistInitBuildSystem.allCases.map(\.rawValue) == ["xcode", "generated-xcode", "gradle", "bazel"])
        #expect(TuistPluginConfiguration.allCases.map(\.rawValue) == ["debug", "release"])
        #expect(TuistDependencyInspection.allCases.map(\.rawValue) == ["implicit", "redundant"])
        #expect(TuistDependencyInspectionOutput.allCases.map(\.rawValue) == ["text", "summary", "json"])
        #expect(TuistSetupComponent.allCases.map(\.rawValue) == ["cache", "insights"])
        #expect(TuistTestKind.allCases.map(\.arguments) == [["--skip-unit-tests"], ["--skip-ui-tests"]])
        let categories: [TuistCleanCategory] = [
            .plugins, .generatedAutomationProjects, .projectDescriptionHelpers, .manifests, .editProjects, .runs, .binaries,
            .selectiveTests, .generationMetadata, .cargo, .dependencies,
        ]
        #expect(
            categories.map(\.rawValue) == [
                "plugins", "generatedAutomationProjects", "projectDescriptionHelpers", "manifests", "editProjects", "runs", "binaries",
                "selectiveTests", "generationMetadata", "cargo", "dependencies",
            ])
        #expect(Set([TuistCleanCategory.runs, TuistCleanCategory("runs"), .binaries]).count == 2)
        #expect(Set([TuistCacheProfile.sourcesOnly, TuistCacheProfile("none"), .allPossible]).count == 2)
    }
}

@Suite("Tuist test options")
struct TuistTestOptionsTests {
    private static func tuist() -> Tuist {
        Tuist(context: ShellContext(environment: [:]), executablePath: "tuist")
    }

    @Test("Default options add nothing")
    func defaults() {
        #expect(TuistTestOptions().arguments.isEmpty)
        #expect(TuistShardPlan().arguments.isEmpty)
        #expect(TuistShard().arguments.isEmpty)
        #expect(Self.tuist().test(options: TuistTestOptions()).command().arguments == ["test"])
    }

    @Test("Every test option renders its flag, and each identifier and configuration gets its own flag")
    func everyOption() {
        let options = TuistTestOptions(
            clean: true,
            generateOnly: true,
            skip: .uiTests,
            testTargets: ["ExampleTests/LoginTests", "tag:smoke"],
            skipTestTargets: ["ExampleTests/SlowTests/testUpload"],
            filterConfigurations: ["English", "German"],
            skipConfigurations: ["Arabic"],
            binaryCache: false,
            selectiveTesting: false,
            destination: .simulator,
            rosetta: true,
            resultBundlePath: "build/Example Tests.xcresult",
            coverageOutputPath: "build/coverage",
            runReportPath: "build/report.json",
            noUpload: true,
            skipQuarantine: true,
            inspectMode: .local,
            snapshots: false,
            snapshotSet: "ios-iphone",
            stressNewTests: .enforce
        )
        #expect(
            options.arguments == [
                "--clean", "--generate-only", "--skip-ui-tests", "--test-targets", "ExampleTests/LoginTests", "--test-targets", "tag:smoke",
                "--skip-test-targets", "ExampleTests/SlowTests/testUpload", "--filter-configurations", "English", "--filter-configurations",
                "German", "--skip-configurations", "Arabic", "--no-binary-cache", "--no-selective-testing", "--destination", "simulator",
                "--rosetta", "--result-bundle-path", "build/Example Tests.xcresult", "--coverage-output-path", "build/coverage",
                "--run-report-path", "build/report.json", "--no-upload", "--skip-quarantine", "--inspect-mode", "local", "--no-snapshots",
                "--snapshot-set", "ios-iphone", "--stress-new-tests", "enforce",
            ])
        #expect(
            TuistTestOptions(skip: .unitTests, binaryCache: true, selectiveTesting: true, snapshots: true).arguments == [
                "--skip-unit-tests", "--binary-cache", "--selective-testing", "--snapshots",
            ])
    }

    @Test("A build-only phase carries the shard plan and a without-building phase carries the shard")
    func phases() {
        #expect(TuistTestPhase.buildOnly().arguments == ["--build-only"])
        #expect(TuistTestPhase.withoutBuilding().arguments == ["--without-building"])
        let plan = TuistShardPlan(
            min: 2,
            max: 8,
            total: 4,
            maxDuration: 300_000,
            granularity: .suite,
            reference: "run-42",
            skipUpload: true,
            archivePath: "build/shards.zip"
        )
        #expect(
            TuistTestPhase.buildOnly(sharding: plan).arguments == [
                "--build-only", "--shard-min", "2", "--shard-max", "8", "--shard-total", "4", "--shard-max-duration", "300000",
                "--shard-granularity", "suite", "--shard-reference", "run-42", "--shard-skip-upload", "--shard-archive-path",
                "build/shards.zip",
            ])
        let shard = TuistShard(index: 0, reference: "run-42", planID: "plan-1", archivePath: "build/shards.zip")
        #expect(
            TuistTestPhase.withoutBuilding(shard: shard).arguments == [
                "--without-building", "--shard-index", "0", "--shard-reference", "run-42", "--shard-plan-id", "plan-1",
                "--shard-archive-path", "build/shards.zip",
            ])
    }

    @Test("Test options render after the scheme and test plan, before the configured options and pass-through")
    func placement() {
        let arguments = Self.tuist()
            .path("Proj")
            .device("iPhone 16")
            .test(
                scheme: "ExampleApp",
                testPlan: "CI",
                options: TuistTestOptions(phase: .withoutBuilding(shard: TuistShard(index: 1)), testTargets: ["ExampleTests"]),
                xcodebuildArguments: ["-parallel-testing-enabled", "YES"]
            )
            .command()
            .arguments
        #expect(
            arguments == [
                "test", "run", "ExampleApp", "--test-plan", "CI", "--without-building", "--shard-index", "1", "--test-targets",
                "ExampleTests",
                "--path", "Proj", "--device", "iPhone 16", "--", "-parallel-testing-enabled", "YES",
            ])
    }

    @Test("Empty test identifiers and configurations add nothing")
    func emptyArrays() {
        let options = TuistTestOptions(testTargets: [], skipTestTargets: [], filterConfigurations: [], skipConfigurations: [])
        #expect(options.arguments.isEmpty)
    }
}

@Suite("Tuist xcodebuild and insights")
struct TuistInsightsTests {
    private static func tuist() -> Tuist {
        Tuist(context: ShellContext(environment: [:]), executablePath: "tuist")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.xcodebuildBuild(xcodebuildArguments: []) }, ["xcodebuild", "build"]),
            (
                { @Sendable in $0.xcodebuildBuild(xcodebuildArguments: ["-scheme", "ExampleApp"], runReportPath: "build/report.json") },
                ["xcodebuild", "build", "--run-report-path", "build/report.json", "-scheme", "ExampleApp"]
            ),
            (
                { @Sendable in $0.xcodebuildBuildForTesting(xcodebuildArguments: ["-scheme", "ExampleApp"]) },
                ["xcodebuild", "build-for-testing", "-scheme", "ExampleApp"]
            ),
            (
                {
                    @Sendable in
                    $0.xcodebuildBuildForTesting(
                        xcodebuildArguments: ["-scheme", "ExampleApp"],
                        selectiveTesting: false,
                        sharding: TuistShardPlan(total: 3, granularity: .module)
                    )
                },
                [
                    "xcodebuild", "build-for-testing", "--no-selective-testing", "--shard-total", "3", "--shard-granularity", "module",
                    "-scheme", "ExampleApp",
                ]
            ),
            (
                { @Sendable in $0.xcodebuildBuildForTesting(xcodebuildArguments: ["-scheme", "ExampleApp"], selectiveTesting: true) },
                ["xcodebuild", "build-for-testing", "--selective-testing", "-scheme", "ExampleApp"]
            ),
            (
                { @Sendable in $0.xcodebuildTest(xcodebuildArguments: ["-scheme", "ExampleApp"]) },
                ["xcodebuild", "test", "-scheme", "ExampleApp"]
            ),
            (
                { @Sendable in $0.xcodebuildTest(xcodebuildArguments: [], selectiveTesting: false) },
                ["xcodebuild", "test", "--no-selective-testing"]
            ),
            (
                {
                    @Sendable in
                    $0.xcodebuildTest(
                        xcodebuildArguments: ["-scheme", "ExampleApp"],
                        selectiveTesting: true,
                        skipQuarantine: true,
                        shard: TuistShard(index: 2, planID: "plan-1"),
                        inspectMode: .remote,
                        snapshots: true,
                        snapshotSet: "ios-ipad",
                        stressNewTests: .report,
                        runReportPath: "report.json"
                    )
                },
                [
                    "xcodebuild", "test", "--selective-testing", "--skip-quarantine", "--shard-index", "2", "--shard-plan-id", "plan-1",
                    "--inspect-mode",
                    "remote",
                    "--snapshots", "--snapshot-set", "ios-ipad", "--stress-new-tests", "report", "--run-report-path", "report.json",
                    "-scheme",
                    "ExampleApp",
                ]
            ),
            (
                {
                    @Sendable in
                    $0.xcodebuildTestWithoutBuilding(
                        xcodebuildArguments: ["-xctestrun", "Example.xctestrun"],
                        skipQuarantine: true,
                        shard: TuistShard(archivePath: "shards.zip"),
                        inspectMode: .off,
                        snapshots: false,
                        snapshotSet: "set"
                    )
                },
                [
                    "xcodebuild", "test-without-building", "--skip-quarantine", "--shard-archive-path", "shards.zip", "--inspect-mode",
                    "off",
                    "--no-snapshots", "--snapshot-set", "set", "-xctestrun", "Example.xctestrun",
                ]
            ),
            (
                { @Sendable in
                    $0.xcodebuildArchive(xcodebuildArguments: ["-scheme", "ExampleApp", "-archivePath", "build/Example App.xcarchive"])
                },
                ["xcodebuild", "archive", "-scheme", "ExampleApp", "-archivePath", "build/Example App.xcarchive"]
            ),
            ({ @Sendable in $0.inspectBuild() }, ["inspect", "build"]),
            ({ @Sendable in $0.inspectBuild(derivedDataPath: "DerivedData") }, ["inspect", "build", "--derived-data-path", "DerivedData"]),
            ({ @Sendable in $0.inspectTest() }, ["inspect", "test"]),
            (
                { @Sendable in $0.inspectTest("build/Example.xcresult", derivedDataPath: "DerivedData", mode: .local) },
                ["inspect", "test", "--derived-data-path", "DerivedData", "--mode", "local", "build/Example.xcresult"]
            ),
            ({ @Sendable in $0.inspectBundle("ExampleApp.ipa") }, ["inspect", "bundle", "ExampleApp.ipa"]),
            (
                {
                    @Sendable in
                    $0.inspectBundle(
                        "ExampleApp", platforms: [.iOS, .visionOS], derivedDataPath: "DerivedData", tags: ["nightly", "rc"], json: true)
                },
                [
                    "inspect", "bundle", "ExampleApp", "--platforms", "ios", "--platforms", "visionos", "--derived-data-path",
                    "DerivedData",
                    "--json", "--tags", "nightly", "--tags", "rc",
                ]
            ),
            ({ @Sendable in $0.inspectDependencies() }, ["inspect", "dependencies"]),
            (
                { @Sendable in $0.inspectDependencies(only: [.implicit, .redundant], output: .json) },
                ["inspect", "dependencies", "--only", "implicit", "--only", "redundant", "--output", "json"]
            ),
            ({ @Sendable in $0.share() }, ["share"]),
            (
                {
                    @Sendable in
                    $0.share(
                        ["ExampleApp"],
                        platforms: [.iOS],
                        derivedDataPath: "DerivedData",
                        executable: "bin/example",
                        icon: "icon.png",
                        track: "beta",
                        releaseNotes: "Fixes the login screen",
                        json: true
                    )
                },
                [
                    "share", "--platforms", "ios", "--derived-data-path", "DerivedData", "--executable", "bin/example", "--icon",
                    "icon.png",
                    "--track", "beta", "--release-notes", "Fixes the login screen", "--json", "ExampleApp",
                ]
            ),
        ] as [(@Sendable (Tuist) -> Tuist, [String])]
    )
    func operations(build: @Sendable (Tuist) -> Tuist, expected: [String]) {
        #expect(build(Self.tuist()).command().arguments == expected)
    }

    @Test("The xcodebuild subcommands take no configured options but the global flags, which render before xcodebuild's arguments")
    func xcodebuildOptions() {
        let configured = Self.tuist().path("Proj").configuration("Debug").platform(.iOS).device("iPhone 16").os("18.0").verbose()
        #expect(
            configured.xcodebuildBuild(xcodebuildArguments: ["-scheme", "ExampleApp"]).trailingArguments(["-quiet"]).command().arguments
                == [
                    "xcodebuild", "build", "--verbose", "-scheme", "ExampleApp", "-quiet",
                ])
        #expect(configured.xcodebuildArchive(xcodebuildArguments: []).command().arguments == ["xcodebuild", "archive", "--verbose"])
    }

    @Test("Inspect and share take only the configured options they accept")
    func configuredOptions() {
        let configured = Self.tuist().path("Proj").configuration("Release").platform(.iOS).device("iPhone 16")
        #expect(configured.inspectBuild().command().arguments == ["inspect", "build", "--path", "Proj"])
        #expect(configured.inspectTest().command().arguments == ["inspect", "test", "--path", "Proj"])
        #expect(configured.inspectDependencies().command().arguments == ["inspect", "dependencies", "--path", "Proj"])
        #expect(
            configured.inspectBundle("ExampleApp", tags: ["rc"]).command().arguments == [
                "inspect", "bundle", "ExampleApp", "--tags", "rc", "--path", "Proj", "--configuration", "Release",
            ])
        #expect(configured.share().command().arguments == ["share", "--path", "Proj", "--configuration", "Release"])
    }
}

@Suite("Tuist project and cache commands")
struct TuistProjectCommandTests {
    private static func tuist() -> Tuist {
        Tuist(context: ShellContext(environment: [:]), executablePath: "tuist")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.cacheWarm() }, ["cache", "warm"]),
            (
                {
                    @Sendable in
                    $0.cacheWarm(
                        targets: ["ExampleKit"], cacheProfile: .allPossible, destination: .device, upload: false, generateOnly: true)
                },
                [
                    "cache", "warm", "--cache-profile", "all-possible", "--destination", "device", "--no-upload", "--generate-only",
                    "ExampleKit",
                ]
            ),
            ({ @Sendable in $0.cacheWarm(upload: true) }, ["cache", "warm", "--upload"]),
            ({ @Sendable in $0.hashCache() }, ["hash", "cache"]),
            ({ @Sendable in $0.hashCache(destination: .all) }, ["hash", "cache", "--destination", "all"]),
            ({ @Sendable in $0.hashSelectiveTesting() }, ["hash", "selective-testing"]),
            ({ @Sendable in $0.setup() }, ["setup"]),
            ({ @Sendable in $0.setup(.cache) }, ["setup", "cache"]),
            ({ @Sendable in $0.setup(.insights) }, ["setup", "insights"]),
            ({ @Sendable in $0.teardown(.cache) }, ["teardown", "cache"]),
            ({ @Sendable in $0.teardown(.insights) }, ["teardown", "insights"]),
            ({ @Sendable in $0.registrySetup() }, ["registry", "setup"]),
            ({ @Sendable in $0.initialize() }, ["init"]),
            (
                {
                    @Sendable in
                    $0.initialize(buildSystem: .generatedXcode, name: "ExampleApp", platform: .iOS, server: false, account: "example-org")
                },
                [
                    "init", "--build-system", "generated-xcode", "--name", "ExampleApp", "--platform", "ios", "--no-server", "--account",
                    "example-org",
                ]
            ),
            ({ @Sendable in $0.initialize(server: true) }, ["init", "--server"]),
            ({ @Sendable in $0.scaffold("feature") }, ["scaffold", "feature"]),
            (
                { @Sendable in $0.scaffold("feature", attributes: ["platform": "ios", "name": "Example Feature"], json: true) },
                ["scaffold", "feature", "--name", "Example Feature", "--platform", "ios", "--json"]
            ),
            ({ @Sendable in $0.scaffoldList() }, ["scaffold", "list"]),
            ({ @Sendable in $0.scaffoldList(json: true) }, ["scaffold", "list", "--json"]),
            (
                { @Sendable in $0.migrationCheckEmptySettings(xcodeprojPath: "Example App.xcodeproj") },
                ["migration", "check-empty-settings", "--xcodeproj-path", "Example App.xcodeproj"]
            ),
            (
                { @Sendable in $0.migrationCheckEmptySettings(xcodeprojPath: "Example.xcodeproj", target: "ExampleApp") },
                ["migration", "check-empty-settings", "--xcodeproj-path", "Example.xcodeproj", "--target", "ExampleApp"]
            ),
            (
                { @Sendable in $0.migrationSettingsToXCConfig(xcodeprojPath: "Example.xcodeproj", xcconfigPath: "Configs/Example.xcconfig")
                },
                [
                    "migration", "settings-to-xcconfig", "--xcodeproj-path", "Example.xcodeproj", "--xcconfig-path",
                    "Configs/Example.xcconfig",
                ]
            ),
            (
                {
                    @Sendable in
                    $0.migrationSettingsToXCConfig(xcodeprojPath: "Example.xcodeproj", xcconfigPath: "App.xcconfig", target: "ExampleApp")
                },
                [
                    "migration", "settings-to-xcconfig", "--xcodeproj-path", "Example.xcodeproj", "--xcconfig-path", "App.xcconfig",
                    "--target",
                    "ExampleApp",
                ]
            ),
            (
                { @Sendable in $0.migrationListTargets(xcodeprojPath: "Example.xcodeproj") },
                ["migration", "list-targets", "--xcodeproj-path", "Example.xcodeproj"]
            ),
            ({ @Sendable in $0.pluginArchive() }, ["plugin", "archive"]),
            ({ @Sendable in $0.pluginBuild() }, ["plugin", "build"]),
            (
                { @Sendable in $0.pluginBuild(configuration: .release, targets: ["A", "B"], products: ["C"]) },
                ["plugin", "build", "--configuration", "release", "--targets", "A", "--targets", "B", "--products", "C"]
            ),
            ({ @Sendable in $0.pluginRun("lint") }, ["plugin", "run", "lint"]),
            (
                { @Sendable in
                    $0.pluginRun("lint", arguments: ["--fix", "two words"], configuration: .debug, buildTests: true, skipBuild: true)
                },
                ["plugin", "run", "--configuration", "debug", "--build-tests", "--skip-build", "lint", "--", "--fix", "two words"]
            ),
            ({ @Sendable in $0.pluginTest() }, ["plugin", "test"]),
            (
                { @Sendable in $0.pluginTest(configuration: .release, testProducts: ["ExamplePluginTests"]) },
                ["plugin", "test", "--configuration", "release", "--test-products", "ExamplePluginTests"]
            ),
        ] as [(@Sendable (Tuist) -> Tuist, [String])]
    )
    func operations(build: @Sendable (Tuist) -> Tuist, expected: [String]) {
        #expect(build(Self.tuist()).command().arguments == expected)
    }

    @Test("Each project and cache subcommand takes only the configured options it accepts")
    func configuredOptions() {
        let configured = Self.tuist().path("Proj").configuration("Debug").platform(.iOS).device("iPhone 16").os("18.0")
        #expect(
            configured.cacheWarm(targets: ["ExampleKit"]).command().arguments == [
                "cache", "warm", "--path", "Proj", "--configuration", "Debug", "ExampleKit",
            ])
        #expect(configured.hashCache().command().arguments == ["hash", "cache", "--path", "Proj", "--configuration", "Debug"])
        #expect(configured.hashSelectiveTesting().command().arguments == ["hash", "selective-testing", "--path", "Proj"])
        #expect(configured.setup().command().arguments == ["setup"])
        #expect(configured.setup(.cache).command().arguments == ["setup", "cache", "--path", "Proj"])
        #expect(configured.setup(.insights).command().arguments == ["setup", "insights"])
        #expect(configured.teardown(.cache).command().arguments == ["teardown", "cache", "--path", "Proj"])
        #expect(configured.teardown(.insights).command().arguments == ["teardown", "insights"])
        #expect(configured.registrySetup().command().arguments == ["registry", "setup", "--path", "Proj"])
        #expect(configured.initialize().command().arguments == ["init", "--path", "Proj"])
        #expect(configured.scaffoldList().command().arguments == ["scaffold", "list", "--path", "Proj"])
        #expect(
            configured.migrationListTargets(xcodeprojPath: "Example.xcodeproj").command().arguments == [
                "migration", "list-targets", "--xcodeproj-path", "Example.xcodeproj",
            ])
        #expect(configured.pluginArchive().command().arguments == ["plugin", "archive", "--path", "Proj"])
        #expect(configured.pluginBuild().command().arguments == ["plugin", "build", "--path", "Proj"])
        #expect(configured.pluginTest().command().arguments == ["plugin", "test", "--path", "Proj"])
        #expect(configured.pluginRun("lint").command().arguments == ["plugin", "run", "--path", "Proj", "lint"])
    }

    @Test("Scaffold renders the template first, then the path, the attributes, and --json last")
    func scaffoldPlacement() {
        let arguments = Self.tuist()
            .path("Features")
            .verbose()
            .scaffold("feature", attributes: ["name": "Login"], json: true)
            .command()
            .arguments
        #expect(arguments == ["scaffold", "feature", "--path", "Features", "--verbose", "--name", "Login", "--json"])
        #expect(Self.tuist().scaffold("feature", attributes: [:]).command().arguments == ["scaffold", "feature"])
    }
}
