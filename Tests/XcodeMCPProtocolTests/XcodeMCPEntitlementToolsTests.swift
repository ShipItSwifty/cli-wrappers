import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPEntitlementTools")
struct XcodeMCPEntitlementToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> JSONValue {
        .object(try call.arguments())
    }

    @Test(
        "AddEntitlement renders the type tag and exactly one matching value key",
        arguments: [
            (XcodeMCPTools.AddEntitlement.Value.bool(true), ["entitlementValueType": "bool", "entitlementValue": "true"]),
            (.bool(false), ["entitlementValueType": "bool", "entitlementValue": "false"]),
            (.string("group.com.example.app"), ["entitlementValueType": "string", "entitlementValue": "group.com.example.app"]),
            (.int(-3), ["entitlementValueType": "int", "entitlementValue": "-3"]),
            (.stringArray(["a", "b"]), ["entitlementValueType": "stringArray", "entitlementValueItems": ["a", "b"]]),
            (.stringArray([]), ["entitlementValueType": "stringArray", "entitlementValueItems": []]),
            (.dictionary(json: #"{"k":1}"#), ["entitlementValueType": "dictionary", "entitlementDictionaryItems": #"{"k":1}"#]),
        ] as [(XcodeMCPTools.AddEntitlement.Value, [String: JSONValue])]
    )
    func addEntitlement(value: XcodeMCPTools.AddEntitlement.Value, expected: [String: JSONValue]) throws {
        let call = XcodeMCPTools.AddEntitlement(
            scope: .tab("windowtab1"), targetName: "ExampleApp", entitlementKey: "com.apple.security.application-groups", value: value)
        let base: [String: JSONValue] = [
            "tabIdentifier": "windowtab1", "targetName": "ExampleApp", "entitlementKey": "com.apple.security.application-groups",
        ]
        #expect(try Self.arguments(call) == .object(base.merging(expected) { _, new in new }))
        #expect(XcodeMCPTools.AddEntitlement.name.rawValue == "AddEntitlement")
    }

    @Test(
        "AddInfoPlist renders the type tag and exactly one matching value key",
        arguments: [
            (XcodeMCPTools.AddInfoPlist.Value.bool(true), ["infoPlistValueType": "bool", "infoPlistValue": "true"]),
            (.string("Scans documents"), ["infoPlistValueType": "string", "infoPlistValue": "Scans documents"]),
            (.int(42), ["infoPlistValueType": "int", "infoPlistValue": "42"]),
            (.stringArray(["fetch"]), ["infoPlistValueType": "stringArray", "infoPlistValueItems": ["fetch"]]),
            (.dictionary(json: "{}"), ["infoPlistValueType": "dictionary", "infoPlistDictionaryItems": "{}"]),
            (.dictionaryArray(json: "[{}]"), ["infoPlistValueType": "dictionaryArray", "infoPlistDictionaryItems": "[{}]"]),
        ] as [(XcodeMCPTools.AddInfoPlist.Value, [String: JSONValue])]
    )
    func addInfoPlist(value: XcodeMCPTools.AddInfoPlist.Value, expected: [String: JSONValue]) throws {
        let call = XcodeMCPTools.AddInfoPlist(
            scope: .workspace("ws-1"), targetName: "ExampleApp", infoPlistKey: "NSCameraUsageDescription", value: value,
            projectPath: "/tmp/ExampleApp/ExampleApp.xcodeproj")
        let base: [String: JSONValue] = [
            "workspaceIdentifier": "ws-1", "targetName": "ExampleApp", "infoPlistKey": "NSCameraUsageDescription",
            "projectPath": "/tmp/ExampleApp/ExampleApp.xcodeproj",
        ]
        #expect(try Self.arguments(call) == .object(base.merging(expected) { _, new in new }))
        #expect(XcodeMCPTools.AddInfoPlist.name.rawValue == "AddInfoPlist")
    }

    @Test("AddEntitlement and AddInfoPlist decode minimal and full results")
    func outputs() throws {
        let minimal = MCPCallToolResult(structuredContent: ["result": true])
        let full = MCPCallToolResult(structuredContent: ["result": false, "errorDescription": "Target not found"])
        #expect(try XcodeMCPTools.AddEntitlement.decodeOutput(from: minimal).result)
        #expect(try XcodeMCPTools.AddEntitlement.decodeOutput(from: full).errorDescription == "Target not found")
        #expect(try XcodeMCPTools.AddInfoPlist.decodeOutput(from: minimal).errorDescription == nil)
        #expect(try XcodeMCPTools.AddInfoPlist.decodeOutput(from: full).result == false)
    }
}
