import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPTools")
struct XcodeMCPToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("The tool-name catalog has the 62 Xcode 27.3 names, sorted and unique")
    func toolNames() throws {
        let names = XcodeMCPToolName.allKnown.map(\.rawValue)
        #expect(names.count == 62)
        #expect(Set(names).count == 62)
        #expect(names == names.sorted())
        #expect(XcodeMCPToolName.renderPreview.rawValue == "RenderPreview")
        #expect(XcodeMCPToolName.xcodeRM.rawValue == "XcodeRM")
        #expect(try MCPJSONValue(encoding: XcodeMCPToolName("Future")) == "Future")
    }

    @Test("Scopes encode exactly one identifier key")
    func scopes() throws {
        #expect(try MCPJSONValue(encoding: XcodeMCPScope.tab("windowtab1")) == ["tabIdentifier": "windowtab1"])
        #expect(try MCPJSONValue(encoding: XcodeMCPScope.workspace("ws-1")) == ["workspaceIdentifier": "ws-1"])
        #expect(XcodeMCPScope.tab("a").key == "tabIdentifier")
        #expect(XcodeMCPScope.workspace("b").identifier == "b")
    }

    @Test("Each typed tool has its wire name")
    func names() {
        #expect(XcodeMCPTools.RenderPreview.name == .renderPreview)
        #expect(XcodeMCPTools.XcodeListWindows.name.rawValue == "XcodeListWindows")
        #expect(XcodeMCPTools.XcodeListWorkspaces.name.rawValue == "XcodeListWorkspaces")
        #expect(XcodeMCPTools.XcodeOpenWorkspace.name.rawValue == "XcodeOpenWorkspace")
        #expect(XcodeMCPTools.XcodeCloseWorkspace.name.rawValue == "XcodeCloseWorkspace")
        #expect(XcodeMCPTools.XcodeListSchemes.name.rawValue == "XcodeListSchemes")
        #expect(XcodeMCPTools.XcodeSwitchScheme.name.rawValue == "XcodeSwitchScheme")
        #expect(XcodeMCPTools.XcodeListRunDestinations.name.rawValue == "XcodeListRunDestinations")
        #expect(XcodeMCPTools.XcodeSwitchRunDestination.name.rawValue == "XcodeSwitchRunDestination")
        #expect(XcodeMCPTools.XcodeListTargets.name.rawValue == "XcodeListTargets")
    }

    // MARK: - RenderPreview

    @Test("RenderPreview encodes the scope and only the fields that are set")
    func renderPreviewArguments() throws {
        let minimal = XcodeMCPTools.RenderPreview(scope: .tab("windowtab1"), sourceFilePath: "/tmp/ExampleApp/ContentView.swift")
        #expect(try Self.arguments(minimal) == ["tabIdentifier": "windowtab1", "sourceFilePath": "/tmp/ExampleApp/ContentView.swift"])

        let full = XcodeMCPTools.RenderPreview(
            scope: .workspace("ws-1"),
            sourceFilePath: "/tmp/ExampleApp/ContentView.swift",
            previewDefinitionIndexInFile: 1,
            displayMode: "dark",
            preferredRenderDestination: .init(
                identifier: "dest-1", deviceModelName: "Example Phone", platformName: "iOS", systemVersion: "27.0"),
            previewCanvasControlOverrides: .init(groupItemIndex: 0, timelineIndex: 2, toggleState: true),
            previewLocalizationOverride: "fr",
            previewVariantOverrides: ["colorScheme": "dark"],
            snapshotDelay: 2,
            timeout: 60
        )
        #expect(
            try Self.arguments(full) == [
                "workspaceIdentifier": "ws-1",
                "sourceFilePath": "/tmp/ExampleApp/ContentView.swift",
                "previewDefinitionIndexInFile": 1,
                "displayMode": "dark",
                "preferredRenderDestination": [
                    "identifier": "dest-1", "deviceModelName": "Example Phone", "platformName": "iOS", "systemVersion": "27.0",
                ],
                "previewCanvasControlOverrides": ["groupItemIndex": 0, "timelineIndex": 2, "toggleState": true],
                "previewLocalizationOverride": "fr",
                "previewVariantOverrides": ["colorScheme": "dark"],
                "snapshotDelay": 2,
                "timeout": 60,
            ])

        let partialNested = XcodeMCPTools.RenderPreview(
            scope: .tab("t"), sourceFilePath: "a.swift", preferredRenderDestination: .init(identifier: "d"),
            previewCanvasControlOverrides: .init(toggleState: false))
        #expect(
            try Self.arguments(partialNested) == [
                "tabIdentifier": "t", "sourceFilePath": "a.swift", "preferredRenderDestination": ["identifier": "d"],
                "previewCanvasControlOverrides": ["toggleState": false],
            ])
    }

    @Test("RenderPreview decodes a minimal and a full result")
    func renderPreviewOutput() throws {
        let minimal = try Self.output(XcodeMCPTools.RenderPreview.self, #"{"errors":[]}"#)
        #expect(minimal.errors.isEmpty)
        #expect(minimal.snapshot == nil)
        #expect(minimal.supportedOverrides == nil)

        let full = try Self.output(
            XcodeMCPTools.RenderPreview.self,
            #"""
            {"displayName":"Content View","errors":[{"message":"warning"}],
             "producibleOutputsByMode":[{"displayMode":"live","outputs":["snapshot"]}],
             "renderedDestination":{"identifier":"dest-1","deviceModelName":"Example Phone","platformName":"iOS","systemVersion":"27.0"},
             "snapshot":{"path":"/tmp/ExampleApp/preview.png"},
             "sourceLineNumber":42,
             "supportedOverrides":{
               "canvasControls":{"groupItems":[{"index":0,"title":"Light"},{"index":1}],"timelineIndexes":[0,1],"toggleStates":[true,false]},
               "displayModes":["live","snapshot"],"localizations":["en","fr"],
               "previewVariantGroups":{"g":[1]},"previewVariants":[{"name":"v"}],
               "renderDestinations":[{"identifier":"dest-2"}]}}
            """#
        )
        #expect(full.displayName == "Content View")
        #expect(full.errors.map(\.message) == ["warning"])
        #expect(full.producibleOutputsByMode?.first?.outputs == ["snapshot"])
        #expect(full.renderedDestination?.deviceModelName == "Example Phone")
        #expect(full.snapshot?.path == "/tmp/ExampleApp/preview.png")
        #expect(full.sourceLineNumber == 42)
        #expect(full.supportedOverrides?.canvasControls?.groupItems?.map(\.index) == [0, 1])
        #expect(full.supportedOverrides?.canvasControls?.groupItems?.last?.title == nil)
        #expect(full.supportedOverrides?.displayModes == ["live", "snapshot"])
        #expect(full.supportedOverrides?.previewVariants == [["name": "v"]])
        #expect(full.supportedOverrides?.renderDestinations?.first?.identifier == "dest-2")
    }

    // MARK: - Workspaces

    @Test("Workspace tools encode their arguments")
    func workspaceArguments() throws {
        #expect(try Self.arguments(XcodeMCPTools.XcodeListWindows()) == [:])
        #expect(try Self.arguments(XcodeMCPTools.XcodeListWorkspaces()) == [:])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeOpenWorkspace(path: "/tmp/ExampleApp/ExampleApp.xcodeproj"))
                == ["path": "/tmp/ExampleApp/ExampleApp.xcodeproj"])
        #expect(try Self.arguments(XcodeMCPTools.XcodeCloseWorkspace(workspaceIdentifier: "ws-1")) == ["workspaceIdentifier": "ws-1"])
    }

    @Test("Workspace tools decode their results")
    func workspaceOutputs() throws {
        #expect(
            try Self.output(XcodeMCPTools.XcodeListWindows.self, #"{"message":"windowtab1: ExampleApp"}"#).message
                == "windowtab1: ExampleApp")
        #expect(try Self.output(XcodeMCPTools.XcodeListWorkspaces.self, #"{"message":"ws-1"}"#).message == "ws-1")
        #expect(try Self.output(XcodeMCPTools.XcodeCloseWorkspace.self, #"{"message":"Closed"}"#).message == "Closed")

        let openMinimal = try Self.output(XcodeMCPTools.XcodeOpenWorkspace.self, #"{"workspaceIdentifier":"ws-1"}"#)
        #expect(openMinimal.workspaceIdentifier == "ws-1")
        #expect(openMinimal.message == nil)
        let openFull = try Self.output(
            XcodeMCPTools.XcodeOpenWorkspace.self,
            #"{"workspaceIdentifier":"ws-1","workspacePath":"/tmp/ExampleApp/ExampleApp.xcodeproj","activeScheme":"ExampleApp","activeRunDestination":"Example Phone","message":"Opened"}"#
        )
        #expect(openFull.workspacePath == "/tmp/ExampleApp/ExampleApp.xcodeproj")
        #expect(openFull.activeScheme == "ExampleApp")
        #expect(openFull.activeRunDestination == "Example Phone")
        #expect(openFull.message == "Opened")
        #expect(throws: DecodingError.self) { try Self.output(XcodeMCPTools.XcodeOpenWorkspace.self, "{}") }
    }

    // MARK: - Schemes, destinations, targets

    @Test("Scheme, destination, and target tools encode the scope and only the fields that are set")
    func schemeArguments() throws {
        #expect(try Self.arguments(XcodeMCPTools.XcodeListSchemes(scope: .tab("t"))) == ["tabIdentifier": "t"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeSwitchScheme(scope: .workspace("w"), schemeName: "ExampleApp"))
                == ["workspaceIdentifier": "w", "schemeName": "ExampleApp"])
        #expect(try Self.arguments(XcodeMCPTools.XcodeListRunDestinations(scope: .tab("t"))) == ["tabIdentifier": "t"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeListRunDestinations(scope: .tab("t"), includeIncompatible: false))
                == ["tabIdentifier": "t", "includeIncompatible": false])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeSwitchRunDestination(scope: .tab("t"), displayTitle: "Example Phone"))
                == ["tabIdentifier": "t", "displayTitle": "Example Phone"])
        #expect(try Self.arguments(XcodeMCPTools.XcodeListTargets(scope: .workspace("w"))) == ["workspaceIdentifier": "w"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeListTargets(
                    scope: .workspace("w"), projectPath: "/tmp/ExampleApp/ExampleApp.xcodeproj", productTypeFilter: []))
                == ["workspaceIdentifier": "w", "projectPath": "/tmp/ExampleApp/ExampleApp.xcodeproj", "productTypeFilter": []])
    }

    @Test("XcodeListSchemes and XcodeSwitchScheme decode minimal and full results")
    func schemeOutputs() throws {
        let minimal = try Self.output(
            XcodeMCPTools.XcodeListSchemes.self,
            #"{"schemes":[{"name":"ExampleApp","disambiguatedName":"ExampleApp","isActive":true,"isShared":false}],"totalSchemes":1,"truncated":false,"fullSchemeListPath":"/tmp/schemes.json"}"#
        )
        #expect(minimal.schemes.first?.containerName == nil)
        #expect(minimal.activeSchemeName == nil)
        #expect(minimal.totalSchemes == 1)
        let full = try Self.output(
            XcodeMCPTools.XcodeListSchemes.self,
            #"{"schemes":[{"name":"ExampleApp","disambiguatedName":"ExampleApp (ExampleApp)","isActive":true,"isShared":true,"containerName":"ExampleApp"}],"activeSchemeName":"ExampleApp","totalSchemes":1,"truncated":true,"fullSchemeListPath":"/tmp/schemes.json","message":"m"}"#
        )
        #expect(full.schemes.first?.containerName == "ExampleApp")
        #expect(full.activeSchemeName == "ExampleApp")
        #expect(full.truncated)
        #expect(full.message == "m")

        let switched = try Self.output(XcodeMCPTools.XcodeSwitchScheme.self, #"{"activeSchemeName":"ExampleApp","message":"Switched"}"#)
        #expect(switched.activeSchemeName == "ExampleApp")
        #expect(switched.activeTestPlanName == nil)
        let switchedFull = try Self.output(
            XcodeMCPTools.XcodeSwitchScheme.self,
            #"{"activeSchemeName":"ExampleApp","activeDestinationDisplayTitle":"Example Phone","activeTestPlanName":"Unit","message":"Switched"}"#
        )
        #expect(switchedFull.activeDestinationDisplayTitle == "Example Phone")
        #expect(switchedFull.activeTestPlanName == "Unit")
    }

    @Test("XcodeListRunDestinations and XcodeSwitchRunDestination decode minimal and full results")
    func destinationOutputs() throws {
        let minimal = try Self.output(
            XcodeMCPTools.XcodeListRunDestinations.self,
            #"""
            {"destinations":[{"displayTitle":"Example Phone","group":"Simulators","isActive":true,"isEligible":true,"isSimulator":true,"isGenericDevice":false}],
             "groups":[{"name":"Simulators","count":1}],"totalDestinations":1,"truncated":false,"fullRunDestinationListPath":"/tmp/destinations.json"}
            """#
        )
        #expect(minimal.destinations.first?.osVersion == nil)
        #expect(minimal.groups == [.init(name: "Simulators", count: 1)])
        let full = try Self.output(
            XcodeMCPTools.XcodeListRunDestinations.self,
            #"""
            {"destinations":[{"displayTitle":"Example Phone","group":"Simulators","isActive":false,"isEligible":false,
               "ineligibilityMessage":"Unsupported","platformIdentifier":"com.apple.platform.iphonesimulator","osVersion":"27.0",
               "architecture":"arm64","sdkDisplayName":"iOS 27.0","isSimulator":true,"isGenericDevice":false}],
             "groups":[],"activeDestinationDisplayTitle":"Example Phone","activeSchemeName":"ExampleApp",
             "totalDestinations":1,"truncated":false,"fullRunDestinationListPath":"/tmp/destinations.json","message":"m"}
            """#
        )
        #expect(full.destinations.first?.ineligibilityMessage == "Unsupported")
        #expect(full.destinations.first?.architecture == "arm64")
        #expect(full.activeSchemeName == "ExampleApp")

        let switched = try Self.output(
            XcodeMCPTools.XcodeSwitchRunDestination.self,
            #"{"activeDestinationDisplayTitle":"Example Phone","activeSchemeName":"ExampleApp","message":"Switched"}"#
        )
        #expect(switched.activeDestinationDisplayTitle == "Example Phone")
    }

    @Test("XcodeListTargets decodes minimal and full results")
    func targetOutputs() throws {
        let minimal = try Self.output(
            XcodeMCPTools.XcodeListTargets.self,
            #"{"targets":[{"name":"ExampleApp","isTestTarget":false,"supportsHostingTests":true,"isAppExtension":false,"isAggregate":false}],"totalTargets":1,"truncated":false,"fullTargetListPath":"/tmp/targets.json"}"#
        )
        #expect(minimal.targets.first?.productTypeIdentifier == nil)
        let full = try Self.output(
            XcodeMCPTools.XcodeListTargets.self,
            #"""
            {"targets":[{"name":"ExampleApp","containingProjectPath":"/tmp/ExampleApp/ExampleApp.xcodeproj",
               "productTypeIdentifier":"com.apple.product-type.application","productTypeName":"Application",
               "isTestTarget":false,"supportsHostingTests":true,"isAppExtension":false,"isAggregate":false}],
             "totalTargets":1,"truncated":false,"fullTargetListPath":"/tmp/targets.json","message":"m"}
            """#
        )
        #expect(full.targets.first?.productTypeIdentifier == "com.apple.product-type.application")
        #expect(full.message == "m")
    }

    @Test("decodeOutput surfaces a failed call")
    func failedCall() {
        let failed = MCPCallToolResult(content: [.text("Xcode tools require an open workspace")], isError: true)
        #expect(throws: MCPToolExecutionError.self) { try XcodeMCPTools.XcodeListSchemes.decodeOutput(from: failed) }
    }
}
