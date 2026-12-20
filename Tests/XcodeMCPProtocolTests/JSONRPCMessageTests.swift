import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("JSONRPCMessage")
struct JSONRPCMessageTests {
    private static func decode(_ line: String) throws -> JSONRPCMessage {
        try JSONRPCMessage.decode(line: Data(line.utf8))
    }

    private static func tree(_ data: Data) throws -> MCPJSONValue {
        try JSONDecoder().decode(MCPJSONValue.self, from: data)
    }

    @Test(
        "decode(line:) classifies requests, notifications, results, and errors",
        arguments: [
            (
                #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#,
                .request(JSONRPCRequest(id: 1, method: "tools/list"))
            ),
            (
                #"{"jsonrpc":"2.0","id":"a-1","method":"ping","params":{}}"#,
                .request(JSONRPCRequest(id: "a-1", method: "ping", params: [:]))
            ),
            (
                #"{"jsonrpc":"2.0","method":"notifications/progress","params":{"progress":1}}"#,
                .notification(JSONRPCNotification(method: "notifications/progress", params: ["progress": 1]))
            ),
            (
                #"{"jsonrpc":"2.0","id":null,"method":"notifications/initialized"}"#,
                .notification(JSONRPCNotification(method: "notifications/initialized"))
            ),
            (#"{"jsonrpc":"2.0","id":2,"result":{"tools":[]}}"#, .result(id: 2, ["tools": []])),
            (#"{"jsonrpc":"2.0","id":"b","result":null}"#, .result(id: "b", nil)),
            (
                #"{"jsonrpc":"2.0","id":3,"error":{"code":-32601,"message":"Method not found"}}"#,
                .error(id: 3, JSONRPCError(code: JSONRPCError.methodNotFound, message: "Method not found"))
            ),
            (
                #"{"jsonrpc":"2.0","id":null,"error":{"code":-32700,"message":"Parse error","data":{"at":4}}}"#,
                .error(id: nil, JSONRPCError(code: JSONRPCError.parseError, message: "Parse error", data: ["at": 4]))
            ),
            (#"{"id":4,"result":true}"#, .result(id: 4, true)),
        ] as [(String, JSONRPCMessage)]
    )
    func classification(line: String, expected: JSONRPCMessage) throws {
        #expect(try Self.decode(line) == expected)
        #expect(try Self.decode(line + "\n") == expected)
    }

    @Test(
        "decode(line:) rejects anything that is not one message",
        arguments: [
            #"{"jsonrpc":"2.0","id":1}"#,
            #"{"jsonrpc":"2.0","result":{}}"#,
            #"[{"jsonrpc":"2.0","id":1,"method":"ping"}]"#,
            #"{"jsonrpc":"2.0","id":1.5,"method":"ping"}"#,
            "not json",
        ]
    )
    func rejection(line: String) {
        #expect(throws: (any Error).self) { try Self.decode(line) }
    }

    @Test(
        "encodedLine renders jsonrpc 2.0 and round-trips",
        arguments: [
            (
                .request(JSONRPCRequest(id: 1, method: "ping")),
                ["jsonrpc": "2.0", "id": 1, "method": "ping"]
            ),
            (
                .request(JSONRPCRequest(id: "x", method: "tools/call", params: ["name": "XcodeListWindows"])),
                ["jsonrpc": "2.0", "id": "x", "method": "tools/call", "params": ["name": "XcodeListWindows"]]
            ),
            (
                .notification(JSONRPCNotification(method: "notifications/initialized")),
                ["jsonrpc": "2.0", "method": "notifications/initialized"]
            ),
            (.result(id: 5, ["ok": true]), ["jsonrpc": "2.0", "id": 5, "result": ["ok": true]]),
            (.result(id: 6, nil), ["jsonrpc": "2.0", "id": 6, "result": nil]),
            (
                .error(id: nil, JSONRPCError(code: -32_700, message: "Parse error")),
                ["jsonrpc": "2.0", "id": nil, "error": ["code": -32_700, "message": "Parse error"]]
            ),
            (
                .error(id: 7, JSONRPCError(code: 1, message: "m", data: "d")),
                ["jsonrpc": "2.0", "id": 7, "error": ["code": 1, "message": "m", "data": "d"]]
            ),
        ] as [(JSONRPCMessage, MCPJSONValue)]
    )
    func encoding(message: JSONRPCMessage, expected: MCPJSONValue) throws {
        let line = try message.encodedLine()
        #expect(try Self.tree(line) == expected)
        #expect(try JSONRPCMessage.decode(line: line) == message)
    }

    @Test("encodedLine ends in exactly one newline even when a string contains newlines")
    func oneLine() throws {
        let message = JSONRPCMessage.request(JSONRPCRequest(id: 1, method: "tools/call", params: ["text": "a\nb\r\nc"]))
        let line = try message.encodedLine()
        #expect(line.last == 0x0A)
        #expect(line.filter { $0 == 0x0A }.count == 1)
        #expect(try JSONRPCMessage.decode(line: line) == message)
    }

    @Test("Requests and notifications encode jsonrpc on their own and omit nil params")
    func standaloneEncoding() throws {
        let request = try Self.tree(JSONEncoder().encode(JSONRPCRequest(id: 1, method: "ping")))
        #expect(request == ["jsonrpc": "2.0", "id": 1, "method": "ping"])
        let notification = try Self.tree(JSONEncoder().encode(JSONRPCNotification(method: "n", params: [1])))
        #expect(notification == ["jsonrpc": "2.0", "method": "n", "params": [1]])
        #expect(try JSONDecoder().decode(JSONRPCRequest.self, from: JSONEncoder().encode(JSONRPCRequest(id: "r", method: "m"))).id == "r")
    }

    @Test("Reserved error codes match JSON-RPC 2.0")
    func errorCodes() {
        #expect(
            [
                JSONRPCError.parseError, JSONRPCError.invalidRequest, JSONRPCError.methodNotFound, JSONRPCError.invalidParams,
                JSONRPCError.internalError,
            ]
                == [-32_700, -32_600, -32_601, -32_602, -32_603] as [Int])
    }
}
