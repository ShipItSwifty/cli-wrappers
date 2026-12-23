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
}
