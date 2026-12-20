import Foundation
import SwiftyShell
import XCSigningToolKit

/// Compiles the Swift samples in XCSigningToolKit's DocC catalog and doc comments. Never called.
enum XCSigningToolKitSnippets {
    /// A sample in `Sources/XCSigningToolKit/XCSigningTool.swift`.
    static func xcSigningToolSample1(shell: ShellContext) async throws {
        let output = try await XCSigningTool(context: shell)
            .cloudSign(
                "/tmp/build/ExampleApp.app",
                certificateSerialNumber: "0123456789ABCDEF",
                team: "ABCDE12345",
                authenticationKey: XCSigningToolAuthenticationKey(path: "/tmp/keys/AuthKey.p8", identifier: "KEY1234567")
            )
            .run()
        _ = output
    }

    /// A sample in `Sources/XCSigningToolKit/XCSigningToolKit.docc/XCSigningToolKit.md`.
    static func xcSigningToolKitCatalogSample1(shell: ShellContext) {
        let sign = XCSigningTool(context: shell)
            .cloudSign("/tmp/build/ExampleApp.app", certificateSerialNumber: "0123456789ABCDEF", team: "ABCDE12345")
        // sign.command().arguments == ["xcsigningtool", "cloud-sign", "--path=/tmp/build/ExampleApp.app",
        //     "--certificate-serial-number=0123456789ABCDEF", "--team=ABCDE12345"]
        _ = sign
    }
}
