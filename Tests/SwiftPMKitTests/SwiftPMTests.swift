import SwiftyShell
import Testing

@testable import SwiftPMKit

@Suite("SwiftPM")
struct SwiftPMTests {
    private static func swift() -> SwiftPM {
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
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.build() }, ["build"]),
            ({ @Sendable in $0.build(product: "example-cli", buildTests: true) }, ["build", "--product", "example-cli", "--build-tests"]),
            ({ @Sendable in $0.test() }, ["test"]),
            ({ @Sendable in $0.test(parallel: false) }, ["test", "--no-parallel"]),
            (
                { @Sendable in
                    $0.test(
                        parallel: true, numWorkers: 1, eventStreamOutputPath: "events.jsonl", xunitOutput: "xctest.xml",
                        attachmentsPath: "attachments dir", enableCodeCoverage: true, skipBuild: true,
                        filter: ["Suite/test", "Other"], skip: ["Integration"])
                },
                [
                    "test", "--parallel", "--num-workers", "1", "--event-stream-output-path", "events.jsonl", "--xunit-output",
                    "xctest.xml", "--attachments-path", "attachments dir", "--enable-code-coverage", "--skip-build", "--filter",
                    "Suite/test", "--filter", "Other", "--skip", "Integration",
                ]
            ),
            ({ @Sendable in $0.codeCoveragePath() }, ["test", "--show-codecov-path"]),
            ({ @Sendable in $0.formatLint(paths: []) }, ["format", "lint"]),
            (
                { @Sendable in $0.formatLint(paths: ["Sources", "-"], configuration: ".swift-format", recursive: true, strict: true) },
                ["format", "lint", "--configuration", ".swift-format", "--recursive", "--strict", "Sources", "-"]
            ),
            ({ @Sendable in $0.describePackage() }, ["package", "describe"]),
            ({ @Sendable in $0.describePackage(type: .json) }, ["package", "describe", "--type", "json"]),
            ({ @Sendable in $0.dumpPackage() }, ["package", "dump-package"]),
            ({ @Sendable in $0.showDependencies() }, ["package", "show-dependencies"]),
            ({ @Sendable in $0.showDependencies(format: .flatList) }, ["package", "show-dependencies", "--format", "flatlist"]),
            ({ @Sendable in $0.resolve() }, ["package", "resolve"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.custom(["package", "update"]) }, ["package", "update"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (SwiftPM) -> SwiftPM, [String])]
    )
    func operations(build: @Sendable (SwiftPM) -> SwiftPM, expected: [String]) {
        #expect(build(Self.swift()).command().arguments == expected)
    }

    @Test("Package options reach only the operations that take them")
    func optionsPerOperation() {
        let configured = Self.swift().packagePath("package path").scratchPath("scratch path").configuration(.release)
        #expect(
            configured.build(product: "cli").command().arguments == [
                "build", "--package-path", "package path", "--scratch-path", "scratch path", "--configuration", "release", "--product",
                "cli",
            ])
        #expect(
            configured.test(parallel: true).command().arguments == [
                "test", "--package-path", "package path", "--scratch-path", "scratch path", "--configuration", "release", "--parallel",
            ])
        #expect(
            configured.codeCoveragePath().command().arguments == [
                "test", "--package-path", "package path", "--scratch-path", "scratch path", "--configuration", "release",
                "--show-codecov-path",
            ])
        #expect(
            configured.describePackage(type: .json).command().arguments == [
                "package", "--package-path", "package path", "--scratch-path", "scratch path", "describe", "--type", "json",
            ])
        #expect(
            configured.resolve().command().arguments == [
                "package", "--package-path", "package path", "--scratch-path", "scratch path", "resolve",
            ])
        #expect(configured.formatLint(paths: ["Sources"]).command().arguments == ["format", "lint", "Sources"])
        #expect(configured.version().command().arguments == ["--version"])
        #expect(configured.custom(["package", "update"]).command().arguments == ["package", "update"])
        #expect(configured.command().arguments.isEmpty)
    }

    @Test("Package options persist across operations, in either call order")
    func optionsPersist() {
        #expect(Self.swift().build().packagePath("p").command().arguments == ["build", "--package-path", "p"])
        #expect(Self.swift().packagePath("p").build().resolve().command().arguments == ["package", "--package-path", "p", "resolve"])
    }

    @Test("Setters are idempotent: a second call replaces the first")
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
        #expect(arguments == ["build", "--package-path", "two", "--scratch-path", "b", "--configuration", "release"])
        let cleared = Self.swift().packagePath("p").packagePath(nil).scratchPath("s").scratchPath(nil).configuration(.release)
            .configuration(nil)
        #expect(cleared.build().command().arguments == ["build"])
    }

    @Test("A new operation drops the previous operation's arguments and trailing arguments")
    func operationsReplace() {
        #expect(Self.swift().test(filter: ["A"]).build().command().arguments == ["build"])
        #expect(
            Self.swift().formatLint(paths: ["Sources"]).trailingArguments(["--parallel"]).resolve().command().arguments == [
                "package", "resolve",
            ])
        #expect(Self.swift().custom(["package", "update"]).version().command().arguments == ["--version"])
    }

    @Test("Trailing arguments come last and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.swift()
            .packagePath("p")
            .test(skipBuild: true)
            .trailingArguments(["--first"])
            .trailingArguments(["-Xswiftc", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["test", "--package-path", "p", "--skip-build", "-Xswiftc", "two words", "-dash"])
        #expect(Self.swift().version().trailingArguments([]).command().arguments == ["--version"])
    }

    @Test("Value sets match the values swift accepts")
    func rawValues() {
        #expect(SwiftPMConfiguration.allCases.map(\.rawValue) == ["debug", "release"])
        #expect(SwiftPMDescribeType.allCases.map(\.rawValue) == ["json", "text", "mermaid"])
        #expect(SwiftPMDependencyFormat.allCases.map(\.rawValue) == ["text", "dot", "json", "flatlist"])
    }
}
