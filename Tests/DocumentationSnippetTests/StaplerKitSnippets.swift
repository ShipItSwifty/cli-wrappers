import Foundation
import StaplerKit
import SwiftyShell

/// Compiles the Swift samples in StaplerKit's DocC catalog and doc comments. Never called.
enum StaplerKitSnippets {
    /// A sample in `Sources/StaplerKit/Stapler.swift`.
    static func staplerSample1(shell: ShellContext) async throws {
        let output = try await Stapler(context: shell).staple("build/ExampleApp.dmg").run()
        _ = output
    }

    /// A sample in `Sources/StaplerKit/StaplerKit.docc/StaplerKit.md`.
    static func staplerKitCatalogSample1(shell: ShellContext) {
        let staple = Stapler(context: shell).verbose().staple("build/ExampleApp.dmg")
        // staple.command().arguments == ["stapler", "staple", "-v", "--", "build/ExampleApp.dmg"]
        _ = staple
    }
}
