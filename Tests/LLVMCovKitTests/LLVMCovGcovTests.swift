import SwiftyShell
import Testing
import XcrunKit

@testable import LLVMCovKit

@Suite("LLVMCovGcov")
struct LLVMCovGcovTests {
    private static func llvmCov() -> LLVMCov {
        LLVMCov(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every gcov option renders the spelling llvm-cov gcov's help shows",
        arguments: [
            (LLVMCovGcovOption.allBlocks, ["-a"]),
            (.branchProbabilities, ["-b"]),
            (.branchCounts, ["-c"]),
            (.unconditionalBranches, ["-u"]),
            (.functionSummaries, ["-f"]),
            (.demangledNames, ["--demangled-names"]),
            (.intermediateFormat, ["--intermediate-format"]),
            (.longFileNames, ["-l"]),
            (.preservePaths, ["-p"]),
            (.hashFilenames, ["-x"]),
            (.noOutput, ["-n"]),
            (.stdout, ["-t"]),
            (.relativeOnly, ["-r"]),
            (.sourcePrefix("/My Src"), ["-s", "/My Src"]),
            (.objectDirectory("build/obj"), ["-o", "build/obj"]),
            (.gcda("main.gcda"), ["--gcda=main.gcda"]),
            (.gcno("main.gcno"), ["--gcno=main.gcno"]),
            (LLVMCovGcovOption("-o", "obj"), ["-o", "obj"]),
        ] as [(LLVMCovGcovOption, [String])]
    )
    func renders(option: LLVMCovGcovOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "gcov and version emit their full argv",
        arguments: [
            ({ @Sendable in $0.gcov(["main.c"]) }, ["gcov", "--", "main.c"]),
            ({ @Sendable in $0.gcov(["main.c", "-My File.c"], options: []) }, ["gcov", "--", "main.c", "-My File.c"]),
            (
                { @Sendable in $0.gcov(["main.c"], options: [.branchProbabilities, .branchCounts, .objectDirectory("obj")]) },
                ["gcov", "-b", "-c", "-o", "obj", "--", "main.c"]
            ),
            ({ @Sendable in $0.gcov([]) }, ["gcov"]),
            ({ @Sendable in $0.version() }, ["--version"]),
        ] as [(@Sendable (LLVMCov) -> LLVMCov, [String])]
    )
    func operations(build: @Sendable (LLVMCov) -> LLVMCov, expected: [String]) {
        #expect(build(Self.llvmCov()).command().arguments == ["llvm-cov"] + expected)
    }

    @Test("Shared coverage options never reach gcov or --version, and stay configured for later subcommands")
    func sharedOptionsSkipped() {
        let configured = Self.llvmCov().option(.checkBinaryIDs)
        #expect(configured.gcov(["main.c"], options: [.stdout]).command().arguments == ["llvm-cov", "gcov", "-t", "--", "main.c"])
        #expect(configured.version().command().arguments == ["llvm-cov", "--version"])
        #expect(
            configured.version().report(binary: "App", profile: .emptyProfile).command().arguments == [
                "llvm-cov", "report", "-empty-profile", "-check-binary-ids", "--", "App",
            ])
    }

    @Test("Selecting gcov drops the previous operation's positionals and trailing arguments")
    func replacesOperation() {
        let command = Self.llvmCov().report(binary: "App", profile: .emptyProfile).trailingArguments(["-x"]).gcov(["main.c"]).command()
        #expect(command.arguments == ["llvm-cov", "gcov", "--", "main.c"])
        #expect(
            Self.llvmCov().gcov(["main.c"]).trailingArguments(["--gcda=a.gcda"]).command().arguments == [
                "llvm-cov", "gcov", "--gcda=a.gcda", "--", "main.c",
            ])
    }
}
