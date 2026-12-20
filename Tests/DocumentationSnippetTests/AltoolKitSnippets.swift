import AltoolKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in AltoolKit's DocC catalog and doc comments. Never called.
enum AltoolKitSnippets {
    /// A sample in `Sources/AltoolKit/Altool.swift`.
    static func altoolSample1(shell: ShellContext) async throws {
        let upload = try await Altool(context: shell)
            .authentication(.apiKey("KEY1234567", apiIssuer: "issuer-uuid", privateKey: .p8File("AuthKey.p8")))
            .outputFormat(.json)
            .uploadPackage("build/ExampleApp.ipa", wait: true)
            .run()
        _ = upload
    }

    /// A sample in `Sources/AltoolKit/AltoolKit.docc/AltoolKit.md`.
    static func altoolKitCatalogSample1(shell: ShellContext) {
        let upload = Altool(context: shell)
            .authentication(.password(username: "user@example.com", password: .keychainItem("altool-password")))
            .uploadPackage("build/ExampleApp.ipa", wait: true)
        // upload.command().arguments == ["altool", "--upload-package", "build/ExampleApp.ipa", "--wait",
        //     "--username", "user@example.com", "--password", "@keychain:altool-password"]
        _ = upload
    }
}
