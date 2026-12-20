import Foundation
import XcodeMCPProtocol

/// Compiles the Swift samples in XcodeMCPProtocol's DocC catalog and doc comments. Never called.
enum XcodeMCPProtocolSnippets {
    /// A sample in `Sources/XcodeMCPProtocol/JSONRPC.swift`.
    static func jsonRPCSample1(received: Data) throws {
        let line = try JSONRPCMessage.request(MCPMessages.ping(id: 1)).encodedLine()
        // {"id":1,"jsonrpc":"2.0","method":"ping"}\n

        switch try JSONRPCMessage.decode(line: received) {
        case .result(let id, let value): print(id, value)
        case .error(let id, let error): print(id as Any, error)
        case .request, .notification: break
        }
        _ = line
    }

    /// A sample in `Sources/XcodeMCPProtocol/MCPJSONValue.swift`.
    static func jsonValueSample1() {
        let arguments: MCPJSONValue = ["sourceFilePath": "/tmp/ExampleApp/ContentView.swift", "timeout": 30]
        let path = arguments["sourceFilePath"]
        _ = path
    }

    /// A sample in `Sources/XcodeMCPProtocol/MCP.swift`.
    static func mcpSample1() {
        let initialize = MCPMessages.initialize(
            id: 1,
            protocolVersion: .v20250618,
            clientInfo: MCPImplementation(name: "ExampleClient", version: "1.0.0")
        )
        let call = MCPMessages.callTool(id: 2, name: "XcodeListWindows", arguments: [:])
        _ = (initialize, call)
    }

    /// A sample in `Sources/XcodeMCPProtocol/Tools/RenderPreview.swift`.
    static func renderPreviewSample1() throws {
        let call = XcodeMCPTools.RenderPreview(
            scope: .workspace("workspace-1"),
            sourceFilePath: "/tmp/ExampleApp/ExampleApp/ContentView.swift"
        )
        let request = try MCPMessages.callTool(id: 3, call)
        _ = request
    }

    /// A sample in `Sources/XcodeMCPProtocol/XcodeMCPProtocol.docc/XcodeMCPProtocol.md`.
    static func catalogSample1(line: Data) throws {
        var lines: [Data] = []
        lines.append(
            try JSONRPCMessage.request(
                MCPMessages.initialize(
                    id: 1,
                    protocolVersion: .v20250618,
                    clientInfo: MCPImplementation(name: "ExampleClient", version: "1.0.0")
                )
            ).encodedLine())
        lines.append(try JSONRPCMessage.notification(MCPMessages.initialized()).encodedLine())

        let preview = XcodeMCPTools.RenderPreview(
            scope: .workspace("workspace-1"),
            sourceFilePath: "/tmp/ExampleApp/ExampleApp/ContentView.swift"
        )
        lines.append(try JSONRPCMessage.request(MCPMessages.callTool(id: 2, preview)).encodedLine())

        // Later, for each line read from the server's stdout:
        let message = try JSONRPCMessage.decode(line: line)
        let result = try MCPMessages.decodeResult(MCPCallToolResult.self, from: message)
        let output = try XcodeMCPTools.RenderPreview.decodeOutput(from: result)
        // output.snapshot?.path is the PNG Xcode wrote.
        _ = (lines, output)
    }

    /// A sample in `Sources/XcodeMCPProtocol/XcodeMCPToolCall.swift`.
    static func toolCallSample1(response: JSONRPCMessage) throws {
        let call = XcodeMCPTools.XcodeListSchemes(scope: .workspace("workspace-1"))
        let request = try MCPMessages.callTool(id: 7, call)
        // … send `request`, receive `response` …
        let result = try MCPMessages.decodeResult(MCPCallToolResult.self, from: response)
        let schemes = try XcodeMCPTools.XcodeListSchemes.decodeOutput(from: result)
        _ = (request, schemes)
    }
}
