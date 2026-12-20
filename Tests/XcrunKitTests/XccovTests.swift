import SwiftyShell
import Testing

@testable import XcrunKit

@Suite("Xccov")
struct XccovTests {
    private static func xccov() -> Xccov {
        Xccov(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun xccov",
        arguments: [
            ({ @Sendable in $0.viewReport(.resultBundle("a.xcresult")) }, ["view", "--report", "--", "a.xcresult"]),
            ({ @Sendable in $0.viewReport(.resultBundle("a.xcresult"), json: true) }, ["view", "--report", "--json", "--", "a.xcresult"]),
            (
                { @Sendable in $0.viewReport(.resultBundle("a.xcresult"), scope: .onlyTargets, json: true) },
                ["view", "--report", "--only-targets", "--json", "--", "a.xcresult"]
            ),
            (
                { @Sendable in $0.viewReport(.resultBundle("a.xcresult"), scope: .filesForTarget("App")) },
                ["view", "--report", "--files-for-target", "App", "--", "a.xcresult"]
            ),
            (
                { @Sendable in $0.viewReport(.resultBundle("a.xcresult"), scope: .functionsForFile("A.swift")) },
                ["view", "--report", "--functions-for-file", "A.swift", "--", "a.xcresult"]
            ),
            ({ @Sendable in $0.viewArchive(.resultBundle("a.xcresult")) }, ["view", "--archive", "--", "a.xcresult"]),
            (
                { @Sendable in $0.viewArchive(.resultBundle("a.xcresult"), scope: .file("/src/A.swift"), json: true) },
                ["view", "--archive", "--file", "/src/A.swift", "--json", "--", "a.xcresult"]
            ),
            (
                { @Sendable in $0.viewArchive(.resultBundle("a.xcresult"), scope: .fileList) },
                ["view", "--archive", "--file-list", "--", "a.xcresult"]
            ),
            (
                { @Sendable in $0.viewArchive(.resultBundle("a.xcresult"), json: true, debugDescription: true) },
                ["view", "--archive", "--json", "--debugDescription", "--", "a.xcresult"]
            ),
            ({ @Sendable in $0.viewReport(.file("m.xccovreport")) }, ["view", "--", "m.xccovreport"]),
            (
                { @Sendable in $0.viewReport(.file("m.xccovreport"), scope: .filesForTarget("App"), json: true) },
                ["view", "--files-for-target", "App", "--json", "--", "m.xccovreport"]
            ),
            ({ @Sendable in $0.viewArchive(.file("m.xccovarchive")) }, ["view", "--", "m.xccovarchive"]),
            (
                { @Sendable in $0.viewArchive(.file("m.xccovarchive"), scope: .file("/src/A.swift"), json: true) },
                ["view", "--file", "/src/A.swift", "--json", "--", "m.xccovarchive"]
            ),
            (
                { @Sendable in $0.viewArchive(.file("m.xccovarchive"), scope: .fileList, debugDescription: true) },
                ["view", "--file-list", "--debugDescription", "--", "m.xccovarchive"]
            ),
            ({ @Sendable in $0.diff(before: "b.xcresult", after: "a.xcresult") }, ["diff", "--json", "--", "b.xcresult", "a.xcresult"]),
            (
                { @Sendable in $0.diff(before: "b.xcresult", after: "a.xcresult", pathEquivalence: "/old,/new") },
                ["diff", "--json", "--path-equivalence", "/old,/new", "--", "b.xcresult", "a.xcresult"]
            ),
            ({ @Sendable in $0.merge(["r1", "a1", "r2", "a2"]) }, ["merge", "--", "r1", "a1", "r2", "a2"]),
            (
                { @Sendable in $0.merge(["r1", "a1"], outReport: "m.xccovreport", outArchive: "m.xccovarchive") },
                ["merge", "--outReport", "m.xccovreport", "--outArchive", "m.xccovarchive", "--", "r1", "a1"]
            ),
        ] as [(@Sendable (Xccov) -> Xccov, [String])]
    )
    func operations(build: @Sendable (Xccov) -> Xccov, expected: [String]) {
        let command = build(Self.xccov()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["xccov"] + expected)
    }

    @Test("A direct launcher runs xccov's own executable")
    func directLauncher() {
        let command = Xccov(context: ShellContext(environment: [:]), launcher: .direct(path: "/tools/xccov")).viewReport(.resultBundle("a"))
            .command()
        #expect(command.executableName == "/tools/xccov")
        #expect(command.arguments == ["view", "--report", "--", "a"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.xccov().merge(["r"]).trailingArguments(["--x"]).viewReport(.resultBundle("a")).command().arguments == [
                "xccov", "view", "--report", "--", "a",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(
            Self.xccov().custom(["view", "--json", "a.xccovreport"]).command().arguments == ["xccov", "view", "--json", "a.xccovreport"])
        #expect(Self.xccov().custom([]).command().arguments == ["xccov"])
        let view = Self.xccov().viewArchive(.resultBundle("a"))
        #expect(
            view.trailingArguments(["--x", "1"]).command().arguments == ["xccov", "view", "--archive", "--x", "1", "--", "a"])
        #expect(
            view.trailingArguments(["--x"]).trailingArguments(["--y"]).command().arguments == [
                "xccov", "view", "--archive", "--y", "--", "a",
            ])
        #expect(view.trailingArguments(["--x"]).trailingArguments([]).command().arguments == ["xccov", "view", "--archive", "--", "a"])
    }

    @Test("Empty lists and awkward values stay as given")
    func awkwardValues() {
        #expect(Self.xccov().merge([]).command().arguments == ["xccov", "merge"])
        #expect(
            Self.xccov().viewReport(.resultBundle("-My Results.xcresult"), scope: .filesForTarget("-My App")).command().arguments == [
                "xccov", "view", "--report", "--files-for-target", "-My App", "--", "-My Results.xcresult",
            ])
        #expect(
            Self.xccov().viewArchive(.file("-m.xccovarchive"), scope: .file("-A.swift")).command().arguments == [
                "xccov", "view", "--file", "-A.swift", "--", "-m.xccovarchive",
            ])
        #expect(
            Self.xccov().diff(before: "-b.xccovreport", after: "-a.xccovreport", pathEquivalence: "-old,/new").command().arguments == [
                "xccov", "diff", "--json", "--path-equivalence", "-old,/new", "--", "-b.xccovreport", "-a.xccovreport",
            ])
        #expect(
            Self.xccov().merge(["-r1", "-a1"], outReport: "-m.xccovreport").command().arguments == [
                "xccov", "merge", "--outReport", "-m.xccovreport", "--", "-r1", "-a1",
            ])
    }

    @Test("A source exposes the path xccov reads")
    func sourcePaths() {
        #expect(XccovSource.resultBundle("a.xcresult").path == "a.xcresult")
        #expect(XccovSource.file("m.xccovreport").path == "m.xccovreport")
        #expect(Set([XccovSource.file("a"), .resultBundle("a"), .file("a")]).count == 2)
        #expect(
            Self.xccov().viewReport(.file("-My Report.xccovreport")).command().arguments == [
                "xccov", "view", "--", "-My Report.xccovreport",
            ])
    }

    @Test("The configuration carries over")
    func configuration() {
        let command = Self.xccov().viewReport(.resultBundle("a.xcresult"))
            .updatingConfiguration { $0.env("A", "1").workingDirectory("/work") }
            .command()
        #expect(command.environmentOverrides == ["A": "1"])
        #expect(command.workingDirectoryOverride == "/work")
    }
}
