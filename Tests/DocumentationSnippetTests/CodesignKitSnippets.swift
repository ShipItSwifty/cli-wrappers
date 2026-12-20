import CodesignKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in CodesignKit's DocC catalog and doc comments. Never called.
enum CodesignKitSnippets {
    /// A sample in `Sources/CodesignKit/Codesign.swift`.
    static func codesignSample1(shell: ShellContext) async throws {
        let output = try await Codesign(context: shell).verify("Build/ExampleApp.app", deep: true, strict: [.all]).run()
        _ = output
    }

    /// A sample in `Sources/CodesignKit/CodesignKit.docc/CodesignKit.md`.
    static func codesignKitCatalogSample1(shell: ShellContext) async throws {
        let sign = try await Codesign(context: shell)
            .sign("Build/ExampleApp.app", identity: "-", force: true, options: [.runtime], timestamp: .disabled)
            .run()
        let verify = try await Codesign(context: shell)
            .verify("Build/ExampleApp.app", deep: true, strict: [.all])
            .run()
        _ = sign
        _ = verify
    }
}
