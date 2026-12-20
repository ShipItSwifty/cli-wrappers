import Foundation
import LLVMCovKit
import SwiftyShell

/// Compiles the Swift samples in LLVMCovKit's DocC catalog and doc comments. Never called.
enum LLVMCovKitSnippets {
    /// A sample in `Sources/LLVMCovKit/LLVMCov.swift`.
    static func llvmCovSample1(shell: ShellContext) async throws {
        let lcov = try await LLVMCov(context: shell)
            .export(binary: "App", instrumentProfile: "default.profdata", format: .lcov)
            .run()
        _ = lcov
    }

    /// A sample in `Sources/LLVMCovKit/LLVMCovKit.docc/LLVMCovKit.md`.
    static func llvmCovKitCatalogSample1(shell: ShellContext) async throws {
        let lcov = try await LLVMCov(context: shell, launcher: .direct(path: "llvm-cov"))
            .export(binary: ".build/debug/ExamplePackageTests.xctest", instrumentProfile: "default.profdata", format: .lcov)
            .run()
        _ = lcov
    }

    /// A sample in `Sources/LLVMCovKit/LLVMCov.swift`.
    static func llvmCovSample2(shell: ShellContext) async throws {
        let lcov = try await LLVMCov(context: shell)
            .options([.ignoreFilenameRegex("Tests/"), .pathEquivalence(from: "/ci/src", to: "/src")])
            .export(binary: "App", instrumentProfile: "default.profdata", format: .lcov)
            .run()
        _ = lcov
    }
}
