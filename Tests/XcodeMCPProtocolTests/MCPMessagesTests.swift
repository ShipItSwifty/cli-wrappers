import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("MCPMessages")
struct MCPMessagesTests {
    private static func tree(_ message: JSONRPCMessage) throws -> MCPJSONValue {
        try JSONDecoder().decode(MCPJSONValue.self, from: message.encodedLine())
    }

    private static func value<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    @Test("initialize sends the caller's protocol version, client info, and capabilities")
    func initialize() throws {
        let request = MCPMessages.initialize(
            id: 1,
            protocolVersion: .v20250618,
            clientInfo: MCPImplementation(name: "ExampleClient", version: "1.0.0", title: "Example Client")
        )
        #expect(
            try Self.tree(.request(request)) == [
                "jsonrpc": "2.0", "id": 1, "method": "initialize",
                "params": [
                    "protocolVersion": "2025-06-18", "capabilities": [:],
                    "clientInfo": ["name": "ExampleClient", "version": "1.0.0", "title": "Example Client"],
                ],
            ])
        let custom = MCPMessages.initialize(
            id: "init",
            protocolVersion: MCPProtocolVersion("2099-01-01"),
            clientInfo: MCPImplementation(name: "c", version: "0"),
            capabilities: ["roots": ["listChanged": true]]
        )
        #expect(
            custom.params == [
                "protocolVersion": "2099-01-01", "capabilities": ["roots": ["listChanged": true]],
                "clientInfo": ["name": "c", "version": "0"],
            ])
    }

    @Test("initialized, ping, listTools, and cancelled render their methods and params")
    func simpleMessages() throws {
        #expect(try Self.tree(.notification(MCPMessages.initialized())) == ["jsonrpc": "2.0", "method": "notifications/initialized"])
        #expect(try Self.tree(.request(MCPMessages.ping(id: 9))) == ["jsonrpc": "2.0", "id": 9, "method": "ping"])
        #expect(try Self.tree(.request(MCPMessages.listTools(id: 2))) == ["jsonrpc": "2.0", "id": 2, "method": "tools/list"])
        #expect(
            try Self.tree(.request(MCPMessages.listTools(id: 3, cursor: "page-2")))
                == ["jsonrpc": "2.0", "id": 3, "method": "tools/list", "params": ["cursor": "page-2"]])
        #expect(
            try Self.tree(.notification(MCPMessages.cancelled(requestID: 4)))
                == ["jsonrpc": "2.0", "method": "notifications/cancelled", "params": ["requestId": 4]])
        #expect(
            MCPMessages.cancelled(requestID: "r-5", reason: "User stopped").params == ["requestId": "r-5", "reason": "User stopped"])
    }

    @Test("callTool renders name, arguments, and an optional progress token")
    func callTool() throws {
        let plain = MCPMessages.callTool(id: 5, name: "XcodeListWindows", arguments: [:])
        #expect(
            try Self.tree(.request(plain))
                == ["jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": ["name": "XcodeListWindows", "arguments": [:]]])
        let withToken = MCPMessages.callTool(id: 6, name: "BuildProject", arguments: ["buildForTesting": true], progressToken: "p-1")
        #expect(
            withToken.params == [
                "name": "BuildProject", "arguments": ["buildForTesting": true], "_meta": ["progressToken": "p-1"],
            ])
        let typed = try MCPMessages.callTool(id: 7, XcodeMCPTools.XcodeListSchemes(scope: .tab("windowtab1")), progressToken: 8)
        #expect(
            typed.params == [
                "name": "XcodeListSchemes", "arguments": ["tabIdentifier": "windowtab1"], "_meta": ["progressToken": 8],
            ])
    }

    @Test("decodeResult decodes results, throws error responses, and rejects requests")
    func decodeResult() throws {
        let result = JSONRPCMessage.result(id: 1, ["tools": [], "nextCursor": "c"])
        #expect(try MCPMessages.decodeResult(MCPListToolsResult.self, from: result) == MCPListToolsResult(tools: [], nextCursor: "c"))
        let error = JSONRPCError(code: JSONRPCError.invalidParams, message: "Invalid params")
        #expect(throws: error) { try MCPMessages.decodeResult(MCPListToolsResult.self, from: .error(id: 1, error)) }
        #expect(throws: DecodingError.self) {
            try MCPMessages.decodeResult(MCPListToolsResult.self, from: .request(MCPMessages.ping(id: 1)))
        }
    }

    @Test("initialize and tools/list results decode, including _meta")
    func results() throws {
        let initialize = try Self.value(
            MCPInitializeResult.self,
            #"{"protocolVersion":"2025-06-18","capabilities":{"tools":{"listChanged":true}},"serverInfo":{"name":"example-server","version":"1"}}"#
        )
        #expect(initialize.protocolVersion == .v20250618)
        #expect(initialize.capabilities == ["tools": ["listChanged": true]])
        #expect(initialize.serverInfo == MCPImplementation(name: "example-server", version: "1"))
        #expect(initialize.instructions == nil)

        let list = try Self.value(
            MCPListToolsResult.self,
            #"""
            {"tools":[
              {"name":"RenderPreview","description":"Renders a preview","inputSchema":{"type":"object"},
               "outputSchema":{"type":"object"},"_meta":{"anthropic/alwaysLoad":true}},
              {"name":"XcodeListWindows","inputSchema":{"type":"object","properties":{}}}
            ]}
            """#
        )
        #expect(list.tools.map(\.name) == ["RenderPreview", "XcodeListWindows"])
        #expect(list.tools[0].meta == ["anthropic/alwaysLoad": true])
        #expect(list.tools[0].outputSchema == ["type": "object"])
        #expect(list.tools[1].meta == nil)
        #expect(list.nextCursor == nil)
        let encodedTool = try MCPJSONValue(encoding: list.tools[0])
        #expect(encodedTool["_meta"] == ["anthropic/alwaysLoad": true])
    }

    @Test("Content items decode text and image, and keep anything else as other")
    func content() throws {
        let items = try Self.value(
            [MCPContent].self,
            #"""
            [{"type":"text","text":"hello"},
             {"type":"image","data":"iVBORw0=","mimeType":"image/png"},
             {"type":"audio","data":"AAA=","mimeType":"audio/wav"},
             {"type":"text"}]
            """#
        )
        #expect(
            items == [
                .text("hello"),
                .image(base64: "iVBORw0=", mimeType: "image/png"),
                .other(["type": "audio", "data": "AAA=", "mimeType": "audio/wav"]),
                .other(["type": "text"]),
            ])
        #expect(
            try MCPJSONValue(encoding: items) == [
                ["type": "text", "text": "hello"],
                ["type": "image", "data": "iVBORw0=", "mimeType": "image/png"],
                ["type": "audio", "data": "AAA=", "mimeType": "audio/wav"],
                ["type": "text"],
            ])
    }

    @Test("structured prefers structuredContent, falls back to text JSON, and surfaces isError")
    func structured() throws {
        let both = try Self.value(
            MCPCallToolResult.self,
            #"{"content":[{"type":"text","text":"{\"message\":\"from text\"}"}],"structuredContent":{"message":"from structured"}}"#
        )
        #expect(both.isError == false)
        #expect(try both.structured(XcodeMCPTools.XcodeListWindows.Output.self).message == "from structured")

        let textOnly = MCPCallToolResult(content: [.image(base64: "AA==", mimeType: "image/png"), .text(#"{"message":"from text"}"#)])
        #expect(try textOnly.structured(XcodeMCPTools.XcodeListWindows.Output.self).message == "from text")

        let failed = try Self.value(
            MCPCallToolResult.self, #"{"content":[{"type":"text","text":"No workspace"},{"type":"text","text":"is open"}],"isError":true}"#)
        #expect(throws: MCPToolExecutionError(result: failed)) { try failed.structured(XcodeMCPTools.XcodeListWindows.Output.self) }
        #expect(MCPToolExecutionError(result: failed).message == "No workspace\nis open")

        let empty = try Self.value(MCPCallToolResult.self, "{}")
        #expect(empty == MCPCallToolResult())
        #expect(throws: DecodingError.self) { try empty.structured(XcodeMCPTools.XcodeListWindows.Output.self) }
    }

    @Test("Progress notifications decode with numeric or string tokens")
    func progress() throws {
        #expect(
            try Self.value(MCPProgress.self, #"{"progressToken":"p-1","progress":2,"total":4,"message":"Building"}"#)
                == MCPProgress(progressToken: "p-1", progress: 2, total: 4, message: "Building"))
        #expect(try Self.value(MCPProgress.self, #"{"progressToken":7,"progress":0.5}"#) == MCPProgress(progressToken: 7, progress: 0.5))
    }

    @Test("Protocol versions match the ones Xcode 27.3 names")
    func versions() throws {
        #expect([MCPProtocolVersion.v20241105, .v20250326, .v20250618].map(\.rawValue) == ["2024-11-05", "2025-03-26", "2025-06-18"])
        #expect(try MCPJSONValue(encoding: MCPProtocolVersion.v20250326) == "2025-03-26")
    }
}
