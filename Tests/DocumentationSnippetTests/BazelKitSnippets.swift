import BazelKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in BazelKit's DocC catalog and doc comments. Never called.
enum BazelKitSnippets {
    /// A sample in `Sources/BazelKit/Bazel.swift`.
    static func bazelSample1(shell: ShellContext) async throws {
        let output = try await Bazel(context: shell)
            .options([.config("ci"), .testOutput(.errors), .buildEventJSONFile("bep.json")])
            .test(["//app:unit_tests"])
            .run()
        _ = output
    }

    /// A sample in `Sources/BazelKit/BazelKit.docc/BazelKit.md`.
    static func bazelKitCatalogSample1(shell: ShellContext, output: ShellOutput) async throws {
        let bazel = Bazel(context: shell, executablePath: "bazelisk")
            .startupOption(.outputBase("/tmp/example-output-base"))
            .options([.config("ci"), .keepGoing])

        let tests = try await bazel.option(.testOutput(.errors)).test(["//app:unit_tests"]).run()
        let labels = try await bazel.query("deps(//app:App)", output: .label).run()
        _ = bazel
        _ = tests
        _ = labels
    }
}
