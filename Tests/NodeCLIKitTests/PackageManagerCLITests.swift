import NodeCLIKit
import SwiftyShell
import Testing

@Suite("PackageManagerCLI argv")
struct PackageManagerCLITests {
    private static func cli(_ manager: NodePackageManager) -> PackageManagerCLI {
        PackageManagerCLI(context: ShellContext(environment: [:]), manager: manager)
    }

    @Test("The manager is the executable, and an override replaces it")
    func executable() {
        #expect(NodePackageManager.allCases.map { Self.cli($0).command().executableName } == ["npm", "yarn", "pnpm", "bun"])
        #expect(Self.cli(.pnpm).executable("/opt/pnpm").command().executableOverride == "/opt/pnpm")
    }

    @Test(
        "install renders each manager's frozen form",
        arguments: [
            (.npm, ["install"], ["ci"]),
            (.yarn, ["install"], ["install", "--frozen-lockfile"]),
            (.pnpm, ["install"], ["install", "--frozen-lockfile"]),
            (.bun, ["install"], ["install", "--frozen-lockfile"]),
        ] as [(NodePackageManager, [String], [String])]
    )
    func install(manager: NodePackageManager, plain: [String], frozen: [String]) {
        #expect(Self.cli(manager).install().command().arguments == plain)
        #expect(Self.cli(manager).install(frozenLockfile: true).command().arguments == frozen)
    }

    @Test("Only npm gets a separator before the script's arguments", arguments: NodePackageManager.allCases)
    func runScript(manager: NodePackageManager) {
        let separator = manager == .npm ? ["--"] : []
        let arguments = ["--json", "a b", "-t"]
        #expect(Self.cli(manager).runScript("test").command().arguments == ["run", "test"])
        #expect(Self.cli(manager).runScript("test", arguments: []).command().arguments == ["run", "test"])
        #expect(
            Self.cli(manager).runScript("test", arguments: arguments).command().arguments == ["run", "test"] + separator + arguments)
    }

    @Test("Escape hatches, and a new operation replaces the previous one")
    func operations() {
        let npm = Self.cli(.npm)
        #expect(npm.version().command().arguments == ["--version"])
        #expect(npm.custom(["audit"]).trailingArguments(["--json"]).command().arguments == ["audit", "--json"])
        #expect(
            npm.runScript("test", arguments: ["-x"]).trailingArguments(["-y"]).command().arguments == ["run", "test", "--", "-x", "-y"])
        #expect(npm.runScript("test", arguments: ["-x"]).trailingArguments(["-y"]).install().command().arguments == ["install"])
        #expect(npm.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["-b"])
    }

    @Test("Jest options render every flag, values as --name=value")
    func jest() {
        let options: [JestOption] = [
            .json, .outputFile("build/jest results.json"), .testNamePattern("-dash name"), .runTestsByPath(["a.test.js", "b c.test.js"]),
            JestOption("--maxWorkers", "2"),
        ]
        #expect(
            options.flatMap(\.arguments) == [
                "--json", "--outputFile=build/jest results.json", "--testNamePattern=-dash name", "--runTestsByPath", "a.test.js",
                "b c.test.js", "--maxWorkers", "2",
            ])
        #expect(JestOption.runTestsByPath([]).arguments.isEmpty)
    }
}
