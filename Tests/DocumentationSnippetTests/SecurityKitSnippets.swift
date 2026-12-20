import Foundation
import SecurityKit
import SwiftyShell

/// Compiles the Swift samples in SecurityKit's DocC catalog and doc comments. Never called.
enum SecurityKitSnippets {
    /// A sample in `Sources/SecurityKit/SecurityKit.docc/SecurityKit.md`.
    static func securityKitCatalogSample1(shell: ShellContext) async throws {
        let security = SecurityCLI(context: shell)
        let keychain = "build.keychain-db"

        let create = try await security.createKeychain(keychain).run()
        let importCertificate = try await security.importItems(
            "signing.p12", keychain: keychain, type: .certificate, format: .pkcs12, trustedApplications: ["/usr/bin/codesign"]
        ).run()
        _ = security
        _ = keychain
        _ = create
        _ = importCertificate
    }
}
