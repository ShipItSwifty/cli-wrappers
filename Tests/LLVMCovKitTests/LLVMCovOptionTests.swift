import SwiftyShell
import Testing
import XcrunKit

@testable import LLVMCovKit

@Suite("LLVMCovOption")
struct LLVMCovOptionTests {
    private static func llvmCov() -> LLVMCov {
        LLVMCov(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every shared option renders the form llvm-cov's help shows",
        arguments: [
            (LLVMCovOption.object("Other App"), ["-object=Other App"]),
            (.arch("arm64"), ["-arch=arm64"]),
            (.compilationDir("/src"), ["-compilation-dir=/src"]),
            (.pathEquivalence(from: "/ci/src", to: "/My Src"), ["-path-equivalence=/ci/src,/My Src"]),
            (.debugFileDirectory("/dbg"), ["-debug-file-directory=/dbg"]),
            (.debuginfod(true), ["-debuginfod=true"]),
            (.debuginfod(false), ["-debuginfod=false"]),
            (.checkBinaryIDs, ["-check-binary-ids"]),
            (.ignoreFilenameRegex(".*Tests/.*"), ["-ignore-filename-regex=.*Tests/.*"]),
            (.name("main"), ["-name=main"]),
            (.nameRegex("^App"), ["-name-regex=^App"]),
            (.nameAllowlist("allow.txt"), ["-name-allowlist=allow.txt"]),
            (.lineCoverageGt(80), ["-line-coverage-gt=80.0"]),
            (.lineCoverageLt(0.00001), ["-line-coverage-lt=0.00001"]),
            (.regionCoverageGt(12.5), ["-region-coverage-gt=12.5"]),
            (.regionCoverageLt(99.5), ["-region-coverage-lt=99.5"]),
            (.showRegionSummary(false), ["-show-region-summary=false"]),
            (.showBranchSummary(false), ["-show-branch-summary=false"]),
            (.showInstantiationSummary, ["-show-instantiation-summary"]),
            (.showMCDCSummary, ["-show-mcdc-summary"]),
            (.useColor(false), ["-use-color=false"]),
            (.useColor(true), ["-use-color=true"]),
            (.xdemangler("c++filt"), ["-Xdemangler=c++filt"]),
            (
                .xdemangler("c++filt", arguments: ["-n", "--no-params"]),
                ["-Xdemangler=c++filt", "-Xdemangler=-n", "-Xdemangler=--no-params"]
            ),
            (.numThreads(4), ["-num-threads=4"]),
            (LLVMCovOption("-dump"), ["-dump"]),
            (LLVMCovOption("-flag", "value"), ["-flag", "value"]),
        ] as [(LLVMCovOption, [String])]
    )
    func renders(option: LLVMCovOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Options render after the subcommand's flags and before the -- that precedes the binary and sources",
        arguments: [
            (
                { @Sendable in $0.report(binary: "App", profile: .instrProfile("c.profdata"), sources: ["Sources"]) },
                ["report", "-instr-profile=c.profdata", "-object=Lib", "-name=main", "--", "App", "Sources"]
            ),
            (
                { @Sendable in $0.show(binary: "App", profile: .emptyProfile) },
                ["show", "-empty-profile", "-object=Lib", "-name=main", "--", "App"]
            ),
            (
                { @Sendable in $0.export(binary: "App", profile: .emptyProfile, format: .lcov) },
                ["export", "-empty-profile", "-format=lcov", "-object=Lib", "-name=main", "--", "App"]
            ),
        ] as [(@Sendable (LLVMCov) -> LLVMCov, [String])]
    )
    func placement(build: @Sendable (LLVMCov) -> LLVMCov, expected: [String]) {
        let configured = Self.llvmCov().option(.object("Lib")).option(.name("main"))
        #expect(build(configured).command().arguments == ["llvm-cov"] + expected)
    }

    @Test("Options persist across operation changes in either call order")
    func persistence() {
        let optionsFirst = Self.llvmCov().options([.checkBinaryIDs, .useColor(false)]).report(binary: "A", profile: .emptyProfile)
            .show(binary: "B", profile: .emptyProfile)
        #expect(
            optionsFirst.command().arguments == ["llvm-cov", "show", "-empty-profile", "-check-binary-ids", "-use-color=false", "--", "B"])
        let operationFirst = Self.llvmCov().report(binary: "A", profile: .emptyProfile).options([.checkBinaryIDs, .useColor(false)])
        #expect(
            operationFirst.command().arguments == [
                "llvm-cov", "report", "-empty-profile", "-check-binary-ids", "-use-color=false", "--", "A",
            ])
    }

    @Test("Repeated options render once per call, in order")
    func repetition() {
        let command = Self.llvmCov()
            .option(.ignoreFilenameRegex("Tests"))
            .option(.ignoreFilenameRegex("Generated"))
            .options([])
            .report(binary: "App", profile: .emptyProfile)
            .command()
        #expect(
            command.arguments == [
                "llvm-cov", "report", "-empty-profile", "-ignore-filename-regex=Tests", "-ignore-filename-regex=Generated", "--", "App",
            ])
    }

    @Test("Options never reach custom operations or an unselected command")
    func notRenderedElsewhere() {
        let configured = Self.llvmCov().option(.checkBinaryIDs)
        #expect(configured.custom(["capi"]).command().arguments == ["llvm-cov", "capi"])
        #expect(configured.command().arguments == ["llvm-cov"])
        #expect(
            configured.custom(["capi"]).report(binary: "App", profile: .emptyProfile).command().arguments == [
                "llvm-cov", "report", "-empty-profile", "-check-binary-ids", "--", "App",
            ])
    }
}
