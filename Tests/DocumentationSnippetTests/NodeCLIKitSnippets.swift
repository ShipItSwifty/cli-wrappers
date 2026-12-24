import NodeCLIKit
import SwiftyShell

/// Compiles the Swift samples in NodeCLIKit's DocC catalog and doc comments. Never called.
enum NodeCLIKitSnippets {
    /// A sample in `Sources/NodeCLIKit/NodeCLI.swift`.
    static func nodeSample1(shell: ShellContext) async throws {
        let node = try await NodeCLI(context: shell).version().run()
        _ = node
    }

    /// A sample in `Sources/NodeCLIKit/NodeCLIKit.docc/NodeCLIKit.md`.
    static func nodeCLIKitCatalogSample1(shell: ShellContext) async throws {
        let node = try await NodeCLI(context: shell).version().run()
        let npx = try await NpxCLI(context: shell).version().run()
        _ = node
        _ = npx
    }

    /// A sample in `Sources/NodeCLIKit/PackageManagerCLI.swift`.
    static func packageManagerSample1(shell: ShellContext) async throws {
        let project = PackageManagerCLI(context: shell, manager: .pnpm).workingDirectory("/work/app")
        let install = try await project.install(frozenLockfile: true).run()
        let options: [JestOption] = [.json, .outputFile("build/jest.json")]
        let tests = try await project.runScript("test", arguments: options.flatMap(\.arguments)).run()
        _ = install
        _ = tests
    }

    /// A sample in `Sources/NodeCLIKit/NodeCLIKit.docc/NodeCLIKit.md`.
    static func nodeCLIKitCatalogSample2(shell: ShellContext) {
        let npm = PackageManagerCLI(context: shell, manager: .npm).workingDirectory("/work/app")
        let changed: [JestOption] = [.json, .runTestsByPath(["src/login.test.ts"])]
        let rerun = npm.runScript("test", arguments: changed.flatMap(\.arguments))
        // rerun.command().arguments == ["run", "test", "--", "--json", "--runTestsByPath", "src/login.test.ts"]
        _ = rerun
    }
}
