import Foundation
import SwiftyShell
import Testing

@testable import XcrunKit

@Suite("XCResultTool")
struct XCResultToolTests {
    private static func tool() -> XCResultTool {
        XCResultTool(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun xcresulttool",
        arguments: [
            ({ @Sendable in $0.testResultsSummary(path: "r") }, ["get", "test-results", "summary", "--path", "r"]),
            (
                { @Sendable in $0.testResultsSummary(path: "r", compact: true) },
                ["get", "test-results", "summary", "--path", "r", "--compact"]
            ),
            ({ @Sendable in $0.testResultsTests(path: "r") }, ["get", "test-results", "tests", "--path", "r"]),
            (
                { @Sendable in $0.testDetails(testID: "T/a()", path: "r", compact: true) },
                ["get", "test-results", "test-details", "--test-id", "T/a()", "--path", "r", "--compact"]
            ),
            (
                { @Sendable in $0.testActivities(testID: "T/a()", path: "r") },
                ["get", "test-results", "activities", "--test-id", "T/a()", "--path", "r"]
            ),
            ({ @Sendable in $0.testInsights(path: "r") }, ["get", "test-results", "insights", "--path", "r"]),
            ({ @Sendable in $0.testMetrics(path: "r") }, ["get", "test-results", "metrics", "--path", "r"]),
            (
                { @Sendable in $0.testMetrics(path: "r", testID: "T/a()", compact: true) },
                ["get", "test-results", "metrics", "--test-id", "T/a()", "--path", "r", "--compact"]
            ),
            ({ @Sendable in $0.buildResults(path: "r") }, ["get", "build-results", "--path", "r"]),
            ({ @Sendable in $0.log(path: "r") }, ["get", "log", "--path", "r"]),
            (
                { @Sendable in $0.log(path: "r", type: .console, compact: true) },
                ["get", "log", "--type", "console", "--path", "r", "--compact"]
            ),
            ({ @Sendable in $0.contentAvailability(path: "r") }, ["get", "content-availability", "--path", "r"]),
            ({ @Sendable in $0.legacyObject(path: "r") }, ["get", "object", "--legacy", "--path", "r"]),
            (
                { @Sendable in $0.legacyObject(path: "r", id: "X", format: .json) },
                ["get", "object", "--legacy", "--path", "r", "--id", "X", "--format", "json"]
            ),
            (
                { @Sendable in $0.export(.attachments(), path: "r", outputPath: "out") },
                ["export", "attachments", "--path", "r", "--output-path", "out"]
            ),
            (
                { @Sendable in $0.export(.attachments(testID: "T/a()", filter: "*.png", onlyFailures: true), path: "r", outputPath: "out")
                },
                [
                    "export", "attachments", "--test-id", "T/a()", "--filter", "*.png", "--only-failures", "--path", "r", "--output-path",
                    "out",
                ]
            ),
            (
                { @Sendable in $0.export(.diagnostics, path: "r", outputPath: "out") },
                ["export", "diagnostics", "--path", "r", "--output-path", "out"]
            ),
            (
                { @Sendable in $0.export(.coverage, path: "r", outputPath: "out") },
                ["export", "coverage", "--path", "r", "--output-path", "out"]
            ),
            (
                { @Sendable in $0.export(.evaluations(testID: "T", onlyFailures: true), path: "r", outputPath: "out") },
                ["export", "evaluations", "--test-id", "T", "--only-failures", "--path", "r", "--output-path", "out"]
            ),
            (
                { @Sendable in $0.export(.metrics(testID: "T"), path: "r", outputPath: "out") },
                ["export", "metrics", "--test-id", "T", "--path", "r", "--output-path", "out"]
            ),
            ({ @Sendable in $0.merge(["a", "b"], outputPath: "m") }, ["merge", "--output-path", "m", "a", "b"]),
            ({ @Sendable in $0.version() }, ["version"]),
        ] as [(@Sendable (XCResultTool) -> XCResultTool, [String])]
    )
    func operations(build: @Sendable (XCResultTool) -> XCResultTool, expected: [String]) {
        let command = build(Self.tool()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["xcresulttool"] + expected)
    }

    @Test("A direct launcher runs xcresulttool's own executable")
    func directLauncher() {
        let command = XCResultTool(context: ShellContext(environment: [:]), launcher: .direct(path: "/tools/xcresulttool"))
            .version()
            .command()
        #expect(command.executableName == "/tools/xcresulttool")
        #expect(command.arguments == ["version"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.tool().merge(["a"], outputPath: "m").trailingArguments(["--x"]).version().command().arguments == [
                "xcresulttool", "version",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(
            Self.tool().custom(["metadata", "get", "--path", "r"]).command().arguments == [
                "xcresulttool", "metadata", "get", "--path", "r",
            ])
        #expect(Self.tool().version().custom([]).command().arguments == ["xcresulttool"])
        let summary = Self.tool().testResultsSummary(path: "r")
        #expect(
            summary.trailingArguments(["--schema-version", "0.5.0"]).command().arguments == [
                "xcresulttool", "get", "test-results", "summary", "--path", "r", "--schema-version", "0.5.0",
            ])
        #expect(
            summary.trailingArguments(["--a"]).trailingArguments(["--schema"]).command().arguments == [
                "xcresulttool", "get", "test-results", "summary", "--path", "r", "--schema",
            ])
        #expect(
            summary.trailingArguments(["--a"]).trailingArguments([]).command().arguments
                == Self.tool().testResultsSummary(path: "r").command().arguments)
    }

    @Test("Empty lists and awkward values stay as given")
    func awkwardValues() {
        #expect(Self.tool().merge([], outputPath: "m").command().arguments == ["xcresulttool", "merge", "--output-path", "m"])
        #expect(
            Self.tool().testDetails(testID: "-T/a b()", path: "My Results.xcresult").command().arguments == [
                "xcresulttool", "get", "test-results", "test-details", "--test-id", "-T/a b()", "--path", "My Results.xcresult",
            ])
    }

    @Test("Raw values match xcresulttool help")
    func rawValues() {
        #expect(XCResultLogType.allCases.map(\.rawValue) == ["build", "action", "console"])
        #expect(XCResultObjectFormat.allCases.map(\.rawValue) == ["json", "raw"])
        #expect(XCResultExport.attachments() == .attachments(testID: nil, filter: nil, onlyFailures: false))
        #expect(Set([XCResultExport.coverage, .coverage, .diagnostics]).count == 2)
    }
}
