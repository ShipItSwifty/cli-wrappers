import Foundation
import SwiftyShell
import XCSigningToolKit

/// Compiles the Swift samples in XCSigningToolKit's DocC catalog and doc comments. Never called.
enum XCSigningToolKitSnippets {
    /// A sample in `Sources/XCSigningToolKit/XCSigningTool.swift`.
    static func xcSigningToolSample1(shell: ShellContext) async throws -> ShellOutput {
        try await XCSigningTool(context: shell)
            .cloudSign(
                "build/ExampleApp.app",
                certificateSerialNumber: "0123456789ABCDEF",
                team: "ABCDE12345",
                authenticationKey: XCSigningToolAuthenticationKey(path: "AuthKey.p8", identifier: "KEY1234567")
            )
            .run()
    }

    /// A sample in `Sources/XCSigningToolKit/XCSigningToolKit.docc/XCSigningToolKit.md`.
    static func xcSigningToolKitCatalogSample1(shell: ShellContext) {
        let sign = XCSigningTool(context: shell)
            .cloudSign("build/ExampleApp.app", certificateSerialNumber: "0123456789ABCDEF", team: "ABCDE12345")
        // sign.command().arguments == ["xcsigningtool", "cloud-sign", "--path", "build/ExampleApp.app",
        //     "--certificate-serial-number", "0123456789ABCDEF", "--team", "ABCDE12345"]
        _ = sign
    }
}
