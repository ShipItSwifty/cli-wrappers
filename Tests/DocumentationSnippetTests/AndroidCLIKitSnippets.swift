import AndroidCLIKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in AndroidCLIKit's DocC catalog and doc comments. Never called.
enum AndroidCLIKitSnippets {
    /// A sample in `Sources/AndroidCLIKit/AndroidCLI.swift`.
    static func androidCLISample1(shell: ShellContext) async throws {
        let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")

        // Structured project description
        let description = try await cli.describe(projectDir: ".").run()

        // Current UI tree as typed elements
        let json = try await cli.layout(device: "emulator-5554").run().stdout
        let elements = try AndroidCLIOutputParser.layoutElements(from: json)
        _ = cli
        _ = description
        _ = json
        _ = elements
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLIKit.docc/AndroidCLIKit.md`.
    static func androidCLIKitCatalogSample1(shell: ShellContext) async throws {
        let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")

        let launch = try await cli.runApp(apks: ["app-debug.apk"], device: "emulator-5554", activity: ".MainActivity").run()
        let layout = try await cli.layout(device: "emulator-5554").run()
        let elements = try AndroidCLIOutputParser.layoutElements(from: layout.stdout)
        _ = cli
        _ = launch
        _ = layout
        _ = elements
    }
}
