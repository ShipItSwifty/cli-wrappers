import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPDeviceInteractionTools")
struct XcodeMCPDeviceInteractionToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("DeviceInteractionStartSession has its wire name and encodes only the fields that are set")
    func deviceInteractionStartSessionArguments() throws {
        #expect(XcodeMCPTools.DeviceInteractionStartSession.name.rawValue == "DeviceInteractionStartSession")
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionStartSession(
                    deviceIdentifier: "example-deviceIdentifier", sessionIdentifier: "example-sessionIdentifier"))
                == ["deviceIdentifier": "example-deviceIdentifier", "sessionIdentifier": "example-sessionIdentifier"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionStartSession(
                    deviceIdentifier: "example-deviceIdentifier", sessionIdentifier: "example-sessionIdentifier"))
                == ["deviceIdentifier": "example-deviceIdentifier", "sessionIdentifier": "example-sessionIdentifier"])
    }

    @Test("DeviceInteractionStartSession decodes a minimal and a full result")
    func deviceInteractionStartSessionOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.DeviceInteractionStartSession.self,
            #"{"deviceUUID":"example","interactionSessionKey":"example","skillToTrigger":"example","summary":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.DeviceInteractionStartSession.self,
            #"{"deviceUUID":"example","interactionSessionKey":"example","skillToTrigger":"example","summary":"example"}"#
        )
        _ = full
    }

    @Test("DeviceInteractionStartWorkspaceSession has its wire name and encodes only the fields that are set")
    func deviceInteractionStartWorkspaceSessionArguments() throws {
        #expect(XcodeMCPTools.DeviceInteractionStartWorkspaceSession.name.rawValue == "DeviceInteractionStartWorkspaceSession")
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionStartWorkspaceSession(
                    scope: .tab("windowtab1"), sessionIdentifier: "example-sessionIdentifier"))
                == ["tabIdentifier": "windowtab1", "sessionIdentifier": "example-sessionIdentifier"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionStartWorkspaceSession(
                    scope: .workspace("ws-1"), sessionIdentifier: "example-sessionIdentifier", deviceIdentifier: "example-deviceIdentifier")
            )
                == [
                    "workspaceIdentifier": "ws-1", "sessionIdentifier": "example-sessionIdentifier",
                    "deviceIdentifier": "example-deviceIdentifier",
                ])
    }

    @Test("DeviceInteractionStartWorkspaceSession decodes a minimal and a full result")
    func deviceInteractionStartWorkspaceSessionOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.DeviceInteractionStartWorkspaceSession.self,
            #"{"deviceUUID":"example","interactionSessionKey":"example","skillToTrigger":"example","summary":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.DeviceInteractionStartWorkspaceSession.self,
            #"{"deviceUUID":"example","interactionSessionKey":"example","skillToTrigger":"example","summary":"example"}"#
        )
        _ = full
    }

    @Test("DeviceInteractionInstallAndRun has its wire name and encodes only the fields that are set")
    func deviceInteractionInstallAndRunArguments() throws {
        #expect(XcodeMCPTools.DeviceInteractionInstallAndRun.name.rawValue == "DeviceInteractionInstallAndRun")
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionInstallAndRun(
                    scope: .tab("windowtab1"), interactionSessionKey: "example-interactionSessionKey"))
                == ["tabIdentifier": "windowtab1", "interactionSessionKey": "example-interactionSessionKey"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionInstallAndRun(
                    scope: .workspace("ws-1"), interactionSessionKey: "example-interactionSessionKey",
                    commandLineArguments: ["example-commandLineArgument"], environmentVariables: ["k": "v"]))
                == [
                    "workspaceIdentifier": "ws-1", "interactionSessionKey": "example-interactionSessionKey",
                    "commandLineArguments": ["example-commandLineArgument"], "environmentVariables": ["k": "v"],
                ])
    }

    @Test("DeviceInteractionInstallAndRun decodes a minimal and a full result")
    func deviceInteractionInstallAndRunOutput() throws {
        _ = try Self.output(XcodeMCPTools.DeviceInteractionInstallAndRun.self, #"{"userMessage":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.DeviceInteractionInstallAndRun.self,
            #"{"userMessage":"example"}"#
        )
        _ = full
    }

    @Test("DeviceInteractionSynthesize has its wire name and encodes only the fields that are set")
    func deviceInteractionSynthesizeArguments() throws {
        #expect(XcodeMCPTools.DeviceInteractionSynthesize.name.rawValue == "DeviceInteractionSynthesize")
        #expect(
            try Self.arguments(XcodeMCPTools.DeviceInteractionSynthesize(interactSessionKey: "example-interactSessionKey"))
                == ["interactSessionKey": "example-interactSessionKey"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.DeviceInteractionSynthesize(
                    interactSessionKey: "example-interactSessionKey", activationBundleID: "example-activationBundleId",
                    interactionCommand: "example-interactionCommand"))
                == [
                    "interactSessionKey": "example-interactSessionKey", "activationBundleId": "example-activationBundleId",
                    "interactionCommand": "example-interactionCommand",
                ])
    }

    @Test("DeviceInteractionSynthesize decodes a minimal and a full result")
    func deviceInteractionSynthesizeOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.DeviceInteractionSynthesize.self,
            #"{"applicationState":"example","hierarchyPath":"example","logsPath":"example","screenshotPath":"example","thumbnailScreenshotPath":"example"}"#
        )
        let full = try Self.output(
            XcodeMCPTools.DeviceInteractionSynthesize.self,
            #"{"applicationState":"example","hierarchyPath":"example","logsPath":"example","screenshotPath":"example","thumbnailScreenshotPath":"example"}"#
        )
        _ = full
    }

    @Test("DeviceInteractionEndSession has its wire name and encodes only the fields that are set")
    func deviceInteractionEndSessionArguments() throws {
        #expect(XcodeMCPTools.DeviceInteractionEndSession.name.rawValue == "DeviceInteractionEndSession")
        #expect(
            try Self.arguments(XcodeMCPTools.DeviceInteractionEndSession(interactionSessionKey: "example-interactionSessionKey"))
                == ["interactionSessionKey": "example-interactionSessionKey"])
        #expect(
            try Self.arguments(XcodeMCPTools.DeviceInteractionEndSession(interactionSessionKey: "example-interactionSessionKey"))
                == ["interactionSessionKey": "example-interactionSessionKey"])
    }

    @Test("DeviceInteractionEndSession decodes a minimal and a full result")
    func deviceInteractionEndSessionOutput() throws {
        _ = try Self.output(XcodeMCPTools.DeviceInteractionEndSession.self, #"{"userMessage":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.DeviceInteractionEndSession.self,
            #"{"userMessage":"example"}"#
        )
        _ = full
    }
}
