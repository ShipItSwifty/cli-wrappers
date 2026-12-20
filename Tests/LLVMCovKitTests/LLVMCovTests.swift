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
            (
                { @Sendable in $0.report(binary: "App", profile: .instrProfile("coverage.profdata")) },
                ["report", "-instr-profile=coverage.profdata", "--", "App"]
            ),
            ({ @Sendable in $0.report(binary: "App", profile: .emptyProfile) }, ["report", "-empty-profile", "--", "App"]),
            (
                { @Sendable in $0.show(binary: "App", profile: .instrProfile("coverage.profdata")) },
                ["show", "-instr-profile=coverage.profdata", "--", "App"]
            ),
            ({ @Sendable in $0.show(binary: "App", profile: .emptyProfile) }, ["show", "-empty-profile", "--", "App"]),
            ({ @Sendable in $0.export(binary: "App", profile: .emptyProfile) }, ["export", "-empty-profile", "--", "App"]),
            (
                { @Sendable in $0.export(binary: "App", profile: .instrProfile("c.profdata"), format: .lcov, summaryOnly: true) },
                ["export", "-instr-profile=c.profdata", "-format=lcov", "-summary-only", "--", "App"]
            ),
            (
                { @Sendable in $0.export(binary: "App", profile: .instrProfile("c.profdata"), format: .text) },
                ["export", "-instr-profile=c.profdata", "-format=text", "--", "App"]
            ),
            (
                { @Sendable in $0.report(binary: "App", profile: .instrProfile("c.profdata"), sources: ["Sources/A.swift", "Sources/B"]) },
                ["report", "-instr-profile=c.profdata", "--", "App", "Sources/A.swift", "Sources/B"]
            ),
            (
                { @Sendable in $0.show(binary: "App", profile: .instrProfile("c.profdata"), sources: ["main.c"]) },
                ["show", "-instr-profile=c.profdata", "--", "App", "main.c"]
            ),
            (
                { @Sendable in $0.export(binary: "App", profile: .instrProfile("c.profdata"), sources: ["main.c"]) },
                ["export", "-instr-profile=c.profdata", "--", "App", "main.c"]
            ),
            (
                { @Sendable in $0.report(binary: "App", profile: .instrProfile("c.profdata"), sources: []) },
                ["report", "-instr-profile=c.profdata", "--", "App"]
            ),
            (
                { @Sendable in $0.report(binary: "App", profile: .instrProfile("c.profdata"), sources: ["main.c"], showFunctions: true) },
                ["report", "-instr-profile=c.profdata", "-show-functions", "--", "App", "main.c"]
            ),
            (
                { @Sendable in $0.show(binary: "App", profile: .emptyProfile, format: .text) },
                ["show", "-empty-profile", "-format=text", "--", "App"]
            ),
            (
                { @Sendable in $0.show(binary: "App", profile: .emptyProfile, outputDir: "out") },
                ["show", "-empty-profile", "-output-dir=out", "--", "App"]
            ),
            ({ @Sendable in $0.show(binary: "App", profile: .emptyProfile, options: []) }, ["show", "-empty-profile", "--", "App"]),
            (
                { @Sendable in $0.show(binary: "App", profile: .emptyProfile, options: [.showLineCounts, .showRegions]) },
                ["show", "-empty-profile", "-show-line-counts", "-show-regions", "--", "App"]
            ),
            (
                {
                    @Sendable in
                    $0.export(
                        binary: "App",
                        profile: .emptyProfile,
                        format: .lcov,
                        skipBranches: true,
                        skipExpansions: true,
                        skipFunctions: true,
                        unifyInstantiations: true
                    )
                },
                [
                    "export", "-empty-profile", "-format=lcov", "-skip-branches", "-skip-expansions", "-skip-functions",
                    "-unify-instantiations", "--", "App",
                ]
            ),
            (
                { @Sendable in $0.export(binary: "App", profile: .emptyProfile, skipExpansions: true) },
                ["export", "-empty-profile", "-skip-expansions", "--", "App"]
            ),
        ] as [(@Sendable (LLVMCov) -> LLVMCov, [String])]
    )
    func operations(build: @Sendable (LLVMCov) -> LLVMCov, expected: [String]) {
        let command = build(Self.llvmCov()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["llvm-cov"] + expected)
    }

    @Test("A direct launcher runs llvm-cov's own executable")
    func directLauncher() {
        let command = LLVMCov(context: ShellContext(environment: [:]), launcher: .direct(path: "llvm-cov"))
            .report(binary: "App", profile: .emptyProfile)
            .command()
        #expect(command.executableName == "llvm-cov")
        #expect(command.arguments == ["report", "-empty-profile", "--", "App"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.llvmCov().report(binary: "A", profile: .emptyProfile).trailingArguments(["-sources", "a.swift"])
                .show(binary: "B", profile: .emptyProfile).command().arguments == ["llvm-cov", "show", "-empty-profile", "--", "B"])
    }

    @Test("custom and trailingArguments are the escape hatches; trailing arguments precede the paths' --")
    func escapeHatches() {
        #expect(Self.llvmCov().custom(["gcov", "a.gcda"]).command().arguments == ["llvm-cov", "gcov", "a.gcda"])
        #expect(Self.llvmCov().custom([]).command().arguments == ["llvm-cov"])
        let report = Self.llvmCov().report(binary: "App", profile: .emptyProfile)
        #expect(
            report.trailingArguments(["-show-region-summary=false"]).command().arguments == [
                "llvm-cov", "report", "-empty-profile", "-show-region-summary=false", "--", "App",
            ])
        #expect(
            report.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "llvm-cov", "report", "-empty-profile", "-b", "--", "App",
            ])
        #expect(
            report.trailingArguments(["-a"]).trailingArguments([]).command().arguments == [
                "llvm-cov", "report", "-empty-profile", "--", "App",
            ])
    }

    @Test("Paths with spaces or a leading dash follow the -- that llvm-cov needs before them")
    func awkwardValues() {
        #expect(
            Self.llvmCov().report(binary: "-My App", profile: .instrProfile("My Profile.profdata"), sources: ["-My Source.c"]).command()
                .arguments
                == ["llvm-cov", "report", "-instr-profile=My Profile.profdata", "--", "-My App", "-My Source.c"])
    }

    @Test("Raw values match llvm-cov help")
    func rawValues() {
        #expect(LLVMCovExportFormat.allCases.map(\.rawValue) == ["text", "lcov"])
        #expect(LLVMCovProfile.instrProfile("a b.profdata").arguments == ["-instr-profile=a b.profdata"])
        #expect(LLVMCovProfile.emptyProfile.arguments == ["-empty-profile"])
    }
}
