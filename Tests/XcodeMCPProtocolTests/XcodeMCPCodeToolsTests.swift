import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPCodeTools")
struct XcodeMCPCodeToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("XcodeListNavigatorIssues has its wire name and encodes only the fields that are set")
    func xcodeListNavigatorIssuesArguments() throws {
        #expect(XcodeMCPTools.XcodeListNavigatorIssues.name.rawValue == "XcodeListNavigatorIssues")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeListNavigatorIssues(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeListNavigatorIssues(
                    scope: .workspace("ws-1"), glob: "example-glob", pattern: "example-pattern", severity: "example-severity"))
                == ["workspaceIdentifier": "ws-1", "glob": "example-glob", "pattern": "example-pattern", "severity": "example-severity"])
    }

    @Test("XcodeListNavigatorIssues decodes a minimal and a full result")
    func xcodeListNavigatorIssuesOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeListNavigatorIssues.self,
            #"{"issues":[{"message":"example","severity":"example"}],"totalFound":3,"truncated":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeListNavigatorIssues.self,
            #"{"issues":[{"category":"example","line":3,"message":"example","path":"example","severity":"example","vitality":"fresh"}],"message":"example","totalFound":3,"truncated":true}"#
        )
        #expect(full.issues.first?.category != nil)
        #expect(full.issues.first?.line != nil)
        #expect(full.issues.first?.path != nil)
        #expect(full.issues.first?.vitality != nil)
        #expect(full.message != nil)
    }

    @Test("XcodeRefreshCodeIssuesInFile has its wire name and encodes only the fields that are set")
    func xcodeRefreshCodeIssuesInFileArguments() throws {
        #expect(XcodeMCPTools.XcodeRefreshCodeIssuesInFile.name.rawValue == "XcodeRefreshCodeIssuesInFile")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeRefreshCodeIssuesInFile(scope: .tab("windowtab1"), filePath: "example-filePath"))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeRefreshCodeIssuesInFile(scope: .workspace("ws-1"), filePath: "example-filePath"))
                == ["workspaceIdentifier": "ws-1", "filePath": "example-filePath"])
    }

    @Test("XcodeRefreshCodeIssuesInFile decodes a minimal and a full result")
    func xcodeRefreshCodeIssuesInFileOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeRefreshCodeIssuesInFile.self,
            #"{"content":"example","diagnosticsCount":3,"filePath":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeRefreshCodeIssuesInFile.self,
            #"{"content":"example","diagnosticsCount":3,"filePath":"example","success":true}"#
        )
        _ = full
    }

    @Test("RunCodeSnippet has its wire name and encodes only the fields that are set")
    func runCodeSnippetArguments() throws {
        #expect(XcodeMCPTools.RunCodeSnippet.name.rawValue == "RunCodeSnippet")
        #expect(
            try Self.arguments(
                XcodeMCPTools.RunCodeSnippet(
                    scope: .tab("windowtab1"), codeSnippet: "example-codeSnippet", purpose: "example-purpose",
                    sourceFilePath: "example-sourceFilePath"))
                == [
                    "tabIdentifier": "windowtab1", "codeSnippet": "example-codeSnippet", "purpose": "example-purpose",
                    "sourceFilePath": "example-sourceFilePath",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.RunCodeSnippet(
                    scope: .workspace("ws-1"), codeSnippet: "example-codeSnippet", purpose: "example-purpose",
                    sourceFilePath: "example-sourceFilePath", timeout: 2))
                == [
                    "workspaceIdentifier": "ws-1", "codeSnippet": "example-codeSnippet", "purpose": "example-purpose",
                    "sourceFilePath": "example-sourceFilePath", "timeout": 2,
                ])
    }

    @Test("RunCodeSnippet decodes a minimal and a full result")
    func runCodeSnippetOutput() throws {
        _ = try Self.output(XcodeMCPTools.RunCodeSnippet.self, #"{}"#)
        let full = try Self.output(
            XcodeMCPTools.RunCodeSnippet.self,
            #"{"error":{"detailsPath":"example","message":"example","recoveryAdvice":"example","summary":"example"},"executionResults":"example"}"#
        )
        #expect(full.error != nil)
        #expect(full.error?.detailsPath != nil)
        #expect(full.error?.recoveryAdvice != nil)
        #expect(full.executionResults != nil)
    }

    @Test("DocumentationSearch has its wire name and encodes only the fields that are set")
    func documentationSearchArguments() throws {
        #expect(XcodeMCPTools.DocumentationSearch.name.rawValue == "DocumentationSearch")
        #expect(
            try Self.arguments(XcodeMCPTools.DocumentationSearch(query: "example-query"))
                == ["query": "example-query"])
        #expect(
            try Self.arguments(XcodeMCPTools.DocumentationSearch(frameworks: ["example-framework"], query: "example-query"))
                == ["frameworks": ["example-framework"], "query": "example-query"])
    }

    @Test("DocumentationSearch decodes a minimal and a full result")
    func documentationSearchOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.DocumentationSearch.self,
            #"{"documents":[{"contents":"example","kind":"example","score":0.5,"title":"example","uri":"example"}]}"#)
        let full = try Self.output(
            XcodeMCPTools.DocumentationSearch.self,
            #"{"documents":[{"contents":"example","kind":"example","score":0.5,"title":"example","uri":"example"}]}"#
        )
        _ = full
    }
}
