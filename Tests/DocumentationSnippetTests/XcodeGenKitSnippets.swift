import Foundation
import SwiftyShell
import XcodeGenKit

/// Compiles the Swift samples in XcodeGenKit's DocC catalog and doc comments. Never called.
enum XcodeGenKitSnippets {
    /// A sample in `Sources/XcodeGenKit/XcodeGen.swift`.
    static func xcodeGenSample1(shell: ShellContext) async throws {
        let generated = try await XcodeGen(context: shell)
            .spec("project.yml")
            .quiet()
            .generate(project: "./ExampleApp", useCache: true)
            .run()

        let resolved = try await XcodeGen(context: shell).dump(type: .json).run()
        _ = generated
        _ = resolved
    }

    /// A sample in `Sources/XcodeGenKit/XcodeGenKit.docc/XcodeGenKit.md`.
    static func xcodeGenKitCatalogSample1(shell: ShellContext) async throws {
        let xcodegen = XcodeGen(context: shell).spec("project.yml").quiet()

        let resolvedSpec = try await xcodegen.dump(type: .json).run()
        let generated = try await xcodegen.generate(useCache: true).run()
        _ = xcodegen
        _ = resolvedSpec
        _ = generated
    }
}
