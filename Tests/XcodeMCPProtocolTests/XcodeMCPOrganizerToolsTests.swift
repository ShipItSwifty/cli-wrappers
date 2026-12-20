import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPOrganizerTools")
struct XcodeMCPOrganizerToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("GetTopCrashIssues has its wire name and encodes only the fields that are set")
    func getTopCrashIssuesArguments() throws {
        #expect(XcodeMCPTools.GetTopCrashIssues.name.rawValue == "GetTopCrashIssues")
        #expect(
            try Self.arguments(XcodeMCPTools.GetTopCrashIssues(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetTopCrashIssues(
                    scope: .workspace("ws-1"), appVersion: "example-app_version", bundleID: "example-bundle_id", count: 2, isBeta: true,
                    platform: "example-platform"))
                == [
                    "workspaceIdentifier": "ws-1", "app_version": "example-app_version", "bundle_id": "example-bundle_id", "count": 2,
                    "is_beta": true, "platform": "example-platform",
                ])
    }

    @Test("GetTopCrashIssues decodes a minimal and a full result")
    func getTopCrashIssuesOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetTopCrashIssues.self, #"{"bundleId":"example","data":"example","message":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.GetTopCrashIssues.self,
            #"{"appVersion":"example","bundleId":"example","data":"example","message":"example","success":true}"#
        )
        #expect(full.appVersion != nil)
    }

    @Test("GetCrashIssueLogs has its wire name and encodes only the fields that are set")
    func getCrashIssueLogsArguments() throws {
        #expect(XcodeMCPTools.GetCrashIssueLogs.name.rawValue == "GetCrashIssueLogs")
        #expect(
            try Self.arguments(XcodeMCPTools.GetCrashIssueLogs(scope: .tab("windowtab1"), signatureName: "example-signature_name"))
                == ["tabIdentifier": "windowtab1", "signature_name": "example-signature_name"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetCrashIssueLogs(
                    scope: .workspace("ws-1"), signatureName: "example-signature_name", appVersion: "example-app_version",
                    bundleID: "example-bundle_id", isBeta: true, platform: "example-platform"))
                == [
                    "workspaceIdentifier": "ws-1", "signature_name": "example-signature_name", "app_version": "example-app_version",
                    "bundle_id": "example-bundle_id", "is_beta": true, "platform": "example-platform",
                ])
    }

    @Test("GetCrashIssueLogs decodes a minimal and a full result")
    func getCrashIssueLogsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetCrashIssueLogs.self,
            #"{"bundleId":"example","data":"example","message":"example","signatureName":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.GetCrashIssueLogs.self,
            #"{"appVersion":"example","bundleId":"example","data":"example","message":"example","signatureName":"example","success":true}"#
        )
        #expect(full.appVersion != nil)
    }

    @Test("GetTopFieldPerformanceIssues has its wire name and encodes only the fields that are set")
    func getTopFieldPerformanceIssuesArguments() throws {
        #expect(XcodeMCPTools.GetTopFieldPerformanceIssues.name.rawValue == "GetTopFieldPerformanceIssues")
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetTopFieldPerformanceIssues(scope: .tab("windowtab1"), diagnosticType: "example-diagnostic_type"))
                == ["tabIdentifier": "windowtab1", "diagnostic_type": "example-diagnostic_type"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetTopFieldPerformanceIssues(
                    scope: .workspace("ws-1"), diagnosticType: "example-diagnostic_type", appVersion: "example-app_version",
                    bundleID: "example-bundle_id", isBeta: true, platform: "example-platform"))
                == [
                    "workspaceIdentifier": "ws-1", "diagnostic_type": "example-diagnostic_type", "app_version": "example-app_version",
                    "bundle_id": "example-bundle_id", "is_beta": true, "platform": "example-platform",
                ])
    }

    @Test("GetTopFieldPerformanceIssues decodes a minimal and a full result")
    func getTopFieldPerformanceIssuesOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetTopFieldPerformanceIssues.self,
            #"{"bundleId":"example","data":"example","diagnosticType":"example","message":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.GetTopFieldPerformanceIssues.self,
            #"{"appVersion":"example","availableVersions":[{"k":1}],"bundleId":"example","data":"example","diagnosticType":"example","message":"example","success":true}"#
        )
        #expect(full.appVersion != nil)
        #expect(full.availableVersions != nil)
    }

    @Test("GetFieldPerformanceIssueLogs has its wire name and encodes only the fields that are set")
    func getFieldPerformanceIssueLogsArguments() throws {
        #expect(XcodeMCPTools.GetFieldPerformanceIssueLogs.name.rawValue == "GetFieldPerformanceIssueLogs")
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetFieldPerformanceIssueLogs(
                    scope: .tab("windowtab1"), appVersion: "example-app_version", diagnosticType: "example-diagnostic_type",
                    signatureName: "example-signature_name"))
                == [
                    "tabIdentifier": "windowtab1", "app_version": "example-app_version", "diagnostic_type": "example-diagnostic_type",
                    "signature_name": "example-signature_name",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetFieldPerformanceIssueLogs(
                    scope: .workspace("ws-1"), appVersion: "example-app_version", diagnosticType: "example-diagnostic_type",
                    signatureName: "example-signature_name", bundleID: "example-bundle_id", isBeta: true, platform: "example-platform"))
                == [
                    "workspaceIdentifier": "ws-1", "app_version": "example-app_version", "diagnostic_type": "example-diagnostic_type",
                    "signature_name": "example-signature_name", "bundle_id": "example-bundle_id", "is_beta": true,
                    "platform": "example-platform",
                ])
    }

    @Test("GetFieldPerformanceIssueLogs decodes a minimal and a full result")
    func getFieldPerformanceIssueLogsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetFieldPerformanceIssueLogs.self,
            #"{"appVersion":"example","bundleId":"example","data":"example","diagnosticType":"example","message":"example","signatureName":"example","success":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.GetFieldPerformanceIssueLogs.self,
            #"{"appVersion":"example","bundleId":"example","data":"example","diagnosticType":"example","message":"example","signatureName":"example","success":true}"#
        )
        _ = full
    }

    @Test("XcodeMessageSend has its wire name and encodes only the fields that are set")
    func xcodeMessageSendArguments() throws {
        #expect(XcodeMCPTools.XcodeMessageSend.name.rawValue == "XcodeMessageSend")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeMessageSend(workspaceIdentifier: "id-1", message: "example-message"))
                == ["workspaceIdentifier": "id-1", "message": "example-message"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeMessageSend(workspaceIdentifier: "id-1", message: "example-message", params: ["k": "v"]))
                == ["workspaceIdentifier": "id-1", "message": "example-message", "params": ["k": "v"]])
    }

    @Test("XcodeMessageSend decodes a minimal and a full result")
    func xcodeMessageSendOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeMessageSend.self, #"{}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeMessageSend.self,
            #"{"error":"example","response":{"k":"v"}}"#
        )
        #expect(full.error != nil)
        #expect(full.response != nil)
    }
}
