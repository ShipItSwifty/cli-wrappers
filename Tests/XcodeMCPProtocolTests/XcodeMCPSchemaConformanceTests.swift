import Foundation
import Testing

@testable import XcodeMCPProtocol

/// The saved `tools/list` result that `XCODE_MCP_TOOLS_LIST` names, if any.
enum XcodeMCPToolsListCapture {
    static var path: String? {
        guard let path = ProcessInfo.processInfo.environment["XCODE_MCP_TOOLS_LIST"], !path.isEmpty else {
            return nil
        }
        return path
    }
}

/// Checks the typed tools against a saved Xcode `tools/list` result. Runs no tool.
///
/// Disabled unless `XCODE_MCP_TOOLS_LIST` names a file holding either a `tools/list` result, a JSON-RPC
/// response carrying one, or newline-delimited JSON-RPC messages that include that response.
@Suite(
    "XcodeMCPSchemaConformance",
    .enabled(if: XcodeMCPToolsListCapture.path != nil, "Set XCODE_MCP_TOOLS_LIST to a saved tools/list result")
)
struct XcodeMCPSchemaConformanceTests {

    /// One typed tool: a sample with every optional field set, and a decoder for its output.
    struct Entry: Sendable, CustomTestStringConvertible {
        let name: XcodeMCPToolName
        let sample: @Sendable (XcodeMCPScope) throws -> [String: JSONValue]
        let decodeOutput: @Sendable (JSONValue) throws -> Void

        var testDescription: String { name.rawValue }

        init<Call: XcodeMCPToolCall>(_ sample: @escaping @Sendable (XcodeMCPScope) -> Call) {
            self.name = Call.name
            self.sample = { try sample($0).arguments() }
            self.decodeOutput = { _ = try Call.decodeOutput(from: MCPCallToolResult(structuredContent: $0)) }
        }
    }

