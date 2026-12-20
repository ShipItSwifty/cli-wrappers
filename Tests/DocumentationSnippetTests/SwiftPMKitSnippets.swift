import Foundation
import SwiftPMKit
import SwiftyShell

/// Compiles the Swift samples in SwiftPMKit's DocC catalog and doc comments. Never called.
enum SwiftPMKitSnippets {
    /// A sample in `Sources/SwiftPMKit/SwiftPM.swift`.
    static func swiftPMSample1(shell: ShellContext) async throws {
        let output = try await SwiftPM(context: shell)
            .packagePath(".")
            .test(parallel: true, eventStreamOutputPath: "events.jsonl", xunitOutput: "xunit.xml")
            .run()
        _ = output
    }

    /// A sample in `Sources/SwiftPMKit/SwiftPMKit.docc/SwiftPMKit.md`.
    static func swiftPMKitCatalogSample1(shell: ShellContext) async throws {
        let package = SwiftPM(context: shell).packagePath("ExamplePackage").configuration(.debug)

        let build = try await package.build(buildTests: true).run()
        let tests = try await package.test(eventStreamOutputPath: "events.jsonl", enableCodeCoverage: true, skipBuild: true).run()
        let coveragePath = try await package.codeCoveragePath().run()
        _ = package
        _ = build
        _ = tests
        _ = coveragePath
    }

    /// A sample in `Sources/SwiftPMKit/SwiftPM.swift`.
    static func swiftPMSample2(shell: ShellContext) async throws {
        let output = try await SwiftPM(context: shell)
            .packagePath(".")
            .options([.forceResolvedVersions, .xswiftc("-warnings-as-errors")])
            .test(parallel: true, eventStreamOutputPath: "events.jsonl", xunitOutput: "xunit.xml")
            .run()
        _ = output
    }
}
