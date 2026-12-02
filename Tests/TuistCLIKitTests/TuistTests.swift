import Testing

@testable import TuistCLIKit

@Suite("Tuist")
struct TuistTests {
    @Test("Generate puts options before focus targets")
    func generate() {
        #expect(
            Tuist().generate(binaryCache: false, focusTargets: ["App"]).path("Proj").command().arguments == [
                "generate", "--no-open", "--no-binary-cache", "--path", "Proj", "App",
            ])
    }

    @Test("Build and test take a scheme positional")
    func buildAndTest() {
        #expect(Tuist().build(scheme: "App").configuration("Debug").command().arguments == ["build", "--configuration", "Debug", "App"])
        #expect(Tuist().test(scheme: "App", testPlan: "CI").command().arguments == ["test", "--test-plan", "CI", "App"])
        #expect(Tuist().install().command().arguments == ["install"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.install(update: true) }, ["install", "--update"]),
            ({ @Sendable in $0.generate(open: true, binaryCache: true) }, ["generate", "--binary-cache"]),
            ({ @Sendable in $0.generate() }, ["generate", "--no-open"]),
            ({ @Sendable in $0.build(clean: true) }, ["build", "--clean"]),
            ({ @Sendable in $0.clean(["plugins", "dependencies"]) }, ["clean", "plugins", "dependencies"]),
            ({ @Sendable in $0.graph() }, ["graph", "--format", "json", "--no-open"]),
            (
                { @Sendable in $0.graph(format: "dot", outputPath: "out") },
                ["graph", "--format", "dot", "--no-open", "--output-path", "out"]
            ),
            ({ @Sendable in $0.version() }, ["version"]),
        ] as [(@Sendable (Tuist) -> Tuist, [String])]
    )
    func operations(build: @Sendable (Tuist) -> Tuist, expected: [String]) {
        #expect(build(Tuist(context: .init(environment: [:]), executablePath: "tuist")).command().arguments == expected)
    }

    @Test("Selecting a new operation drops the previous positionals")
    func replacesPositionals() {
        #expect(Tuist().build(scheme: "App").version().command().arguments == ["version"])
    }
}
