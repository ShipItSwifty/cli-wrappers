import GitCLIKit
import SwiftyShell

/// Compiles the Swift samples in GitCLIKit's DocC catalog and doc comments. Never called.
enum GitCLIKitSnippets {
    /// A sample in `Sources/GitCLIKit/GitCLI.swift`.
    static func gitSample1(shell: ShellContext) async throws {
        let status = try await GitCLI(context: shell).repository("app").status(porcelain: true).run()
        _ = status
    }

    /// A sample in `Sources/GitCLIKit/GitCLIKit.docc/GitCLIKit.md`.
    static func gitCLIKitCatalogSample1(shell: ShellContext) async throws {
        let commits = try await GitCLI(context: shell)
            .repository("app")
            .revList("HEAD", count: true)
            .run()
        _ = commits
    }
}
