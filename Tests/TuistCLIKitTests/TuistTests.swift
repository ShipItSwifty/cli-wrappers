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
            ({ @Sendable in $0.generate() }, ["generate"]),
            ({ @Sendable in $0.generate(open: false) }, ["generate", "--no-open"]),
            (
                { @Sendable in $0.generate(open: true, binaryCache: false, focusTargets: ["ExampleApp", "tag:feature"]) },
                ["generate", "--open", "--no-binary-cache", "ExampleApp", "tag:feature"]
            ),
            ({ @Sendable in $0.generate(binaryCache: true) }, ["generate", "--binary-cache"]),
            ({ @Sendable in $0.build() }, ["build"]),
            ({ @Sendable in $0.build(scheme: "ExampleApp", clean: true) }, ["build", "--clean", "ExampleApp"]),
            ({ @Sendable in $0.test() }, ["test"]),
            ({ @Sendable in $0.test(scheme: "ExampleApp", testPlan: "CI") }, ["test", "--test-plan", "CI", "ExampleApp"]),
            ({ @Sendable in $0.clean() }, ["clean"]),
            ({ @Sendable in $0.clean([.plugins, .dependencies]) }, ["clean", "plugins", "dependencies"]),
            ({ @Sendable in $0.clean([TuistCleanCategory("futureCategory")]) }, ["clean", "futureCategory"]),
            ({ @Sendable in $0.graph() }, ["graph"]),
            (
                { @Sendable in $0.graph(format: .json, open: false, outputPath: "build/graph") },
                ["graph", "--format", "json", "--no-open", "--output-path", "build/graph"]
            ),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.custom(["cache", "warm"]) }, ["cache", "warm"]),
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
            .build(scheme: "ExampleApp", clean: true)
            .command()
            .arguments
        #expect(
            arguments == [
                "build", "--clean", "--path", "Example App", "--configuration", "Debug", "--platform", "ios", "--device", "iPhone 16",
                "--os", "18.2", "--verbose", "ExampleApp",
            ])
    }

    @Test("Each option reaches only the subcommands that take it")
    func optionsPerOperation() {
        let configured = Self.tuist().path("Proj").configuration("Debug").platform(.macOS).device("Mac").os("15.0").verbose()
        #expect(configured.install().command().arguments == ["install", "--path", "Proj", "--verbose"])
        #expect(configured.clean().command().arguments == ["clean", "--path", "Proj", "--verbose"])
        #expect(
            configured.generate(focusTargets: ["App"]).command().arguments == [
                "generate", "--path", "Proj", "--configuration", "Debug", "--verbose", "App",
            ])
        #expect(
            configured.test().command().arguments == [
                "test", "--path", "Proj", "--configuration", "Debug", "--platform", "macos", "--device", "Mac", "--os", "15.0", "--verbose",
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
            .test()
            .command()
            .arguments
        #expect(
            arguments == [
                "test", "--path", "two", "--configuration", "Release", "--platform", "tvos", "--device", "B", "--os", "18.0", "--verbose",
            ])
        let cleared = Self.tuist()
            .path("a").path(nil)
            .configuration("a").configuration(nil)
            .platform(.iOS).platform(nil)
            .device("a").device(nil)
            .os("a").os(nil)
            .verbose().verbose(false)
        #expect(cleared.test().command().arguments == ["test"])
    }

    @Test("A new subcommand drops the previous positionals and trailing arguments")
    func operationsReplace() {
        #expect(Self.tuist().build(scheme: "ExampleApp").version().command().arguments == ["version"])
        #expect(Self.tuist().generate(focusTargets: ["App"]).trailingArguments(["--raw"]).install().command().arguments == ["install"])
        #expect(Self.tuist().custom(["cache", "warm"]).clean().command().arguments == ["clean"])
    }

    @Test("Trailing arguments come last and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.tuist()
            .path("Proj")
            .test(scheme: "ExampleApp")
            .trailingArguments(["--first"])
            .trailingArguments(["--skip-ui-tests", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["test", "--path", "Proj", "ExampleApp", "--skip-ui-tests", "two words", "-dash"])
        #expect(Self.tuist().version().trailingArguments([]).command().arguments == ["version"])
    }

    @Test("Value sets match the names tuist accepts")
    func rawValues() {
        #expect(TuistPlatform.allCases.map(\.rawValue) == ["ios", "macos", "tvos", "watchos", "visionos"])
        #expect(TuistGraphFormat.allCases.map(\.rawValue) == ["dot", "json", "png", "svg"])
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
    }
}
