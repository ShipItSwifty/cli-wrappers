import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPTestingTools")
struct XcodeMCPTestingToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("RunAllTests has its wire name and encodes only the fields that are set")
    func runAllTestsArguments() throws {
        #expect(XcodeMCPTools.RunAllTests.name.rawValue == "RunAllTests")
        #expect(
            try Self.arguments(XcodeMCPTools.RunAllTests(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.RunAllTests(scope: .workspace("ws-1")))
                == ["workspaceIdentifier": "ws-1"])
    }

    @Test("RunAllTests decodes a minimal and a full result")
    func runAllTestsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.RunAllTests.self,
            #"{"counts":{"expectedFailures":3,"failed":3,"notRun":3,"passed":3,"skipped":3,"total":3},"fullSummaryPath":"example","results":[{"displayName":"example","errorMessages":["example"],"identifier":"example","state":"example","targetName":"example"}],"schemeName":"example","summary":"example","totalResults":3,"truncated":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.RunAllTests.self,
            #"{"activeTestPlanName":"example","counts":{"expectedFailures":3,"failed":3,"notRun":3,"passed":3,"skipped":3,"total":3},"fullConsoleLogsPath":"example","fullSummaryPath":"example","message":"example","results":[{"displayName":"example","errorMessages":["example"],"identifier":"example","state":"example","targetName":"example"}],"schemeName":"example","summary":"example","totalResults":3,"truncated":true,"xcresultBundlePath":"example"}"#
        )
        #expect(full.activeTestPlanName != nil)
        #expect(full.fullConsoleLogsPath != nil)
        #expect(full.message != nil)
        #expect(full.xcresultBundlePath != nil)
    }

    @Test("RunSomeTests has its wire name and encodes only the fields that are set")
    func runSomeTestsArguments() throws {
        #expect(XcodeMCPTools.RunSomeTests.name.rawValue == "RunSomeTests")
        #expect(
            try Self.arguments(
                XcodeMCPTools.RunSomeTests(
                    scope: .tab("windowtab1"), tests: [.init(targetName: "example-targetName", testIdentifier: "example-testIdentifier")]))
                == [
                    "tabIdentifier": "windowtab1",
                    "tests": [["targetName": "example-targetName", "testIdentifier": "example-testIdentifier"]],
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.RunSomeTests(
                    scope: .workspace("ws-1"), tests: [.init(targetName: "example-targetName", testIdentifier: "example-testIdentifier")]))
                == [
                    "workspaceIdentifier": "ws-1",
                    "tests": [["targetName": "example-targetName", "testIdentifier": "example-testIdentifier"]],
                ])
    }

    @Test("RunSomeTests decodes a minimal and a full result")
    func runSomeTestsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.RunSomeTests.self,
            #"{"counts":{"expectedFailures":3,"failed":3,"notRun":3,"passed":3,"skipped":3,"total":3},"fullSummaryPath":"example","results":[{"displayName":"example","errorMessages":["example"],"identifier":"example","state":"example","targetName":"example"}],"schemeName":"example","summary":"example","totalResults":3,"truncated":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.RunSomeTests.self,
            #"{"activeTestPlanName":"example","counts":{"expectedFailures":3,"failed":3,"notRun":3,"passed":3,"skipped":3,"total":3},"fullConsoleLogsPath":"example","fullSummaryPath":"example","message":"example","results":[{"displayName":"example","errorMessages":["example"],"identifier":"example","state":"example","targetName":"example"}],"schemeName":"example","summary":"example","totalResults":3,"truncated":true,"xcresultBundlePath":"example"}"#
        )
        #expect(full.activeTestPlanName != nil)
        #expect(full.fullConsoleLogsPath != nil)
        #expect(full.message != nil)
        #expect(full.xcresultBundlePath != nil)
    }

    @Test("GetTestList has its wire name and encodes only the fields that are set")
    func getTestListArguments() throws {
        #expect(XcodeMCPTools.GetTestList.name.rawValue == "GetTestList")
        #expect(
            try Self.arguments(XcodeMCPTools.GetTestList(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.GetTestList(scope: .workspace("ws-1")))
                == ["workspaceIdentifier": "ws-1"])
    }

    @Test("GetTestList decodes a minimal and a full result")
    func getTestListOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetTestList.self,
            #"{"counts":{"disabled":3,"enabled":3,"total":3},"fullTestListPath":"example","schemeName":"example","summary":"example","tests":[{"displayName":"example","identifier":"example","isEnabled":true,"targetName":"example"}],"totalTests":3,"truncated":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.GetTestList.self,
            #"{"activeTestPlanName":"example","counts":{"disabled":3,"enabled":3,"total":3},"fullTestListPath":"example","schemeName":"example","summary":"example","tests":[{"displayName":"example","filePath":"example","identifier":"example","isEnabled":true,"lineNumber":3,"tags":["example"],"targetName":"example"}],"totalTests":3,"truncated":true}"#
        )
        #expect(full.activeTestPlanName != nil)
        #expect(full.tests.first?.filePath != nil)
        #expect(full.tests.first?.lineNumber != nil)
        #expect(full.tests.first?.tags != nil)
    }

    @Test("XcodeListTestPlans has its wire name and encodes only the fields that are set")
    func xcodeListTestPlansArguments() throws {
        #expect(XcodeMCPTools.XcodeListTestPlans.name.rawValue == "XcodeListTestPlans")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeListTestPlans(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeListTestPlans(scope: .workspace("ws-1")))
                == ["workspaceIdentifier": "ws-1"])
    }

    @Test("XcodeListTestPlans decodes a minimal and a full result")
    func xcodeListTestPlansOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeListTestPlans.self,
            #"{"fullTestPlanListPath":"example","message":"example","schemeName":"example","testPlans":[{"isActive":true,"name":"example"}],"totalTestPlans":3,"truncated":true,"usesTestPlans":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.XcodeListTestPlans.self,
            #"{"activeTestPlanName":"example","fullTestPlanListPath":"example","message":"example","schemeName":"example","testPlans":[{"isActive":true,"name":"example","path":"example"}],"totalTestPlans":3,"truncated":true,"usesTestPlans":true}"#
        )
        #expect(full.activeTestPlanName != nil)
        #expect(full.testPlans.first?.path != nil)
    }

    @Test("XcodeSwitchTestPlan has its wire name and encodes only the fields that are set")
    func xcodeSwitchTestPlanArguments() throws {
        #expect(XcodeMCPTools.XcodeSwitchTestPlan.name.rawValue == "XcodeSwitchTestPlan")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeSwitchTestPlan(scope: .tab("windowtab1"), testPlanName: "example-testPlanName"))
                == ["tabIdentifier": "windowtab1", "testPlanName": "example-testPlanName"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeSwitchTestPlan(scope: .workspace("ws-1"), testPlanName: "example-testPlanName"))
                == ["workspaceIdentifier": "ws-1", "testPlanName": "example-testPlanName"])
    }

    @Test("XcodeSwitchTestPlan decodes a minimal and a full result")
    func xcodeSwitchTestPlanOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeSwitchTestPlan.self, #"{"activeTestPlanName":"example","message":"example","schemeName":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeSwitchTestPlan.self,
            #"{"activeTestPlanName":"example","activeTestPlanPath":"example","message":"example","schemeName":"example"}"#
        )
        #expect(full.activeTestPlanPath != nil)
    }

    @Test("GetCodeCoverage has its wire name and encodes only the fields that are set")
    func getCodeCoverageArguments() throws {
        #expect(XcodeMCPTools.GetCodeCoverage.name.rawValue == "GetCodeCoverage")
        #expect(
            try Self.arguments(XcodeMCPTools.GetCodeCoverage(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetCodeCoverage(
                    scope: .workspace("ws-1"), files: ["example-file"], symbols: ["example-symbol"], target: "example-target"))
                == ["workspaceIdentifier": "ws-1", "files": ["example-file"], "symbols": ["example-symbol"], "target": "example-target"])
    }

    @Test("GetCodeCoverage decodes a minimal and a full result")
    func getCodeCoverageOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetCodeCoverage.self,
            #"{"fullReportPath":"example","notFound":["example"],"overallCoverage":0.5,"resultBundlePath":"example","summary":"example","totalFiles":3}"#
        )
        let full = try Self.output(
            XcodeMCPTools.GetCodeCoverage.self,
            #"{"fullReportPath":"example","notFound":["example"],"overallCoverage":0.5,"resultBundlePath":"example","summary":"example","totalFiles":3}"#
        )
        _ = full
    }
}
