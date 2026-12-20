import AAPT2Kit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in AAPT2Kit's DocC catalog and doc comments. Never called.
enum AAPT2KitSnippets {
    /// A sample in `Sources/AAPT2Kit/AAPT2.swift` and `Sources/AAPT2Kit/AAPT2Kit.docc/AAPT2Kit.md`.
    static func aapt2Sample1(shell: ShellContext) async throws {
        let badging = try await AAPT2(context: shell, buildToolsVersion: "37.0.0")
            .dump(.badging(), path: "app-release.apk")
            .run()
        _ = badging
    }
}
