import ApkSignerKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in ApkSignerKit's DocC catalog and doc comments. Never called.
enum ApkSignerKitSnippets {
    /// A sample in `Sources/ApkSignerKit/ApkSigner.swift` and
    /// `Sources/ApkSignerKit/ApkSignerKit.docc/ApkSignerKit.md`.
    static func apkSignerSample1(shell: ShellContext) async throws {
        let signed = try await ApkSigner(context: shell, buildToolsVersion: "37.0.0")
            .sign(
                "app-release-unsigned.apk",
                signer: .keystore(path: "release.jks", keyAlias: "upload", keystorePassword: .environment("KS_PASS")),
                out: "app-release.apk"
            )
            .run()
        _ = signed
    }
}
