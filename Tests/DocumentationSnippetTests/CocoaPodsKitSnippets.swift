import CocoaPodsKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in CocoaPodsKit's DocC catalog and doc comments. Never called.
enum CocoaPodsKitSnippets {
    /// A sample in `Sources/CocoaPodsKit/CocoaPodsKit.docc/CocoaPodsKit.md`.
    static func cocoaPodsKitCatalogSample1(shell: ShellContext) async throws {
        let install = try await Pod(context: shell, bundlerPath: "bundle")
            .projectDirectory("ios")
            .noANSI()
            .install(deployment: true)
            .run()
        _ = install
    }

    /// A sample in `Sources/CocoaPodsKit/Pod.swift`.
    static func podSample1(shell: ShellContext) async throws {
        let output = try await Pod(context: shell, bundlerPath: "bundle")
            .projectDirectory("ios")
            .install(deployment: true)
            .run()
        _ = output
    }
}
