import SwiftyShell
import Testing
import XcrunKit

@testable import LLVMCovKit

@Suite("LLVMCov")
struct LLVMCovTests {
    private static func llvmCov() -> LLVMCov {
        LLVMCov(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun llvm-cov",
        arguments: [
            ({ @Sendable in $0.report(binary: "App") }, ["report", "App"]),
            (
                { @Sendable in $0.report(binary: "App", instrumentProfile: "coverage.profdata") },
                ["report", "-instr-profile=coverage.profdata", "App"]
            ),
            ({ @Sendable in $0.show(binary: "App") }, ["show", "App"]),
            (
                { @Sendable in $0.show(binary: "App", instrumentProfile: "coverage.profdata") },
                ["show", "-instr-profile=coverage.profdata", "App"]
            ),
            ({ @Sendable in $0.export(binary: "App") }, ["export", "App"]),
            (
                { @Sendable in $0.export(binary: "App", instrumentProfile: "c.profdata", format: .lcov, summaryOnly: true) },
                ["export", "-instr-profile=c.profdata", "-format=lcov", "-summary-only", "App"]
            ),
            ({ @Sendable in $0.export(binary: "App", format: .text) }, ["export", "-format=text", "App"]),
            (
                { @Sendable in $0.report(binary: "App", sources: ["Sources/A.swift", "Sources/B"]) },
                ["report", "App", "Sources/A.swift", "Sources/B"]
            ),
            ({ @Sendable in $0.show(binary: "App", sources: ["main.c"]) }, ["show", "App", "main.c"]),
            ({ @Sendable in $0.export(binary: "App", sources: ["main.c"]) }, ["export", "App", "main.c"]),
            ({ @Sendable in $0.report(binary: "App", sources: []) }, ["report", "App"]),
            (
                { @Sendable in $0.report(binary: "App", instrumentProfile: "c.profdata", sources: ["main.c"], showFunctions: true) },
                ["report", "-instr-profile=c.profdata", "-show-functions", "App", "main.c"]
            ),
            ({ @Sendable in $0.show(binary: "App", format: .text) }, ["show", "-format=text", "App"]),
            ({ @Sendable in $0.show(binary: "App", outputDir: "out") }, ["show", "-output-dir=out", "App"]),
            ({ @Sendable in $0.show(binary: "App", options: []) }, ["show", "App"]),
            (
                { @Sendable in $0.show(binary: "App", options: [.showLineCounts, .showRegions]) },
                ["show", "-show-line-counts", "-show-regions", "App"]
            ),
            (
                {
                    @Sendable in
                    $0.export(
                        binary: "App",
                        format: .lcov,
                        skipBranches: true,
                        skipExpansions: true,
                        skipFunctions: true,
                        unifyInstantiations: true
                    )
                },
                ["export", "-format=lcov", "-skip-branches", "-skip-expansions", "-skip-functions", "-unify-instantiations", "App"]
            ),
            ({ @Sendable in $0.export(binary: "App", skipExpansions: true) }, ["export", "-skip-expansions", "App"]),
        ] as [(@Sendable (LLVMCov) -> LLVMCov, [String])]
    )
    func operations(build: @Sendable (LLVMCov) -> LLVMCov, expected: [String]) {
        let command = build(Self.llvmCov()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["llvm-cov"] + expected)
    }

    @Test("A direct launcher runs llvm-cov's own executable")
    func directLauncher() {
        let command = LLVMCov(context: ShellContext(environment: [:]), launcher: .direct(path: "llvm-cov")).report(binary: "App").command()
        #expect(command.executableName == "llvm-cov")
        #expect(command.arguments == ["report", "App"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.llvmCov().report(binary: "A").trailingArguments(["-sources", "a.swift"]).show(binary: "B").command().arguments == [
                "llvm-cov", "show", "B",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.llvmCov().custom(["gcov", "a.gcda"]).command().arguments == ["llvm-cov", "gcov", "a.gcda"])
        #expect(Self.llvmCov().custom([]).command().arguments == ["llvm-cov"])
        let report = Self.llvmCov().report(binary: "App")
        #expect(
            report.trailingArguments(["-sources", "Sources"]).command().arguments == ["llvm-cov", "report", "App", "-sources", "Sources"])
        #expect(report.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["llvm-cov", "report", "App", "-b"])
        #expect(report.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["llvm-cov", "report", "App"])
    }

    @Test("Paths with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(
            Self.llvmCov().report(binary: "-My App", instrumentProfile: "My Profile.profdata", sources: ["-My Source.c"]).command()
                .arguments
                == ["llvm-cov", "report", "-instr-profile=My Profile.profdata", "-My App", "-My Source.c"])
    }

    @Test("Raw values match llvm-cov help")
    func rawValues() {
        #expect(LLVMCovExportFormat.allCases.map(\.rawValue) == ["text", "lcov"])
    }
}
