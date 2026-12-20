import Foundation
import SwiftyShell
import ZipalignKit

/// Compiles the Swift samples in ZipalignKit's DocC catalog and doc comments. Never called.
enum ZipalignKitSnippets {
    /// A sample in `Sources/ZipalignKit/Zipalign.swift` and
    /// `Sources/ZipalignKit/ZipalignKit.docc/ZipalignKit.md`.
    static func zipalignSample1(shell: ShellContext) async throws {
        let aligned = try await Zipalign(context: shell, buildToolsVersion: "37.0.0")
            .align("app-unaligned.apk", output: "app-aligned.apk", alignment: 4, pageAlignment: .sharedLibraries(.kb16))
            .run()
        _ = aligned
    }
}
