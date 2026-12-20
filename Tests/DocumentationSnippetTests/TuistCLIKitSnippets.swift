import Foundation
import SwiftyShell
import TuistCLIKit

/// Compiles the Swift samples in TuistCLIKit's DocC catalog and doc comments. Never called.
enum TuistCLIKitSnippets {
    /// A sample in `Sources/TuistCLIKit/Tuist.swift`.
    static func tuistSample1(shell: ShellContext) async throws {
        let install = try await Tuist(context: shell).path("ExampleApp").install().run()
        let generate = try await Tuist(context: shell).path("ExampleApp").generate(open: false).run()
        let tests = try await Tuist(context: shell).xcodebuildTest(xcodebuildArguments: ["-scheme", "ExampleApp"]).run()
        _ = install
        _ = generate
        _ = tests
    }

    /// A sample in `Sources/TuistCLIKit/TuistCLIKit.docc/TuistCLIKit.md`.
    static func tuistCLIKitCatalogSample1(shell: ShellContext) async throws {
        let tuist = Tuist(context: shell).path("ExampleApp")

        let generate = try await tuist.generate(open: false).run()
        let test = try await tuist.platform(.iOS).device("iPhone 16").test(scheme: "ExampleApp").run()
        _ = tuist
        _ = generate
        _ = test
    }
}
