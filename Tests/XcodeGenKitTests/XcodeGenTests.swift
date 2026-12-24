import Foundation
import SwiftyShell
import Synchronization
import Testing

@testable import XcodeGenKit

@Suite("XcodeGen")
struct XcodeGenTests {
    private static func xcodegen() -> XcodeGen {
        XcodeGen(context: ShellContext(environment: [:]), executablePath: "xcodegen")
    }

    @Test("Defaults to the xcodegen executable with no arguments, and honours the executable path")
    func defaults() {
        let command = XcodeGen(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "xcodegen")
        #expect(command.arguments.isEmpty)
        let custom = XcodeGen(context: ShellContext(environment: [:]), executablePath: "/opt/bin/xcodegen").generate().command()
        #expect(custom.executableName == "/opt/bin/xcodegen")
        #expect(custom.arguments == ["generate"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.generate() }, ["generate"]),
            (
                { @Sendable in $0.generate(project: "./ExampleApp", useCache: true, cachePath: "/tmp/cache", onlyPlists: true) },
                ["generate", "--project=./ExampleApp", "--use-cache", "--cache-path=/tmp/cache", "--only-plists"]
            ),
            ({ @Sendable in $0.dump() }, ["dump"]),
            ({ @Sendable in $0.dump(type: .parsedJSON, file: "out.json") }, ["dump", "--type", "parsed-json", "--file=out.json"]),
            ({ @Sendable in $0.dump(file: "-odd.yml") }, ["dump", "--file=-odd.yml"]),
            ({ @Sendable in $0.cache() }, ["cache"]),
            ({ @Sendable in $0.cache(cachePath: "/tmp/cache") }, ["cache", "--cache-path=/tmp/cache"]),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help("generate") }, ["help", "generate"]),
            ({ @Sendable in $0.custom(["help", "dump"]) }, ["help", "dump"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (XcodeGen) -> XcodeGen, [String])]
    )
    func operations(build: @Sendable (XcodeGen) -> XcodeGen, expected: [String]) {
        #expect(build(Self.xcodegen()).command().arguments == expected)
    }

    @Test("Spec options render after the subcommand and before its own options, each value as --name=value")
    func specOptions() {
        let arguments = Self.xcodegen()
            .spec("a.yml,b.yml")
            .projectRoot("/work/Example App")
            .quiet()
            .noEnv()
            .generate(project: "-odd", useCache: true)
            .command()
            .arguments
        #expect(
            arguments == [
                "generate", "--spec=a.yml,b.yml", "--project-root=/work/Example App", "--quiet", "--no-env",
                "--project=-odd", "--use-cache",
            ])
    }

    @Test("Spec options persist across subcommands, in either call order")
    func optionsPersist() {
        let configured = Self.xcodegen().spec("project.yml").quiet()
        #expect(configured.generate().command().arguments == ["generate", "--spec=project.yml", "--quiet"])
        #expect(
            configured.generate().dump(type: .json).command().arguments == ["dump", "--spec=project.yml", "--quiet", "--type", "json"])
        #expect(Self.xcodegen().cache().spec("project.yml").quiet().command().arguments == ["cache", "--spec=project.yml", "--quiet"])
        #expect(configured.custom(["generate"]).command().arguments == ["generate", "--spec=project.yml", "--quiet"])
        #expect(configured.command().arguments == ["--spec=project.yml", "--quiet"])
    }

    @Test("Spec options never reach version or help")
    func versionTakesNoOptions() {
        let configured = Self.xcodegen().spec("project.yml").projectRoot("/work").quiet().noEnv()
        #expect(configured.version().command().arguments == ["version"])
        #expect(configured.help("dump").command().arguments == ["help", "dump"])
        #expect(configured.help().trailingArguments(["--help"]).command().arguments == ["help", "--help"])
        #expect(
            configured.version().generate().command().arguments == [
                "generate", "--spec=project.yml", "--project-root=/work", "--quiet", "--no-env",
            ])
    }

    @Test("Setters are idempotent: a second call replaces the first")
    func settersTwice() {
        let arguments = Self.xcodegen()
            .spec("first.yml")
            .spec("second.yml")
            .projectRoot("/one")
            .projectRoot("/two")
            .quiet()
            .quiet()
            .noEnv()
            .noEnv()
            .generate()
            .command()
            .arguments
        #expect(arguments == ["generate", "--spec=second.yml", "--project-root=/two", "--quiet", "--no-env"])
        let cleared = Self.xcodegen().spec("a.yml").spec(nil).projectRoot("/a").projectRoot(nil).quiet().quiet(false).noEnv().noEnv(false)
        #expect(cleared.generate().command().arguments == ["generate"])
    }

    @Test("A new subcommand replaces the previous one with its options and trailing arguments")
    func operationsReplace() {
        #expect(Self.xcodegen().generate(project: "out", useCache: true).dump().command().arguments == ["dump"])
        #expect(Self.xcodegen().dump(type: .summary).cache().command().arguments == ["cache"])
        #expect(Self.xcodegen().custom(["help", "dump"]).generate().command().arguments == ["generate"])
        #expect(Self.xcodegen().generate().trailingArguments(["--raw"]).cache().command().arguments == ["cache"])
        #expect(Self.xcodegen().help("generate").help().command().arguments == ["help"])
    }

    @Test("Trailing arguments follow every option and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.xcodegen()
            .quiet()
            .generate(onlyPlists: true)
            .trailingArguments(["--first"])
            .trailingArguments(["--second", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["generate", "--quiet", "--only-plists", "--second", "two words", "-dash"])
        #expect(Self.xcodegen().version().trailingArguments([]).command().arguments == ["version"])
        #expect(Self.xcodegen().custom(["help"]).trailingArguments(["dump"]).command().arguments == ["help", "dump"])
    }

    @Test("Dump types match the values xcodegen accepts")
    func dumpTypes() {
        #expect(XcodeGenDumpType.allCases.map(\.rawValue) == ["yaml", "json", "parsed-yaml", "parsed-json", "summary", "swift-dump"])
        #expect(Set([XcodeGenDumpType.yaml, .yaml, .json]).count == 2)
    }

    @Test("XcodeGen runs and returns output via mock executor")
    func runsViaMockExecutor() async throws {
        let captured = Mutex<[[String]]>([])
        let executor = MockExecutor { command, _ in
            captured.withLock { $0.append([command.executableName] + command.arguments) }
            return ShellOutput(stdout: "Generated project\n", stderr: "", exitCode: 0)
        }
        let context = ShellContext(executor: executor, environment: [:])
        let output = try await XcodeGen(context: context)
            .spec("project.yml")
            .generate()
            .run()

        #expect(output.exitCode == 0)
        #expect(output.stdout == "Generated project\n")
        #expect(captured.withLock { $0 } == [["xcodegen", "generate", "--spec=project.yml"]])
    }
}
