import SwiftyShell
import Testing
import XcrunKit

@testable import LLVMProfdataKit

@Suite("LLVMProfdata")
struct LLVMProfdataTests {
    private static func profdata() -> LLVMProfdata {
        LLVMProfdata(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun llvm-profdata",
        arguments: [
            ({ @Sendable in $0.merge(["a.profraw"], output: "c.profdata") }, ["merge", "--output=c.profdata", "--", "a.profraw"]),
            (
                { @Sendable in
                    $0.merge(
                        ["a.profraw", "b.profraw"],
                        output: "c.profdata",
                        options: [.sparse, .failureMode(.any), .numThreads(4), .weightedInput(weight: 3, path: "w.profraw")]
                    )
                },
                [
                    "merge", "--sparse", "--failure-mode=any", "--num-threads=4", "--weighted-input=3,w.profraw", "--output=c.profdata",
                    "--", "a.profraw", "b.profraw",
                ]
            ),
            (
                { @Sendable in $0.merge([], output: "c.profdata", options: [.inputFiles("inputs.txt")]) },
                ["merge", "--input-files=inputs.txt", "--output=c.profdata"]
            ),
            ({ @Sendable in $0.show("c.profdata") }, ["show", "--", "c.profdata"]),
            (
                { @Sendable in $0.show("c.profdata", options: [.allFunctions, .counts, .showFormat(.json), .output("out.json")]) },
                ["show", "--all-functions", "--counts", "--show-format=json", "--output=out.json", "--", "c.profdata"]
            ),
        ] as [(@Sendable (LLVMProfdata) -> LLVMProfdata, [String])]
    )
    func operations(build: @Sendable (LLVMProfdata) -> LLVMProfdata, expected: [String]) {
        let command = build(Self.profdata()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["llvm-profdata"] + expected)
    }

    @Test("A direct launcher runs llvm-profdata's own executable")
    func directLauncher() {
        let command = LLVMProfdata(context: ShellContext(environment: [:]), launcher: .direct(path: "/usr/bin/llvm-profdata"))
            .show("c.profdata")
            .command()
        #expect(command.executableName == "/usr/bin/llvm-profdata")
        #expect(command.arguments == ["show", "--", "c.profdata"])
    }

    @Test(
        "Merge option factories render the help's spelling",
        arguments: [
            (LLVMProfdataMergeOption.instr, ["--instr"]),
            (.sample, ["--sample"]),
            (.binary, ["--binary"]),
            (.extbinary, ["--extbinary"]),
            (.text, ["--text"]),
            (.gcc, ["--gcc"]),
            (.sparse, ["--sparse"]),
            (.failureMode(.warn), ["--failure-mode=warn"]),
            (.numThreads(8), ["--num-threads=8"]),
            (.weightedInput(weight: 2, path: "My Profile.profraw"), ["--weighted-input=2,My Profile.profraw"]),
            (.inputFiles("inputs.txt"), ["--input-files=inputs.txt"]),
            (.binaryFile("ExampleApp"), ["--binary-file=ExampleApp"]),
            (.debugInfo("ExampleApp.dSYM"), ["--debug-info=ExampleApp.dSYM"]),
            (.profiledBinary("ExampleApp"), ["--profiled-binary=ExampleApp"]),
            (.remappingFile("remap.txt"), ["--remapping-file=remap.txt"]),
            (.function("main"), ["--function=main"]),
            (.noFunction("helper"), ["--no-function=helper"]),
            (LLVMProfdataMergeOption("--future=1"), ["--future=1"]),
            (LLVMProfdataMergeOption("--future", "a"), ["--future", "a"]),
        ]
    )
    func mergeOptions(option: LLVMProfdataMergeOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Show option factories render the help's spelling",
        arguments: [
            (LLVMProfdataShowOption.allFunctions, ["--all-functions"]),
            (.counts, ["--counts"]),
            (.covered, ["--covered"]),
            (.detailedSummary, ["--detailed-summary"]),
            (.instr, ["--instr"]),
            (.sample, ["--sample"]),
            (.memory, ["--memory"]),
            (.binaryIDs, ["--binary-ids"]),
            (.profileVersion, ["--profile-version"]),
            (.text, ["--text"]),
            (.function("main"), ["--function=main"]),
            (.topN(10), ["--topn=10"]),
            (.showFormat(.yaml), ["--show-format=yaml"]),
            (.output("out.txt"), ["--output=out.txt"]),
            (.valueCutoff(5), ["--value-cutoff=5"]),
            (LLVMProfdataShowOption("--future"), ["--future"]),
        ]
    )
    func showOptions(option: LLVMProfdataShowOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Options keep their given order, repeats included")
    func optionOrder() {
        #expect(
            Self.profdata().show("c.profdata", options: [.function("b"), .counts, .function("a")]).command().arguments == [
                "llvm-profdata", "show", "--function=b", "--counts", "--function=a", "--", "c.profdata",
            ])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplacement() {
        let merged = Self.profdata().merge(["a.profraw"], output: "c.profdata").trailingArguments(["--x"])
        #expect(merged.show("c.profdata").command().arguments == ["llvm-profdata", "show", "--", "c.profdata"])
    }

    @Test("custom and trailingArguments are the escape hatches; trailing arguments precede the inputs' --")
    func escapeHatches() {
        #expect(
            Self.profdata().custom(["overlap", "a.profdata", "b.profdata"]).command().arguments == [
                "llvm-profdata", "overlap", "a.profdata", "b.profdata",
            ])
        #expect(Self.profdata().custom([]).command().arguments == ["llvm-profdata"])
        let show = Self.profdata().show("c.profdata")
        #expect(
            show.trailingArguments(["--ic-targets"]).command().arguments == ["llvm-profdata", "show", "--ic-targets", "--", "c.profdata"])
        #expect(
            show.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "llvm-profdata", "show", "-b", "--", "c.profdata",
            ])
        #expect(show.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["llvm-profdata", "show", "--", "c.profdata"])
    }

    @Test("Paths with spaces or a leading dash follow the -- that llvm-profdata needs before them")
    func awkwardValues() {
        #expect(
            Self.profdata().merge(["-a.profraw", "My Run.profraw"], output: "My Coverage.profdata").command().arguments == [
                "llvm-profdata", "merge", "--output=My Coverage.profdata", "--", "-a.profraw", "My Run.profraw",
            ])
        #expect(Self.profdata().show("-c.profdata").command().arguments == ["llvm-profdata", "show", "--", "-c.profdata"])
    }

    @Test("Raw values match llvm-profdata help")
    func rawValues() {
        #expect(LLVMProfdataFailureMode.allCases.map(\.rawValue) == ["warn", "any", "all"])
        #expect(LLVMProfdataShowFormat.allCases.map(\.rawValue) == ["text", "json", "yaml"])
    }
}
