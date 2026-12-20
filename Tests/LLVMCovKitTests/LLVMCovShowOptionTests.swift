import SwiftyShell
import Testing
import XcrunKit

@testable import LLVMCovKit

@Suite("LLVMCovShowOption")
struct LLVMCovShowOptionTests {
    private static func llvmCov() -> LLVMCov {
        LLVMCov(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every show option renders the form llvm-cov show's help shows",
        arguments: [
            (LLVMCovShowOption.showLineCounts, ["-show-line-counts"]),
            (.showRegions, ["-show-regions"]),
            (.showLineCountsOrRegions, ["-show-line-counts-or-regions"]),
            (.showBranches(.count), ["-show-branches=count"]),
            (.showBranches(.percent), ["-show-branches=percent"]),
            (.showMCDC, ["-show-mcdc"]),
            (.showExpansions, ["-show-expansions"]),
            (.showInstantiations(false), ["-show-instantiations=false"]),
            (.showInstantiations(true), ["-show-instantiations=true"]),
            (.binaryCounters, ["-binary-counters"]),
            (.showDirectoryCoverage, ["-show-directory-coverage"]),
            (.showCreatedTime(false), ["-show-created-time=false"]),
            (.projectTitle("Example App"), ["-project-title=Example App"]),
            (.tabSize(4), ["-tab-size=4"]),
            (.coverageWatermark(high: 80, low: 50.5), ["-coverage-watermark=80.0,50.5"]),
            (LLVMCovShowOption("-flag", "value"), ["-flag", "value"]),
        ] as [(LLVMCovShowOption, [String])]
    )
    func renders(option: LLVMCovShowOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Show options render after format and output directory, before shared options and the -- before the binary")
    func placement() {
        let command = Self.llvmCov()
            .option(.useColor(false))
            .show(
                binary: "App",
                profile: .instrProfile("c.profdata"),
                sources: ["Sources"],
                format: .html,
                outputDir: "My Coverage",
                options: [.showBranches(.count), .showCreatedTime(false)]
            )
            .command()
        #expect(
            command.arguments == [
                "llvm-cov", "show", "-instr-profile=c.profdata", "-format=html", "-output-dir=My Coverage", "-show-branches=count",
                "-show-created-time=false", "-use-color=false", "--", "App", "Sources",
            ])
    }

    @Test("Show options belong to one call and are dropped when another subcommand is selected")
    func droppedOnOperationChange() {
        let show = Self.llvmCov().show(binary: "App", profile: .emptyProfile, format: .html, options: [.showMCDC])
        #expect(
            show.report(binary: "App", profile: .emptyProfile).command().arguments == ["llvm-cov", "report", "-empty-profile", "--", "App"])
        #expect(
            show.show(binary: "App", profile: .emptyProfile).command().arguments == ["llvm-cov", "show", "-empty-profile", "--", "App"])
    }

    @Test("Raw values match llvm-cov show help")
    func rawValues() {
        #expect(LLVMCovShowFormat.allCases.map(\.rawValue) == ["text", "html"])
        #expect(LLVMCovShowBranches.allCases.map(\.rawValue) == ["count", "percent"])
    }
}
