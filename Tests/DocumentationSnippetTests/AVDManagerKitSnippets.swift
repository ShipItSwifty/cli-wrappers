import AVDManagerKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in AVDManagerKit's DocC catalog and doc comments. Never called.
enum AVDManagerKitSnippets {
    /// A sample in `Sources/AVDManagerKit/AVDManager.swift`.
    static func avdManagerSample1(shell: ShellContext) async throws {
        let output = try await AVDManager(context: shell)
            .createAVD(name: "Pixel_8", package: "system-images;android-35;google_apis;arm64-v8a", device: "pixel_8")
            .run()
        _ = output
    }

    /// A sample in `Sources/AVDManagerKit/AVDManagerKit.docc/AVDManagerKit.md`.
    static func avdManagerKitCatalogSample1(shell: ShellContext) async throws {
        let create = try await AVDManager(context: shell)
            .silent()
            .createAVD(name: "Pixel_8", package: "system-images;android-35;google_apis;arm64-v8a", device: "pixel_8", force: true)
            .run(stdin: .string("no\n"))
        _ = create
    }
}
