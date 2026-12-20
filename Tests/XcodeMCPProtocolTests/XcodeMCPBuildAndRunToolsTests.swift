import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPBuildAndRunTools")
struct XcodeMCPBuildAndRunToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("BuildProject has its wire name and encodes only the fields that are set")
    func buildProjectArguments() throws {
        #expect(XcodeMCPTools.BuildProject.name.rawValue == "BuildProject")
        #expect(
            try Self.arguments(XcodeMCPTools.BuildProject(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.BuildProject(scope: .workspace("ws-1"), buildForTesting: true))
                == ["workspaceIdentifier": "ws-1", "buildForTesting": true])
    }

    @Test("BuildProject decodes a minimal and a full result")
    func buildProjectOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.BuildProject.self,
            #"{"buildResult":"example","errors":[{"classification":"example","message":"example"}],"fullLogPath":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.BuildProject.self,
            #"{"buildResult":"example","elapsedTime":0.5,"errors":[{"classification":"example","filePath":"example","lineNumber":3,"message":"example"}],"fullLogPath":"example"}"#
        )
        #expect(full.elapsedTime != nil)
    }

    @Test("GetBuildLog has its wire name and encodes only the fields that are set")
    func getBuildLogArguments() throws {
        #expect(XcodeMCPTools.GetBuildLog.name.rawValue == "GetBuildLog")
        #expect(
            try Self.arguments(XcodeMCPTools.GetBuildLog(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetBuildLog(scope: .workspace("ws-1"), glob: "example-glob", pattern: "example-pattern", severity: .remark))
                == ["workspaceIdentifier": "ws-1", "glob": "example-glob", "pattern": "example-pattern", "severity": "remark"])
    }

    @Test("GetBuildLog decodes a minimal and a full result")
    func getBuildLogOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetBuildLog.self,
            #"{"buildIsRunning":true,"buildLogEntries":[{"emittedIssues":[{"message":"example","severity":"example"}]}],"buildResult":"example","fullLogPath":"example","totalFound":3,"truncated":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.GetBuildLog.self,
            #"{"buildIsRunning":true,"buildLogEntries":[{"buildTask":"example","emittedIssues":[{"line":3,"message":"example","path":"example","severity":"example"}]}],"buildResult":"example","fullLogPath":"example","message":"example","totalFound":3,"truncated":true}"#
        )
        #expect(full.buildLogEntries.first?.buildTask != nil)
        #expect(full.buildLogEntries.first?.emittedIssues.first?.line != nil)
        #expect(full.buildLogEntries.first?.emittedIssues.first?.path != nil)
        #expect(full.message != nil)
    }

    @Test("RunProject has its wire name and encodes only the fields that are set")
    func runProjectArguments() throws {
        #expect(XcodeMCPTools.RunProject.name.rawValue == "RunProject")
        #expect(
            try Self.arguments(XcodeMCPTools.RunProject(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.RunProject(scope: .workspace("ws-1"), attachDebugger: true))
                == ["workspaceIdentifier": "ws-1", "attachDebugger": true])
    }

    @Test("RunProject decodes a minimal and a full result")
    func runProjectOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.RunProject.self,
            #"{"buildErrors":[{"classification":"example","message":"example"}],"fullLogPath":"example","runResult":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.RunProject.self,
            #"{"buildErrors":[{"classification":"example","filePath":"example","lineNumber":3,"message":"example"}],"elapsedTime":0.5,"fullLogPath":"example","launchSessionReference":"example","processIdentifier":3,"runResult":"example"}"#
        )
        #expect(full.elapsedTime != nil)
        #expect(full.launchSessionReference != nil)
        #expect(full.processIdentifier != nil)
    }

    @Test("StopProject has its wire name and encodes only the fields that are set")
    func stopProjectArguments() throws {
        #expect(XcodeMCPTools.StopProject.name.rawValue == "StopProject")
        #expect(
            try Self.arguments(XcodeMCPTools.StopProject(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.StopProject(scope: .workspace("ws-1")))
                == ["workspaceIdentifier": "ws-1"])
    }

    @Test("StopProject decodes a minimal and a full result")
    func stopProjectOutput() throws {
        _ = try Self.output(XcodeMCPTools.StopProject.self, #"{"stopResult":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.StopProject.self,
            #"{"processIdentifier":3,"stopResult":"example"}"#
        )
        #expect(full.processIdentifier != nil)
    }

    @Test("GetConsoleOutput has its wire name and encodes only the fields that are set")
    func getConsoleOutputArguments() throws {
        #expect(XcodeMCPTools.GetConsoleOutput.name.rawValue == "GetConsoleOutput")
        #expect(
            try Self.arguments(XcodeMCPTools.GetConsoleOutput(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetConsoleOutput(
                    scope: .workspace("ws-1"), contextLines: 2, includeMetadata: true,
                    launchSessionReference: "example-launchSessionReference", oslogSeverity: ["example-oslogSeverityItem"],
                    outputType: .stdio, pattern: "example-pattern", tailLimit: 2))
                == [
                    "workspaceIdentifier": "ws-1", "contextLines": 2, "includeMetadata": true,
                    "launchSessionReference": "example-launchSessionReference", "oslogSeverity": ["example-oslogSeverityItem"],
                    "outputType": "stdio", "pattern": "example-pattern", "tailLimit": 2,
                ])
    }

    @Test("GetConsoleOutput decodes a minimal and a full result")
    func getConsoleOutputOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetConsoleOutput.self,
            #"{"launchSessionInfo":"example","totalCount":3,"truncated":true,"units":[{"content":"example","kind":"example","timestamp":0.5}]}"#
        )
        let full = try Self.output(
            XcodeMCPTools.GetConsoleOutput.self,
            #"{"launchSessionInfo":"example","totalCount":3,"truncated":true,"units":[{"content":"example","kind":"example","metadata":{"category":"example","format":"example","library":"example","messageType":"example","pid":3,"processName":"example","senderFunctionName":"example","senderImagePath":"example","senderImageUUID":"example","senderSourceLine":3,"senderSourcePath":"example","sessionUUID":"example","subsystem":"example","tid":3,"timestamp":"example"},"severity":"example","timestamp":0.5}]}"#
        )
        #expect(full.units.first?.metadata != nil)
        #expect(full.units.first?.metadata?.category != nil)
        #expect(full.units.first?.metadata?.format != nil)
        #expect(full.units.first?.metadata?.library != nil)
        #expect(full.units.first?.metadata?.messageType != nil)
        #expect(full.units.first?.metadata?.processName != nil)
        #expect(full.units.first?.metadata?.senderFunctionName != nil)
        #expect(full.units.first?.metadata?.senderImagePath != nil)
        #expect(full.units.first?.metadata?.senderImageUUID != nil)
        #expect(full.units.first?.metadata?.senderSourceLine != nil)
        #expect(full.units.first?.metadata?.senderSourcePath != nil)
        #expect(full.units.first?.metadata?.sessionUUID != nil)
        #expect(full.units.first?.metadata?.subsystem != nil)
        #expect(full.units.first?.metadata?.timestamp != nil)
        #expect(full.units.first?.severity != nil)
    }

    @Test("InvokeDebuggerCommand has its wire name and encodes only the fields that are set")
    func invokeDebuggerCommandArguments() throws {
        #expect(XcodeMCPTools.InvokeDebuggerCommand.name.rawValue == "InvokeDebuggerCommand")
        #expect(
            try Self.arguments(XcodeMCPTools.InvokeDebuggerCommand(scope: .tab("windowtab1"), command: "example-command"))
                == ["tabIdentifier": "windowtab1", "command": "example-command"])
        #expect(
            try Self.arguments(XcodeMCPTools.InvokeDebuggerCommand(scope: .workspace("ws-1"), command: "example-command", timeout: 2))
                == ["workspaceIdentifier": "ws-1", "command": "example-command", "timeout": 2])
    }

    @Test("InvokeDebuggerCommand decodes a minimal and a full result")
    func invokeDebuggerCommandOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.InvokeDebuggerCommand.self, #"{"debugSessionActive":true,"isWaitingForMore":true,"output":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.InvokeDebuggerCommand.self,
            #"{"debugSessionActive":true,"isWaitingForMore":true,"output":"example","processIdentifier":3}"#
        )
        #expect(full.processIdentifier != nil)
    }
}
