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
            ({ @Sendable in $0.testResultsSummary(path: "r", compact: false) }, ["get", "test-results", "summary", "--path=r"]),
            (
                { @Sendable in $0.testResultsSummary(path: "r", compact: true) },
                ["get", "test-results", "summary", "--path=r", "--compact"]
            ),
            ({ @Sendable in $0.testResultsTests(path: "r", compact: false) }, ["get", "test-results", "tests", "--path=r"]),
            (
                { @Sendable in $0.testDetails(testID: "T/a()", path: "r", compact: true) },
                ["get", "test-results", "test-details", "--test-id=T/a()", "--path=r", "--compact"]
            ),
            (
                { @Sendable in $0.testActivities(testID: "T/a()", path: "r", compact: false) },
                ["get", "test-results", "activities", "--test-id=T/a()", "--path=r"]
            ),
            ({ @Sendable in $0.testInsights(path: "r", compact: false) }, ["get", "test-results", "insights", "--path=r"]),
            ({ @Sendable in $0.testMetrics(path: "r", compact: false) }, ["get", "test-results", "metrics", "--path=r"]),
            (
                { @Sendable in $0.testMetrics(path: "r", testID: "T/a()", compact: true) },
                ["get", "test-results", "metrics", "--test-id=T/a()", "--path=r", "--compact"]
            ),
            ({ @Sendable in $0.buildResults(path: "r", compact: false) }, ["get", "build-results", "--path=r"]),
            ({ @Sendable in $0.log(path: "r", compact: false) }, ["get", "log", "--path=r"]),
            (
                { @Sendable in $0.log(path: "r", type: .console, compact: true) },
                ["get", "log", "--type=console", "--path=r", "--compact"]
            ),
            ({ @Sendable in $0.contentAvailability(path: "r", compact: false) }, ["get", "content-availability", "--path=r"]),
            ({ @Sendable in $0.legacyObject(path: "r") }, ["get", "object", "--legacy", "--path=r"]),
            (
                { @Sendable in $0.legacyObject(path: "r", id: "X", format: .json) },
                ["get", "object", "--legacy", "--path=r", "--id=X", "--format=json"]
            ),
            (
                { @Sendable in $0.export(.attachments(), path: "r", outputPath: "out") },
                ["export", "attachments", "--path=r", "--output-path=out"]
            ),
            (
                { @Sendable in $0.export(.attachments(testID: "T/a()", filter: "*.png", onlyFailures: true), path: "r", outputPath: "out")
                },
                [
                    "export", "attachments", "--test-id=T/a()", "--filter=*.png", "--only-failures", "--path=r", "--output-path=out",
                ]
            ),
            (
                { @Sendable in $0.export(.diagnostics, path: "r", outputPath: "out") },
                ["export", "diagnostics", "--path=r", "--output-path=out"]
            ),
            (
                { @Sendable in $0.export(.coverage(), path: "r", outputPath: "out") },
                ["export", "coverage", "--path=r", "--output-path=out"]
            ),
            (
                { @Sendable in $0.export(.coverage(version: 3), path: "r", outputPath: "out") },
                ["export", "coverage", "--version=3", "--path=r", "--output-path=out"]
            ),
            (
                { @Sendable in $0.export(.evaluations(testID: "T", onlyFailures: true), path: "r", outputPath: "out") },
                ["export", "evaluations", "--test-id=T", "--only-failures", "--path=r", "--output-path=out"]
            ),
            (
                { @Sendable in $0.export(.metrics(testID: "T"), path: "r", outputPath: "out") },
                ["export", "metrics", "--test-id=T", "--path=r", "--output-path=out"]
            ),
            ({ @Sendable in $0.merge(["a", "b"], outputPath: "m") }, ["merge", "--output-path=m", "a", "b"]),
            ({ @Sendable in $0.compare(["a"], baselinePath: "b") }, ["compare", "--baseline-path=b", "--", "a"]),
            (
                { @Sendable in $0.compare(["a", "c"], baselinePath: "b", categories: [.analyzerIssues, .summary, .tests]) },
                ["compare", "--baseline-path=b", "--summary", "--tests", "--analyzer-issues", "--", "a", "c"]
            ),
            (
                { @Sendable in $0.compare(["a"], baselinePath: "b", categories: Set(XCResultComparisonCategory.allCases)) },
                [
                    "compare", "--baseline-path=b", "--summary", "--test-failures", "--tests", "--build-warnings",
                    "--analyzer-issues", "--", "a",
                ]
            ),
            ({ @Sendable in $0.metadata(path: "r") }, ["metadata", "get", "--path=r"]),
            (
                { @Sendable in $0.addExternalLocation(path: "r", identifier: "ci", link: "https://ci.example.test/1") },
                ["metadata", "addExternalLocation", "--path=r", "--identifier=ci", "--link=https://ci.example.test/1"]
            ),
            (
                { @Sendable in
                    $0.addExternalLocation(path: "r", identifier: "ci", link: "https://ci.example.test/1", description: "CI run")
                },
                [
                    "metadata", "addExternalLocation", "--path=r", "--identifier=ci", "--link=https://ci.example.test/1",
                    "--description=CI run",
                ]
            ),
            ({ @Sendable in $0.schema(for: .testResultsSummary) }, ["get", "test-results", "summary", "--schema"]),
            ({ @Sendable in $0.schema(for: .compare) }, ["compare", "--schema"]),
            ({ @Sendable in $0.version() }, ["--version"]),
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
        #expect(command.arguments == ["--version"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.tool().merge(["a"], outputPath: "m").trailingArguments(["--x"]).version().command().arguments == [
                "xcresulttool", "--version",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(
            Self.tool().custom(["metadata", "get", "--path=r"]).command().arguments == [
                "xcresulttool", "metadata", "get", "--path=r",
            ])
        #expect(Self.tool().version().custom([]).command().arguments == ["xcresulttool"])
        let summary = Self.tool().testResultsSummary(path: "r", compact: false)
        #expect(
            summary.trailingArguments(["--x", "1"]).command().arguments == [
                "xcresulttool", "get", "test-results", "summary", "--path=r", "--x", "1",
            ])
        #expect(
            summary.trailingArguments(["--a"]).trailingArguments(["--b"]).command().arguments == [
                "xcresulttool", "get", "test-results", "summary", "--path=r", "--b",
            ])
        #expect(
            summary.trailingArguments(["--a"]).trailingArguments([]).command().arguments
                == Self.tool().testResultsSummary(path: "r", compact: false).command().arguments)
    }

    @Test("Empty lists and awkward values stay as given")
    func awkwardValues() {
        #expect(Self.tool().merge([], outputPath: "m").command().arguments == ["xcresulttool", "merge", "--output-path=m"])
        #expect(
            Self.tool().testDetails(testID: "-T/a b()", path: "My Results.xcresult", compact: false).command().arguments == [
                "xcresulttool", "get", "test-results", "test-details", "--test-id=-T/a b()", "--path=My Results.xcresult",
            ])
    }

    @Test(
        "A value that starts with a dash is attached to its option, and merge paths render as they are",
        arguments: [
            ({ @Sendable in $0.testResultsSummary(path: "-r", compact: false) }, ["get", "test-results", "summary", "--path=-r"]),
            (
                { @Sendable in $0.testMetrics(path: "-r", testID: "-t", compact: false) },
                ["get", "test-results", "metrics", "--test-id=-t", "--path=-r"]
            ),
            (
                { @Sendable in $0.testActivities(testID: "-t", path: "-r", compact: false) },
                ["get", "test-results", "activities", "--test-id=-t", "--path=-r"]
            ),
            (
                { @Sendable in $0.legacyObject(path: "-r", id: "-i", format: .raw) },
                ["get", "object", "--legacy", "--path=-r", "--id=-i", "--format=raw"]
            ),
            (
                { @Sendable in $0.export(.attachments(testID: "-t", filter: "-*.png"), path: "-r", outputPath: "-o") },
                ["export", "attachments", "--test-id=-t", "--filter=-*.png", "--path=-r", "--output-path=-o"]
            ),
            ({ @Sendable in $0.merge(["-a", "-b"], outputPath: "-m") }, ["merge", "--output-path=-m", "-a", "-b"]),
            (
                { @Sendable in $0.addExternalLocation(path: "-r", identifier: "-i", link: "-l", description: "-d") },
                ["metadata", "addExternalLocation", "--path=-r", "--identifier=-i", "--link=-l", "--description=-d"]
            ),
        ] as [(@Sendable (XCResultTool) -> XCResultTool, [String])]
    )
    func dashLeadingValues(build: @Sendable (XCResultTool) -> XCResultTool, expected: [String]) {
        #expect(build(Self.tool()).command().arguments == ["xcresulttool"] + expected)
    }

    @Test("Raw values match xcresulttool help")
    func rawValues() {
        #expect(XCResultLogType.allCases.map(\.rawValue) == ["build", "action", "console"])
        #expect(XCResultObjectFormat.allCases.map(\.rawValue) == ["json", "raw"])
        #expect(XCResultExport.attachments() == .attachments(testID: nil, filter: nil, onlyFailures: false))
        #expect(Set([XCResultExport.coverage(), .coverage(version: nil), .diagnostics]).count == 2)
        #expect(
            XCResultComparisonCategory.allCases.map(\.rawValue) == [
                "--summary", "--test-failures", "--tests", "--build-warnings", "--analyzer-issues",
            ])
        #expect(XCResultSchemaCommand.allCases.count == 13)
    }

    @Test(
        "Every schema command names the subcommand xcresulttool help documents --schema on",
        arguments: [
            (XCResultSchemaCommand.testResultsSummary, ["get", "test-results", "summary"]),
            (.testResultsTests, ["get", "test-results", "tests"]),
            (.testDetails, ["get", "test-results", "test-details"]),
            (.testActivities, ["get", "test-results", "activities"]),
            (.testInsights, ["get", "test-results", "insights"]),
            (.testMetrics, ["get", "test-results", "metrics"]),
            (.buildResults, ["get", "build-results"]),
            (.log, ["get", "log"]),
            (.contentAvailability, ["get", "content-availability"]),
            (.exportAttachments, ["export", "attachments"]),
            (.exportEvaluations, ["export", "evaluations"]),
            (.exportMetrics, ["export", "metrics"]),
            (.compare, ["compare"]),
        ]
    )
    func schemaCommands(command: XCResultSchemaCommand, expected: [String]) {
        #expect(command.arguments == expected)
        #expect(Self.tool().schema(for: command).command().arguments == ["xcresulttool"] + expected + ["--schema"])
    }

    @Test(
        "The schema version persists and reaches every operation that accepts it",
        arguments: [
            ({ @Sendable in $0.testResultsSummary(path: "r", compact: false) }, ["get", "test-results", "summary", "--path=r"]),
            ({ @Sendable in $0.testResultsTests(path: "r", compact: false) }, ["get", "test-results", "tests", "--path=r"]),
            (
                { @Sendable in $0.testDetails(testID: "T", path: "r", compact: false) },
                ["get", "test-results", "test-details", "--test-id=T", "--path=r"]
            ),
            (
                { @Sendable in $0.testActivities(testID: "T", path: "r", compact: false) },
                ["get", "test-results", "activities", "--test-id=T", "--path=r"]
            ),
            ({ @Sendable in $0.testInsights(path: "r", compact: false) }, ["get", "test-results", "insights", "--path=r"]),
            ({ @Sendable in $0.testMetrics(path: "r", compact: true) }, ["get", "test-results", "metrics", "--path=r", "--compact"]),
            ({ @Sendable in $0.buildResults(path: "r", compact: false) }, ["get", "build-results", "--path=r"]),
            ({ @Sendable in $0.log(path: "r", type: .action, compact: false) }, ["get", "log", "--type=action", "--path=r"]),
            ({ @Sendable in $0.contentAvailability(path: "r", compact: false) }, ["get", "content-availability", "--path=r"]),
            (
                { @Sendable in $0.export(.attachments(), path: "r", outputPath: "o") },
                ["export", "attachments", "--path=r", "--output-path=o"]
            ),
            (
                { @Sendable in $0.export(.evaluations(), path: "r", outputPath: "o") },
                ["export", "evaluations", "--path=r", "--output-path=o"]
            ),
            (
                { @Sendable in $0.export(.metrics(), path: "r", outputPath: "o") },
                ["export", "metrics", "--path=r", "--output-path=o"]
            ),
            ({ @Sendable in $0.schema(for: .log) }, ["get", "log", "--schema"]),
        ] as [(@Sendable (XCResultTool) -> XCResultTool, [String])]
    )
    func schemaVersionReachesAcceptingOperations(build: @Sendable (XCResultTool) -> XCResultTool, expected: [String]) {
        let before = build(Self.tool().schemaVersion("0.5.0")).command().arguments
        let after = build(Self.tool()).schemaVersion("0.5.0").command().arguments
        #expect(before == ["xcresulttool"] + expected + ["--schema-version=0.5.0"])
        #expect(after == before)
    }

    @Test(
        "The schema version never reaches an operation that does not take it",
        arguments: [
            ({ @Sendable in $0.legacyObject(path: "r") }, ["get", "object", "--legacy", "--path=r"]),
            (
                { @Sendable in $0.export(.diagnostics, path: "r", outputPath: "o") },
                ["export", "diagnostics", "--path=r", "--output-path=o"]
            ),
            (
                { @Sendable in $0.export(.coverage(), path: "r", outputPath: "o") },
                ["export", "coverage", "--path=r", "--output-path=o"]
            ),
            ({ @Sendable in $0.merge(["a", "b"], outputPath: "m") }, ["merge", "--output-path=m", "a", "b"]),
            ({ @Sendable in $0.metadata(path: "r") }, ["metadata", "get", "--path=r"]),
            (
                { @Sendable in $0.addExternalLocation(path: "r", identifier: "i", link: "l") },
                ["metadata", "addExternalLocation", "--path=r", "--identifier=i", "--link=l"]
            ),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.custom(["graph", "--legacy", "--path=r"]) }, ["graph", "--legacy", "--path=r"]),
        ] as [(@Sendable (XCResultTool) -> XCResultTool, [String])]
    )
    func schemaVersionSkipsOtherOperations(build: @Sendable (XCResultTool) -> XCResultTool, expected: [String]) {
        #expect(build(Self.tool().schemaVersion("0.5.0")).command().arguments == ["xcresulttool"] + expected)
    }

    @Test("Setting the schema version twice keeps one, nil removes it, and trailing arguments follow it")
    func schemaVersionSetter() {
        let tool = Self.tool().schemaVersion("0.4.0").schemaVersion("0.5.0").buildResults(path: "r", compact: false)
        #expect(tool.command().arguments == ["xcresulttool", "get", "build-results", "--path=r", "--schema-version=0.5.0"])
        #expect(tool.schemaVersion(nil).command().arguments == ["xcresulttool", "get", "build-results", "--path=r"])
        #expect(
            tool.trailingArguments(["--x"]).command().arguments == [
                "xcresulttool", "get", "build-results", "--path=r", "--schema-version=0.5.0", "--x",
            ])
        #expect(
            tool.metadata(path: "r").buildResults(path: "q", compact: false).command().arguments == [
                "xcresulttool", "get", "build-results", "--path=q", "--schema-version=0.5.0",
            ])
    }

    @Test("compare keeps empty lists and awkward values as given, with its bundles after a --")
    func compareAwkwardValues() {
        #expect(Self.tool().compare([], baselinePath: "b").command().arguments == ["xcresulttool", "compare", "--baseline-path=b"])
        #expect(
            Self.tool().compare(["-My Results.xcresult"], baselinePath: "-Base line.xcresult", categories: [.testFailures])
                .command().arguments == [
                    "xcresulttool", "compare", "--baseline-path=-Base line.xcresult", "--test-failures", "--", "-My Results.xcresult",
                ])
    }

    @Test("compare renders the schema version and trailing arguments before the -- and its bundles")
    func compareSchemaVersionAndTrailingArguments() {
        let before = Self.tool().schemaVersion("0.5.0").compare(["a"], baselinePath: "b").trailingArguments(["--x"])
        let after = Self.tool().compare(["a"], baselinePath: "b").trailingArguments(["--x"]).schemaVersion("0.5.0")
        let expected = ["xcresulttool", "compare", "--baseline-path=b", "--schema-version=0.5.0", "--x", "--", "a"]
        #expect(before.command().arguments == expected)
        #expect(after.command().arguments == expected)
        #expect(before.version().command().arguments == ["xcresulttool", "--version"])
    }
}
