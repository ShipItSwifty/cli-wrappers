import JavaCLIKit
import SwiftyShell

/// Compiles the Swift samples in JavaCLIKit's DocC catalog and doc comments. Never called.
enum JavaCLIKitSnippets {
    /// A sample in `Sources/JavaCLIKit/JavaCLI.swift`.
    static func javaSample1(shell: ShellContext) async throws {
        let java = try await JavaCLI(context: shell).version().run()
        _ = java
    }

    /// A sample in `Sources/JavaCLIKit/JavaCLIKit.docc/JavaCLIKit.md`.
    static func javaCLIKitCatalogSample1(shell: ShellContext) async throws {
        let version = try await JavaCLI(context: shell, executablePath: "/opt/jdk/bin/java").version().run()
        _ = version
    }

    /// A sample in `Sources/JavaCLIKit/KeytoolCLI.swift`.
    static func keytoolSample1(shell: ShellContext) async throws {
        let listing = try await KeytoolCLI(context: shell)
            .list(keystorePath: "release.jks", storePassword: .environmentVariable("STORE_PASSWORD"), verbose: true)
            .run()
        _ = listing
    }

    /// A sample in `Sources/JavaCLIKit/JavaCLIKit.docc/JavaCLIKit.md`.
    static func javaCLIKitCatalogSample2(shell: ShellContext) async throws {
        let listing = try await KeytoolCLI(context: shell)
            .list(keystorePath: "release.jks", storePassword: .file("store-password.txt"))
            .run()
        _ = listing
    }
}
