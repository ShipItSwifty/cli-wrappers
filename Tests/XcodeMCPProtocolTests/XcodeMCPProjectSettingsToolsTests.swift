import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPProjectSettingsTools")
struct XcodeMCPProjectSettingsToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("GetFileCompilerFlags has its wire name and encodes only the fields that are set")
    func getFileCompilerFlagsArguments() throws {
        #expect(XcodeMCPTools.GetFileCompilerFlags.name.rawValue == "GetFileCompilerFlags")
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetFileCompilerFlags(
                    scope: .tab("windowtab1"), filePath: "example-filePath", targetName: "example-targetName"))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath", "targetName": "example-targetName"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetFileCompilerFlags(
                    scope: .workspace("ws-1"), filePath: "example-filePath", targetName: "example-targetName",
                    projectPath: "example-projectPath"))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "targetName": "example-targetName",
                    "projectPath": "example-projectPath",
                ])
    }

    @Test("GetFileCompilerFlags decodes a minimal and a full result")
    func getFileCompilerFlagsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetFileCompilerFlags.self, #"{"compilerFlags":"example","filePath":"example","targetName":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.GetFileCompilerFlags.self,
            #"{"compilerFlags":"example","filePath":"example","guidance":"example","targetName":"example","warning":"example"}"#
        )
        #expect(full.guidance != nil)
        #expect(full.warning != nil)
    }

    @Test("UpdateFileCompilerFlags has its wire name and encodes only the fields that are set")
    func updateFileCompilerFlagsArguments() throws {
        #expect(XcodeMCPTools.UpdateFileCompilerFlags.name.rawValue == "UpdateFileCompilerFlags")
        #expect(
            try Self.arguments(
                XcodeMCPTools.UpdateFileCompilerFlags(
                    scope: .tab("windowtab1"), filePath: "example-filePath", targetName: "example-targetName"))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath", "targetName": "example-targetName"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.UpdateFileCompilerFlags(
                    scope: .workspace("ws-1"), filePath: "example-filePath", targetName: "example-targetName", appendValue: true,
                    compilerFlags: "example-compilerFlags", projectPath: "example-projectPath"))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "targetName": "example-targetName", "appendValue": true,
                    "compilerFlags": "example-compilerFlags", "projectPath": "example-projectPath",
                ])
    }

    @Test("UpdateFileCompilerFlags decodes a minimal and a full result")
    func updateFileCompilerFlagsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.UpdateFileCompilerFlags.self,
            #"{"compilerFlags":"example","filePath":"example","previousFlags":"example","targetName":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.UpdateFileCompilerFlags.self,
            #"{"compilerFlags":"example","filePath":"example","guidance":"example","previousFlags":"example","targetName":"example","warning":"example"}"#
        )
        #expect(full.guidance != nil)
        #expect(full.warning != nil)
    }

    @Test("GetTargetBuildSettings has its wire name and encodes only the fields that are set")
    func getTargetBuildSettingsArguments() throws {
        #expect(XcodeMCPTools.GetTargetBuildSettings.name.rawValue == "GetTargetBuildSettings")
        #expect(
            try Self.arguments(XcodeMCPTools.GetTargetBuildSettings(scope: .tab("windowtab1"), targetName: "example-targetName"))
                == ["tabIdentifier": "windowtab1", "targetName": "example-targetName"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.GetTargetBuildSettings(
                    scope: .workspace("ws-1"), targetName: "example-targetName", buildSettingNames: ["example-buildSettingName"],
                    projectPath: "example-projectPath"))
                == [
                    "workspaceIdentifier": "ws-1", "targetName": "example-targetName", "buildSettingNames": ["example-buildSettingName"],
                    "projectPath": "example-projectPath",
                ])
    }

    @Test("GetTargetBuildSettings decodes a minimal and a full result")
    func getTargetBuildSettingsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.GetTargetBuildSettings.self, #"{"buildSettings":[{"k":1}],"notFound":["example"],"targetName":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.GetTargetBuildSettings.self,
            #"{"buildSettings":[{"k":1}],"notFound":["example"],"targetName":"example"}"#
        )
        _ = full
    }

    @Test("UpdateTargetBuildSetting has its wire name and encodes only the fields that are set")
    func updateTargetBuildSettingArguments() throws {
        #expect(XcodeMCPTools.UpdateTargetBuildSetting.name.rawValue == "UpdateTargetBuildSetting")
        #expect(
            try Self.arguments(
                XcodeMCPTools.UpdateTargetBuildSetting(
                    scope: .tab("windowtab1"), buildSettingName: "example-buildSettingName", targetName: "example-targetName"))
                == ["tabIdentifier": "windowtab1", "buildSettingName": "example-buildSettingName", "targetName": "example-targetName"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.UpdateTargetBuildSetting(
                    scope: .workspace("ws-1"), buildSettingName: "example-buildSettingName", targetName: "example-targetName",
                    appendValue: true, buildSettingValue: "example-buildSettingValue", projectPath: "example-projectPath"))
                == [
                    "workspaceIdentifier": "ws-1", "buildSettingName": "example-buildSettingName", "targetName": "example-targetName",
                    "appendValue": true, "buildSettingValue": "example-buildSettingValue", "projectPath": "example-projectPath",
                ])
    }

    @Test("UpdateTargetBuildSetting decodes a minimal and a full result")
    func updateTargetBuildSettingOutput() throws {
        _ = try Self.output(XcodeMCPTools.UpdateTargetBuildSetting.self, #"{}"#)
        let full = try Self.output(
            XcodeMCPTools.UpdateTargetBuildSetting.self,
            #"{}"#
        )
        _ = full
    }

    @Test("XcodeNewProject has its wire name and encodes only the fields that are set")
    func xcodeNewProjectArguments() throws {
        #expect(XcodeMCPTools.XcodeNewProject.name.rawValue == "XcodeNewProject")
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeNewProject(
                    destinationPath: "example-destinationPath", productName: "example-productName",
                    templateIdentifier: "example-templateIdentifier"))
                == [
                    "destinationPath": "example-destinationPath", "productName": "example-productName",
                    "templateIdentifier": "example-templateIdentifier",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeNewProject(
                    destinationPath: "example-destinationPath", productName: "example-productName",
                    templateIdentifier: "example-templateIdentifier", options: ["k": "v"],
                    organizationIdentifier: "example-organizationIdentifier", teamIdentifier: "example-teamIdentifier"))
                == [
                    "destinationPath": "example-destinationPath", "productName": "example-productName",
                    "templateIdentifier": "example-templateIdentifier", "options": ["k": "v"],
                    "organizationIdentifier": "example-organizationIdentifier", "teamIdentifier": "example-teamIdentifier",
                ])
    }

    @Test("XcodeNewProject decodes a minimal and a full result")
    func xcodeNewProjectOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeNewProject.self, #"{"createdTargets":["example"],"projectPath":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeNewProject.self,
            #"{"createdTargets":["example"],"projectPath":"example"}"#
        )
        _ = full
    }

    @Test("XcodeNewTarget has its wire name and encodes only the fields that are set")
    func xcodeNewTargetArguments() throws {
        #expect(XcodeMCPTools.XcodeNewTarget.name.rawValue == "XcodeNewTarget")
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeNewTarget(
                    scope: .tab("windowtab1"), productName: "example-productName", templateIdentifier: "example-templateIdentifier"))
                == [
                    "tabIdentifier": "windowtab1", "productName": "example-productName", "templateIdentifier": "example-templateIdentifier",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeNewTarget(
                    scope: .workspace("ws-1"), productName: "example-productName", templateIdentifier: "example-templateIdentifier",
                    embedInAppNamed: "example-embedInAppNamed", options: ["k": "v"],
                    organizationIdentifier: "example-organizationIdentifier", projectPath: "example-projectPath"))
                == [
                    "workspaceIdentifier": "ws-1", "productName": "example-productName", "templateIdentifier": "example-templateIdentifier",
                    "embedInAppNamed": "example-embedInAppNamed", "options": ["k": "v"],
                    "organizationIdentifier": "example-organizationIdentifier", "projectPath": "example-projectPath",
                ])
    }

    @Test("XcodeNewTarget decodes a minimal and a full result")
    func xcodeNewTargetOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeNewTarget.self, #"{"additionalTargetsCreated":["example"],"targetName":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeNewTarget.self,
            #"{"activeSchemeName":"example","additionalTargetsCreated":["example"],"containingProjectPath":"example","primaryFilePath":"example","targetGroupPath":"example","targetName":"example"}"#
        )
        #expect(full.activeSchemeName != nil)
        #expect(full.containingProjectPath != nil)
        #expect(full.primaryFilePath != nil)
        #expect(full.targetGroupPath != nil)
    }

    @Test("XcodeListTemplates has its wire name and encodes only the fields that are set")
    func xcodeListTemplatesArguments() throws {
        #expect(XcodeMCPTools.XcodeListTemplates.name.rawValue == "XcodeListTemplates")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeListTemplates())
                == [:])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeListTemplates(
                    categoryFilter: ["example-categoryFilterItem"], kind: "example-kind", nameFilter: "example-nameFilter",
                    platformFilter: ["example-platformFilterItem"], templateIdentifier: "example-templateIdentifier"))
                == [
                    "categoryFilter": ["example-categoryFilterItem"], "kind": "example-kind", "nameFilter": "example-nameFilter",
                    "platformFilter": ["example-platformFilterItem"], "templateIdentifier": "example-templateIdentifier",
                ])
    }

    @Test("XcodeListTemplates decodes a minimal and a full result")
    func xcodeListTemplatesOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeListTemplates.self,
            #"{"fullTemplateListPath":"example","templates":[{"identifier":"example","isMultiPlatform":true,"isPlatformGeneric":true,"options":[{"identifier":"example","type":"example"}],"platforms":["example"],"templateCategory":"example","templateName":"example"}],"totalTemplates":3,"truncated":true}"#
        )
        let full = try Self.output(
            XcodeMCPTools.XcodeListTemplates.self,
            #"{"fullTemplateListPath":"example","message":"example","templates":[{"identifier":"example","isMultiPlatform":true,"isPlatformGeneric":true,"options":[{"defaultValue":"example","identifier":"example","name":"example","possibleValues":["example"],"type":"example"}],"platforms":["example"],"summary":"example","templateCategory":"example","templateName":"example"}],"totalTemplates":3,"truncated":true}"#
        )
        #expect(full.message != nil)
        #expect(full.templates.first?.options.first?.defaultValue != nil)
        #expect(full.templates.first?.options.first?.name != nil)
        #expect(full.templates.first?.options.first?.possibleValues != nil)
        #expect(full.templates.first?.summary != nil)
    }
}
