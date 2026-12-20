import Foundation
import PlutilKit
import SwiftyShell

/// Compiles the Swift samples in PlutilKit's DocC catalog and doc comments. Never called.
enum PlutilKitSnippets {
    /// A sample in `Sources/PlutilKit/Plutil.swift`.
    static func plutilSample1(shell: ShellContext) async throws {
        let version = try await Plutil(context: shell).extractRaw("CFBundleShortVersionString", path: "Info.plist").run()
        _ = version
    }

    /// A sample in `Sources/PlutilKit/PlutilKit.docc/PlutilKit.md`.
    static func plutilKitCatalogSample1(shell: ShellContext) async throws {
        let version = try await Plutil(context: shell)
            .extractRaw("CFBundleShortVersionString", expectedType: .string, path: "Info.plist")
            .run()
        let edit = try await Plutil(context: shell)
            .replace(.bool(true), at: "UIFileSharingEnabled", path: "Info.plist")
            .run()
        _ = version
        _ = edit
    }
}