    static let entries: [Entry] = [
        Entry {
            XcodeMCPTools.RenderPreview(
                scope: $0, sourceFilePath: "/tmp/ExampleApp/ContentView.swift", previewDefinitionIndexInFile: 0, displayMode: "live",
                preferredRenderDestination: .init(identifier: "d", deviceModelName: "m", platformName: "p", systemVersion: "1"),
                previewCanvasControlOverrides: .init(groupItemIndex: 0, timelineIndex: 0, toggleState: true),
                previewLocalizationOverride: "en", previewVariantOverrides: [:], snapshotDelay: 1, timeout: 30)
        },
        Entry { _ in XcodeMCPTools.XcodeListWindows() },
        Entry { _ in XcodeMCPTools.XcodeListWorkspaces() },
        Entry { _ in XcodeMCPTools.XcodeOpenWorkspace(path: "/tmp/ExampleApp/ExampleApp.xcodeproj") },
        Entry { XcodeMCPTools.XcodeCloseWorkspace(workspaceIdentifier: $0.identifier) },
        Entry { XcodeMCPTools.XcodeListSchemes(scope: $0) },
        Entry { XcodeMCPTools.XcodeSwitchScheme(scope: $0, schemeName: "ExampleApp") },
        Entry { XcodeMCPTools.XcodeListRunDestinations(scope: $0, includeIncompatible: true) },
        Entry { XcodeMCPTools.XcodeSwitchRunDestination(scope: $0, displayTitle: "Example Phone") },
        Entry {
            XcodeMCPTools.XcodeListTargets(scope: $0, projectPath: "/tmp/ExampleApp/ExampleApp.xcodeproj", productTypeFilter: ["app"])
        },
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

    @Test("Encoded arguments match the tool's inputSchema", arguments: entries)
    func input(entry: Entry) throws {
        try Self.checkInput(entry)
    }

    @Test("Instances of the tool's outputSchema decode into Output", arguments: entries)
    func output(entry: Entry) throws {
        try Self.checkOutput(entry)
    }

    // MARK: - Checks

    // A group of tools declared in its own file registers its entries in an extension of this suite
    // with two `@Test` functions that call these checks, so groups never edit the same lines.

    /// Encoded keys are a subset of `inputSchema.properties`, and `inputSchema.required` is a subset of
    /// the encoded keys of a sample with every optional field set.
    static func checkInput(_ entry: Entry) throws {
        let tool = try #require(try tool(named: entry.name), "\(entry.name.rawValue) is not in the saved tools/list")
        let properties = Set(tool.inputSchema["properties"].flatMap(objectKeys) ?? [])
        let required = Set(strings(tool.inputSchema["required"]))
        let keys = Set(try entry.sample(scope(for: tool)).keys)
        #expect(keys.subtracting(properties).isEmpty, "Keys missing from inputSchema.properties: \(keys.subtracting(properties).sorted())")
        #expect(required.subtracting(keys).isEmpty, "Required keys the typed call cannot set: \(required.subtracting(keys).sorted())")
    }

    /// Instances synthesized from `outputSchema`, with required keys only and with every key, decode
    /// into the tool's `Output`.
    static func checkOutput(_ entry: Entry) throws {
        let tool = try #require(try tool(named: entry.name), "\(entry.name.rawValue) is not in the saved tools/list")
        let schema = try #require(tool.outputSchema, "\(entry.name.rawValue) has no outputSchema")
        try entry.decodeOutput(instance(of: schema, allKeys: false))
        try entry.decodeOutput(instance(of: schema, allKeys: true))
    }

    // MARK: - Reading the saved result

    private static func tool(named name: XcodeMCPToolName) throws -> MCPTool? {
        try loadTools().first { $0.name == name.rawValue }
    }

    private static func loadTools() throws -> [MCPTool] {
        let path = try #require(XcodeMCPToolsListCapture.path)
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        if let value = try? JSONDecoder().decode(JSONValue.self, from: data), let list = try listResult(in: value) {
            return list.tools
        }
        for line in data.split(separator: 0x0A) where !line.isEmpty {
            if case .result(_, let value)? = try? JSONRPCMessage.decode(line: Data(line)), let list = try listResult(in: value) {
                return list.tools
            }
        }
        Issue.record("No tools/list result in \(path)")
        return []
    }

    private static func listResult(in value: JSONValue) throws -> MCPListToolsResult? {
        if value["tools"] != nil {
            return try value.decode(MCPListToolsResult.self)
        }
        if let result = value["result"], result["tools"] != nil {
            return try result.decode(MCPListToolsResult.self)
        }
        return nil
    }

    /// The scope key the schema requires, else the one it lists, preferring `tabIdentifier`.
    private static func scope(for tool: MCPTool) -> XcodeMCPScope {
        let required = strings(tool.inputSchema["required"])
        let properties = tool.inputSchema["properties"].flatMap(objectKeys) ?? []
        if required.contains("workspaceIdentifier") || (!properties.contains("tabIdentifier") && properties.contains("workspaceIdentifier"))
        {
            return .workspace("workspace-1")
        }
        return .tab("windowtab1")
    }

    private static func objectKeys(_ value: JSONValue) -> [String]? {
        guard case .object(let members) = value else {
            return nil
        }
        return Array(members.keys)
    }

    private static func strings(_ value: JSONValue?) -> [String] {
        guard case .array(let items)? = value else {
            return []
        }
        return items.compactMap {
            guard case .string(let text) = $0 else {
                return nil
            }
            return text
        }
    }

    // MARK: - Synthesizing instances

    /// A value that satisfies `schema`: only required object keys, or every key.
    static func instance(of schema: JSONValue, allKeys: Bool) -> JSONValue {
        for combinator in ["anyOf", "oneOf", "allOf"] {
            if case .array(let options)? = schema[combinator], let first = options.first {
                return instance(of: first, allKeys: allKeys)
            }
        }
        if case .array(let values)? = schema["enum"], let first = values.first {
            return first
        }
        if let constant = schema["const"] {
            return constant
        }
        var type = schema["type"]
        if case .array(let types)? = type {
            type = types.first { $0 != "null" }
        }
        switch type {
        case .string("string")?: return "example"
        case .string("integer")?: return 1
        case .string("number")?: return 1.5
        case .string("boolean")?: return true
        case .string("null")?: return nil
        case .string("array")?: return [instance(of: schema["items"] ?? [:], allKeys: allKeys)]
        default: break
        }
        guard case .object(let properties)? = schema["properties"] else {
            return [:]
        }
        let required = Set(strings(schema["required"]))
        var members: [String: JSONValue] = [:]
        for (key, property) in properties where allKeys || required.contains(key) {
            members[key] = instance(of: property, allKeys: allKeys)
        }
        return .object(members)
    }
}

@Suite("XcodeMCPSchemaInstances")
struct XcodeMCPSchemaInstanceTests {
    @Test("Instances follow types, required keys, enums, and nullable types")
    func instances() {
        let schema: JSONValue = [
            "type": "object",
            "required": ["name", "count"],
            "properties": [
                "name": ["type": "string"],
                "count": ["type": "integer"],
                "ratio": ["type": "number"],
                "kind": ["type": "string", "enum": ["a", "b"]],
                "tags": ["type": "array", "items": ["type": "string"]],
                "nested": ["type": "object", "properties": ["flag": ["type": "boolean"]], "required": ["flag"]],
                "maybe": ["type": ["null", "integer"]],
                "free": ["type": "object"],
            ],
        ]
        #expect(XcodeMCPSchemaConformanceTests.instance(of: schema, allKeys: false) == ["name": "example", "count": 1])
        #expect(
            XcodeMCPSchemaConformanceTests.instance(of: schema, allKeys: true) == [
                "name": "example", "count": 1, "ratio": 1.5, "kind": "a", "tags": ["example"], "nested": ["flag": true], "maybe": 1,
                "free": [:],
            ])
    }

    @Test("Synthesized RenderPreview output instances decode")
    func renderPreviewInstance() throws {
        let schema: JSONValue = [
            "type": "object", "required": ["errors"],
            "properties": [
                "errors": [
                    "type": "array", "items": ["type": "object", "required": ["message"], "properties": ["message": ["type": "string"]]],
                ],
                "snapshot": ["type": "object", "required": ["path"], "properties": ["path": ["type": "string"]]],
            ],
        ]
        for allKeys in [false, true] {
            let value = XcodeMCPSchemaConformanceTests.instance(of: schema, allKeys: allKeys)
            _ = try XcodeMCPTools.RenderPreview.decodeOutput(from: MCPCallToolResult(structuredContent: value))
        }
    }
}
