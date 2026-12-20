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
            ({ @Sendable in $0.viewReport(path: "a.xcresult") }, ["view", "--report", "a.xcresult"]),
            ({ @Sendable in $0.viewReport(path: "a.xcresult", json: true) }, ["view", "--report", "--json", "a.xcresult"]),
            (
                { @Sendable in $0.viewReport(path: "a.xcresult", scope: .onlyTargets, json: true) },
                ["view", "--report", "--only-targets", "--json", "a.xcresult"]
            ),
            (
                { @Sendable in $0.viewReport(path: "a.xcresult", scope: .filesForTarget("App")) },
                ["view", "--report", "--files-for-target", "App", "a.xcresult"]
            ),
            (
                { @Sendable in $0.viewReport(path: "a.xcresult", scope: .functionsForFile("A.swift")) },
                ["view", "--report", "--functions-for-file", "A.swift", "a.xcresult"]
            ),
            ({ @Sendable in $0.viewArchive(path: "a.xcresult") }, ["view", "--archive", "a.xcresult"]),
            (
                { @Sendable in $0.viewArchive(path: "a.xcresult", scope: .file("/src/A.swift"), json: true) },
                ["view", "--archive", "--file", "/src/A.swift", "--json", "a.xcresult"]
            ),
            ({ @Sendable in $0.viewArchive(path: "a.xcresult", scope: .fileList) }, ["view", "--archive", "--file-list", "a.xcresult"]),
            ({ @Sendable in $0.diff(before: "b.xcresult", after: "a.xcresult") }, ["diff", "b.xcresult", "a.xcresult"]),
            (
                { @Sendable in $0.diff(before: "b.xcresult", after: "a.xcresult", pathEquivalence: "/old,/new", json: true) },
                ["diff", "--json", "--path-equivalence", "/old,/new", "b.xcresult", "a.xcresult"]
            ),
            ({ @Sendable in $0.merge(["r1", "a1", "r2", "a2"]) }, ["merge", "r1", "a1", "r2", "a2"]),
            (
                { @Sendable in $0.merge(["r1", "a1"], outReport: "m.xccovreport", outArchive: "m.xccovarchive") },
                ["merge", "--outReport", "m.xccovreport", "--outArchive", "m.xccovarchive", "r1", "a1"]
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
        let command = Xccov(context: ShellContext(environment: [:]), launcher: .direct(path: "/tools/xccov")).viewReport(path: "a")
            .command()
        #expect(command.executableName == "/tools/xccov")
        #expect(command.arguments == ["view", "--report", "a"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.xccov().merge(["r"]).trailingArguments(["--x"]).viewReport(path: "a").command().arguments == [
                "xccov", "view", "--report", "a",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(
            Self.xccov().custom(["view", "--json", "a.xccovreport"]).command().arguments == ["xccov", "view", "--json", "a.xccovreport"])
        #expect(Self.xccov().custom([]).command().arguments == ["xccov"])
        let view = Self.xccov().viewArchive(path: "a")
        #expect(
            view.trailingArguments(["--debugDescription"]).command().arguments == ["xccov", "view", "--archive", "a", "--debugDescription"])
        #expect(
            view.trailingArguments(["--x"]).trailingArguments(["--y"]).command().arguments == ["xccov", "view", "--archive", "a", "--y"])
        #expect(view.trailingArguments(["--x"]).trailingArguments([]).command().arguments == ["xccov", "view", "--archive", "a"])
    }

    @Test("Empty lists and awkward values stay as given")
    func awkwardValues() {
        #expect(Self.xccov().merge([]).command().arguments == ["xccov", "merge"])
        #expect(
            Self.xccov().viewReport(path: "-My Results.xcresult", scope: .filesForTarget("My App")).command().arguments == [
                "xccov", "view", "--report", "--files-for-target", "My App", "-My Results.xcresult",
            ])
    }

    @Test("The configuration carries over")
    func configuration() {
        let command = Self.xccov().viewReport(path: "a.xcresult")
            .updatingConfiguration { $0.env("A", "1").workingDirectory("/work") }
            .command()
        #expect(command.environmentOverrides == ["A": "1"])
        #expect(command.workingDirectoryOverride == "/work")
    }
}
