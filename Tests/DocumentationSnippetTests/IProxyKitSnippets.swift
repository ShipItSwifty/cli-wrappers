import Foundation
import IProxyKit
import SwiftyShell

/// Compiles the Swift samples in IProxyKit's DocC catalog and doc comments. Never called.
enum IProxyKitSnippets {
    /// A sample in `Sources/IProxyKit/IProxy.swift`.
    static func iProxySample1(shell: ShellContext, udid: String) async throws {
        let tunnel = try await IProxy(context: shell)
            .forward([IProxyPortMapping(localPort: 22087, devicePort: 22087)], device: udid)
            .spawn()
        _ = tunnel
    }

    /// A sample in `Sources/IProxyKit/IProxyKit.docc/IProxyKit.md`.
    static func iProxyKitCatalogSample1(shell: ShellContext) async throws {
        let tunnel = try await IProxy(context: shell)
            .forward([IProxyPortMapping(localPort: 8100, devicePort: 8100)], device: "00008110-000A1B2C3D4E5F60")
            .spawn()
        let output = await tunnel.teardownAndWait()
        _ = tunnel
        _ = output
    }
}
