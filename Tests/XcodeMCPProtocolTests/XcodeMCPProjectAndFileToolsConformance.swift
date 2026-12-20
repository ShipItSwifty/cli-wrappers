import Testing

@testable import XcodeMCPProtocol

extension XcodeMCPSchemaConformanceTests {
    static let projectAndFileToolsEntries: [Entry] = [
        Entry {
            XcodeMCPTools.AddEntitlement(
                scope: $0, targetName: "ExampleApp", entitlementKey: "com.apple.security.app-sandbox", value: .stringArray(["a"]),
                projectPath: "/tmp/ExampleApp/ExampleApp.xcodeproj")
        },
        Entry {
            XcodeMCPTools.AddInfoPlist(
                scope: $0, targetName: "ExampleApp", infoPlistKey: "NSCameraUsageDescription", value: .dictionary(json: "{}"),
                projectPath: "/tmp/ExampleApp/ExampleApp.xcodeproj")
        },
        Entry {
            XcodeMCPTools.GetFileCompilerFlags(
                scope: $0, filePath: "example-filePath", targetName: "example-targetName", projectPath: "example-projectPath")
        },
        Entry {
            XcodeMCPTools.UpdateFileCompilerFlags(
                scope: $0, filePath: "example-filePath", targetName: "example-targetName", appendValue: true,
                compilerFlags: "example-compilerFlags", projectPath: "example-projectPath")
        },
        Entry {
            XcodeMCPTools.GetTargetBuildSettings(
                scope: $0, targetName: "example-targetName", buildSettingNames: ["example-buildSettingName"],
                projectPath: "example-projectPath")
        },
        Entry {
            XcodeMCPTools.UpdateTargetBuildSetting(
                scope: $0, buildSettingName: "example-buildSettingName", targetName: "example-targetName", appendValue: true,
                buildSettingValue: "example-buildSettingValue", projectPath: "example-projectPath")
        },
        Entry { _ in
            XcodeMCPTools.XcodeNewProject(
                destinationPath: "example-destinationPath", productName: "example-productName",
                templateIdentifier: "example-templateIdentifier", options: ["k": "v"],
                organizationIdentifier: "example-organizationIdentifier", teamIdentifier: "example-teamIdentifier")
        },
        Entry {
            XcodeMCPTools.XcodeNewTarget(
                scope: $0, productName: "example-productName", templateIdentifier: "example-templateIdentifier",
                embedInAppNamed: "example-embedInAppNamed", options: ["k": "v"], organizationIdentifier: "example-organizationIdentifier",
                projectPath: "example-projectPath")
        },
        Entry { _ in
            XcodeMCPTools.XcodeListTemplates(
                categoryFilter: ["example-categoryFilterItem"], kind: "example-kind", nameFilter: "example-nameFilter",
                platformFilter: ["example-platformFilterItem"], templateIdentifier: "example-templateIdentifier")
        },
        Entry { XcodeMCPTools.XcodeRead(scope: $0, filePath: "example-filePath", limit: 2, offset: 2) },
        Entry { XcodeMCPTools.XcodeWrite(scope: $0, content: "example-content", filePath: "example-filePath") },
        Entry {
            XcodeMCPTools.XcodeUpdate(
                scope: $0, filePath: "example-filePath", newString: "example-newString", oldString: "example-oldString", replaceAll: true)
        },
        Entry { XcodeMCPTools.XcodeRM(scope: $0, path: "example-path", deleteFiles: true, recursive: true) },
        Entry {
            XcodeMCPTools.XcodeMV(
                scope: $0, destinationPath: "example-destinationPath", sourcePath: "example-sourcePath", operation: .move,
                overwriteExisting: true)
        },
        Entry { XcodeMCPTools.XcodeMakeDir(scope: $0, directoryPath: "example-directoryPath", directoryKind: "example-directoryKind") },
        Entry { XcodeMCPTools.XcodeLS(scope: $0, path: "example-path", ignore: ["example-ignoreItem"], recursive: true) },
        Entry { XcodeMCPTools.XcodeGlob(scope: $0, path: "example-path", pattern: "example-pattern") },
        Entry {
            XcodeMCPTools.XcodeGrep(
                scope: $0, pattern: "example-pattern", glob: "example-glob", headLimit: 2, ignoreCase: true, linesAfter: 2, linesBefore: 2,
                linesContext: 2, multiline: true, outputMode: .content, path: "example-path", showLineNumbers: true, type: "example-type")
        },
        Entry { XcodeMCPTools.XcodeGetCurrentFile(scope: $0, includeContent: true, includeSelection: true, limit: 2, offset: 2) },
    ]

    @Test("Project and file tools: encoded arguments match the tool's inputSchema", arguments: projectAndFileToolsEntries)
    func projectAndFileToolsInput(entry: Entry) throws {
        try Self.checkInput(entry)
    }

    @Test("Project and file tools: instances of the tool's outputSchema decode into Output", arguments: projectAndFileToolsEntries)
    func projectAndFileToolsOutput(entry: Entry) throws {
        try Self.checkOutput(entry)
    }
}
