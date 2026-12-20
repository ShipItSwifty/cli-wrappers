import SwiftyShell
import XCStringsToolKit

/// Compiles the Swift samples in XCStringsToolKit's DocC catalog and doc comments. Never called.
enum XCStringsToolKitSnippets {
    /// A sample in `Sources/XCStringsToolKit/XCStringsTool.swift`.
    static func xcstringsToolSample1(shell: ShellContext) async throws {
        let output = try await XCStringsTool(context: shell)
            .compile("Localizable.xcstrings", outputDirectory: "build/strings", dryRun: true)
            .run()
        let paths = XCStringsTool.compileOutputPaths(output.stdout)
        _ = output
        _ = paths
    }

    /// A sample in `Sources/XCStringsToolKit/XCStringsToolKit.docc/XCStringsToolKit.md`.
    static func xcstringsToolKitCatalogSample1(shell: ShellContext) {
        let extract = XCStringsTool(context: shell)
            .extract(["Sources/ExampleApp/View.swift"], outputDirectory: "build/strings", options: [.swiftUI, .table("Main")])
        // extract.command().arguments == ["xcstringstool", "extract", "--SwiftUI", "--table=Main",
        //     "--output-directory=build/strings", "--", "Sources/ExampleApp/View.swift"]
        _ = extract
    }
}
