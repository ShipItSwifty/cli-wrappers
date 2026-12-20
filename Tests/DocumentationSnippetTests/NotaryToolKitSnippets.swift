import Foundation
import NotaryToolKit
import SwiftyShell

/// Compiles the Swift samples in NotaryToolKit's DocC catalog and doc comments. Never called.
enum NotaryToolKitSnippets {
    /// A sample in `Sources/NotaryToolKit/NotaryTool.swift`.
    static func notaryToolSample1(shell: ShellContext) async throws {
        let result = try await NotaryTool(context: shell)
            .credentials(.keychainProfile("notary-profile"))
            .outputFormat(.json)
            .submit("build/ExampleApp.zip", wait: .timeout(.minutes(30)))
            .run()
        _ = result
    }

    /// A sample in `Sources/NotaryToolKit/NotaryToolKit.docc/NotaryToolKit.md`.
    static func notaryToolKitCatalogSample1(shell: ShellContext) {
        let submit = NotaryTool(context: shell)
            .credentials(.keychainProfile("notary-profile"))
            .outputFormat(.json)
            .submit("build/ExampleApp.zip", wait: .timeout(.hours(1)))
        // submit.command().arguments == ["notarytool", "submit", "--keychain-profile", "notary-profile",
        //     "--output-format", "json", "--wait", "--timeout", "1h", "build/ExampleApp.zip"]
        _ = submit
    }
}
