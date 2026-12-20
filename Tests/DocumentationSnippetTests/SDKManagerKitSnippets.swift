import Foundation
import SDKManagerKit
import SwiftyShell

/// Compiles the Swift samples in SDKManagerKit's DocC catalog and doc comments. Never called.
enum SDKManagerKitSnippets {
    /// A sample in `Sources/SDKManagerKit/SDKManager.swift`.
    static func sdkManagerSample1(shell: ShellContext) async throws {
        let output = try await SDKManager(context: shell)
            .channel(.stable)
            .install(["platform-tools", "system-images;android-35;google_apis;arm64-v8a"])
            .run()
        _ = output
    }

    /// A sample in `Sources/SDKManagerKit/SDKManagerKit.docc/SDKManagerKit.md`.
    static func sdkManagerKitCatalogSample1(shell: ShellContext) async throws {
        let install = try await SDKManager(context: shell)
            .sdkRoot("/opt/android-sdk")
            .channel(.stable)
            .install(["platform-tools", "emulator", "system-images;android-35;google_apis;arm64-v8a"])
            .run()
        _ = install
    }
}
