import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("MCPJSONValue")
struct MCPJSONValueTests {
    private static func decode(_ json: String) throws -> MCPJSONValue {
        try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
    }

    @Test(
        "Decoding keeps bool, int, double, string, null, array, and object apart",
        arguments: [
            ("true", .bool(true)),
            ("false", .bool(false)),
            ("0", .int(0)),
            ("1", .int(1)),
            ("-42", .int(-42)),
            ("1.5", .double(1.5)),
            ("-0.25", .double(-0.25)),
            ("\"1\"", .string("1")),
            ("\"true\"", .string("true")),
            ("null", .null),
            ("[1, \"a\", false, null]", .array([.int(1), .string("a"), .bool(false), .null])),
            ("{\"a\": {\"b\": [2.5]}}", .object(["a": .object(["b": .array([.double(2.5)])])])),
        ] as [(String, MCPJSONValue)]
    )
    func discrimination(json: String, expected: MCPJSONValue) throws {
        #expect(try Self.decode(json) == expected)
    }

    @Test("Literals build the matching cases")
    func literals() {
        let value: MCPJSONValue = ["s": "x", "i": 3, "d": 0.5, "b": true, "n": nil, "a": [1, "two"]]
        #expect(
            value
                == .object([
                    "s": .string("x"), "i": .int(3), "d": .double(0.5), "b": .bool(true), "n": .null,
                    "a": .array([.int(1), .string("two")]),
                ]))
    }

    @Test("A repeated key in a dictionary literal keeps the last value")
    func repeatedKey() {
        let value: MCPJSONValue = ["a": 1, "a": 2]
        #expect(value == .object(["a": .int(2)]))
    }

    @Test("The subscript reads object members and is nil otherwise")
    func subscripts() {
        let value: MCPJSONValue = ["a": ["b": "c"]]
        #expect(value["a"]?["b"] == .string("c"))
        #expect(value["missing"] == nil)
        #expect(MCPJSONValue.array([1])["a"] == nil)
        #expect(MCPJSONValue.string("a")["a"] == nil)
    }

    @Test("Encoding and decoding round-trip every case")
    func roundTrip() throws {
        let value: MCPJSONValue = [
            "null": nil, "bool": false, "int": -7, "double": 2.5, "string": "line\nbreak/slash",
            "array": [[], [:], 1], "object": ["nested": ["deep": true]],
        ]
        let data = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(MCPJSONValue.self, from: data) == value)
    }

    @Test("init(encoding:) and decode(_:) convert through Codable types")
    func codableBridge() throws {
        let implementation = MCPImplementation(name: "ExampleClient", version: "1.0.0")
        let value = try MCPJSONValue(encoding: implementation)
        #expect(value == ["name": "ExampleClient", "version": "1.0.0"])
        #expect(try value.decode(MCPImplementation.self) == implementation)
        #expect(throws: DecodingError.self) { try MCPJSONValue.string("x").decode(MCPImplementation.self) }
    }
}
