import Foundation
import SwiftLintKit
import SwiftyShell

/// Compiles the Swift samples in SwiftLintKit's DocC catalog and doc comments. Never called.
enum SwiftLintKitSnippets {
    /// A sample in `Sources/SwiftLintKit/SwiftLint.swift`.
    static func swiftLintSample1(shell: ShellContext) async throws {
        let output = try await SwiftLint(context: shell)
            .options([.config(".swiftlint.yml"), .strict, .reporter(.json)])
            .lint(["Sources"])
            .run()
        _ = output
    }

    /// A sample in `Sources/SwiftLintKit/SwiftLintKit.docc/SwiftLintKit.md`.
    static func swiftLintKitCatalogSample1(shell: ShellContext) async throws {
        let report = try await SwiftLint(context: shell)
            .workingDirectory("ExampleApp")
            .options([.strict, .reporter(.githubActionsLogging)])
            .lint(["Sources"])
            .run()
        _ = report
    }
}
