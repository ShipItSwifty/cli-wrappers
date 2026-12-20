import Testing

@testable import XcodeMCPProtocol

extension XcodeMCPSchemaConformanceTests {
    static let buildAndTestToolsEntries: [Entry] = [
        Entry { XcodeMCPTools.BuildProject(scope: $0, buildForTesting: true) },
        Entry { XcodeMCPTools.GetBuildLog(scope: $0, glob: "example-glob", pattern: "example-pattern", severity: .remark) },
        Entry { XcodeMCPTools.RunProject(scope: $0, attachDebugger: true) },
        Entry { XcodeMCPTools.StopProject(scope: $0) },
        Entry {
            XcodeMCPTools.GetConsoleOutput(
                scope: $0, contextLines: 2, includeMetadata: true, launchSessionReference: "example-launchSessionReference",
                oslogSeverity: ["example-oslogSeverityItem"], outputType: .stdio, pattern: "example-pattern", tailLimit: 2)
        },
        Entry { XcodeMCPTools.InvokeDebuggerCommand(scope: $0, command: "example-command", timeout: 2) },
        Entry { XcodeMCPTools.RunAllTests(scope: $0) },
        Entry {
            XcodeMCPTools.RunSomeTests(
                scope: $0, tests: [.init(targetName: "example-targetName", testIdentifier: "example-testIdentifier")])
        },
        Entry { XcodeMCPTools.GetTestList(scope: $0) },
        Entry { XcodeMCPTools.XcodeListTestPlans(scope: $0) },
        Entry { XcodeMCPTools.XcodeSwitchTestPlan(scope: $0, testPlanName: "example-testPlanName") },
        Entry { XcodeMCPTools.GetCodeCoverage(scope: $0, files: ["example-file"], symbols: ["example-symbol"], target: "example-target") },
        Entry {
            XcodeMCPTools.XcodeListNavigatorIssues(
                scope: $0, glob: "example-glob", pattern: "example-pattern", severity: "example-severity")
        },
        Entry { XcodeMCPTools.XcodeRefreshCodeIssuesInFile(scope: $0, filePath: "example-filePath") },
        Entry {
            XcodeMCPTools.RunCodeSnippet(
                scope: $0, codeSnippet: "example-codeSnippet", purpose: "example-purpose", sourceFilePath: "example-sourceFilePath",
                timeout: 2)
        },
        Entry { _ in XcodeMCPTools.DocumentationSearch(frameworks: ["example-framework"], query: "example-query") },
    ]

    @Test("Build, run, and test tools: encoded arguments match the tool's inputSchema", arguments: buildAndTestToolsEntries)
    func buildAndTestToolsInput(entry: Entry) throws {
        try Self.checkInput(entry)
    }

    @Test("Build, run, and test tools: instances of the tool's outputSchema decode into Output", arguments: buildAndTestToolsEntries)
    func buildAndTestToolsOutput(entry: Entry) throws {
        try Self.checkOutput(entry)
    }
}
