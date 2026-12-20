import ApkAnalyzerKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in ApkAnalyzerKit's DocC catalog and doc comments. Never called.
enum ApkAnalyzerKitSnippets {
    /// A sample in `Sources/ApkAnalyzerKit/ApkAnalyzer.swift` and
    /// `Sources/ApkAnalyzerKit/ApkAnalyzerKit.docc/ApkAnalyzerKit.md`.
    static func apkAnalyzerSample1(shell: ShellContext) async throws {
        let output = try await ApkAnalyzer(context: shell)
            .manifest("app/build/outputs/apk/release/app-release.apk", query: .versionName)
            .run()
        _ = output
    }
}
