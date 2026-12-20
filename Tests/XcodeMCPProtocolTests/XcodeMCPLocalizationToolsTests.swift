import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPLocalizationTools")
struct XcodeMCPLocalizationToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("LocalizationPlanner has its wire name and encodes only the fields that are set")
    func localizationPlannerArguments() throws {
        #expect(XcodeMCPTools.LocalizationPlanner.name.rawValue == "LocalizationPlanner")
        #expect(
            try Self.arguments(XcodeMCPTools.LocalizationPlanner(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.LocalizationPlanner(scope: .workspace("ws-1"), targetLocaleIdentifiers: ["example-targetLocaleIdentifier"]))
                == ["workspaceIdentifier": "ws-1", "targetLocaleIdentifiers": ["example-targetLocaleIdentifier"]])
    }

    @Test("LocalizationPlanner decodes a minimal and a full result")
    func localizationPlannerOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.LocalizationPlanner.self,
            #"{"localizableFiles":[{"files":[{"path":"example","targets":["example"]}],"projectPath":"example"}]}"#)
        let full = try Self.output(
            XcodeMCPTools.LocalizationPlanner.self,
            #"{"changesMade":"example","localizableFiles":[{"files":[{"path":"example","targets":["example"]}],"projectPath":"example"}],"stepsFailed":"example","suggestions":"example"}"#
        )
        #expect(full.changesMade != nil)
        #expect(full.stepsFailed != nil)
        #expect(full.suggestions != nil)
    }

    @Test("LocalizationStatus has its wire name and encodes only the fields that are set")
    func localizationStatusArguments() throws {
        #expect(XcodeMCPTools.LocalizationStatus.name.rawValue == "LocalizationStatus")
        #expect(
            try Self.arguments(XcodeMCPTools.LocalizationStatus(scope: .tab("windowtab1"), queryKind: .translation))
                == ["tabIdentifier": "windowtab1", "queryKind": "translation"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.LocalizationStatus(
                    scope: .workspace("ws-1"), queryKind: .translation, filePath: "example-filePath", locale: "example-locale"))
                == ["workspaceIdentifier": "ws-1", "queryKind": "translation", "filePath": "example-filePath", "locale": "example-locale"])
    }

    @Test("LocalizationStatus decodes a minimal and a full result")
    func localizationStatusOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.LocalizationStatus.self,
            #"{"catalogs":[{"filePath":"example"}],"projectLocales":[{"developmentLocale":"example","locales":["example"],"projectName":"example"}],"queryKind":"example"}"#
        )
        let full = try Self.output(
            XcodeMCPTools.LocalizationStatus.self,
            #"{"catalogs":[{"byLocale":[{"counts":{"k":"v"},"localeIdentifier":"example"}],"catalogCounts":{"k":"v"},"filePath":"example"}],"projectLocales":[{"developmentLocale":"example","locales":["example"],"projectName":"example"}],"queryKind":"example"}"#
        )
        #expect(full.catalogs.first?.byLocale != nil)
        #expect(full.catalogs.first?.catalogCounts != nil)
    }

    @Test("StringCatalogRead has its wire name and encodes only the fields that are set")
    func stringCatalogReadArguments() throws {
        #expect(XcodeMCPTools.StringCatalogRead.name.rawValue == "StringCatalogRead")
        #expect(
            try Self.arguments(XcodeMCPTools.StringCatalogRead(scope: .tab("windowtab1"), filePath: "example-filePath"))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogRead(
                    scope: .workspace("ws-1"), filePath: "example-filePath", keyLimit: 2, locale: "example-locale", offset: 2,
                    query: "example-query"))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "keyLimit": 2, "locale": "example-locale", "offset": 2,
                    "query": "example-query",
                ])
    }

    @Test("StringCatalogRead decodes a minimal and a full result")
    func stringCatalogReadOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.StringCatalogRead.self, #"{"filePath":"example","returnedCount":3,"stringKeys":["example"],"total":3}"#)
        let full = try Self.output(
            XcodeMCPTools.StringCatalogRead.self,
            #"{"filePath":"example","nextOffset":3,"query":"example","returnedCount":3,"stringKeys":["example"],"total":3}"#
        )
        #expect(full.nextOffset != nil)
        #expect(full.query != nil)
    }

    @Test("StringCatalogReadMetadata has its wire name and encodes only the fields that are set")
    func stringCatalogReadMetadataArguments() throws {
        #expect(XcodeMCPTools.StringCatalogReadMetadata.name.rawValue == "StringCatalogReadMetadata")
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogReadMetadata(
                    scope: .tab("windowtab1"), filePath: "example-filePath", stringKeys: ["example-stringKey"]))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath", "stringKeys": ["example-stringKey"]])
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogReadMetadata(
                    scope: .workspace("ws-1"), filePath: "example-filePath", stringKeys: ["example-stringKey"], locale: "example-locale"))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "stringKeys": ["example-stringKey"],
                    "locale": "example-locale",
                ])
    }

    @Test("StringCatalogReadMetadata decodes a minimal and a full result")
    func stringCatalogReadMetadataOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.StringCatalogReadMetadata.self,
            #"{"filePath":"example","metadata":[{"extractionState":"example","shouldTranslate":true,"sourceValues":{"sourceLocaleIdentifier":"example"},"stringKey":"example"}]}"#
        )
        let full = try Self.output(
            XcodeMCPTools.StringCatalogReadMetadata.self,
            #"{"filePath":"example","metadata":[{"appearances":[{"k":1}],"comment":"example","extractionState":"example","isStringSet":true,"shouldTranslate":true,"sourceValues":{"setValues":["example"],"sourceLocaleIdentifier":"example","value":"example","variationDescription":"example"},"stringKey":"example","symbolName":"example","symbolUnavailableReason":"example","translation":{"k":"v"},"translationStates":["example"],"usageLocations":[{"k":1}],"validationIssues":[{"localeIdentifier":"example","message":"example","severity":"example","suggestedFixes":[{"k":1}]}]}],"symbolsUnavailableReason":"example","unresolvedKeys":["example"],"usageDataUnavailable":"example"}"#
        )
        #expect(full.metadata.first?.appearances != nil)
        #expect(full.metadata.first?.comment != nil)
        #expect(full.metadata.first?.isStringSet != nil)
        #expect(full.metadata.first?.symbolName != nil)
        #expect(full.metadata.first?.symbolUnavailableReason != nil)
        #expect(full.metadata.first?.translation != nil)
        #expect(full.metadata.first?.translationStates != nil)
        #expect(full.metadata.first?.usageLocations != nil)
        #expect(full.metadata.first?.validationIssues != nil)
        #expect(full.symbolsUnavailableReason != nil)
        #expect(full.unresolvedKeys != nil)
        #expect(full.usageDataUnavailable != nil)
    }

    @Test("StringCatalogTranslationContext has its wire name and encodes only the fields that are set")
    func stringCatalogTranslationContextArguments() throws {
        #expect(XcodeMCPTools.StringCatalogTranslationContext.name.rawValue == "StringCatalogTranslationContext")
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogTranslationContext(
                    scope: .tab("windowtab1"), filePath: "example-filePath", stringKey: "example-stringKey",
                    targetLocaleIdentifier: "example-targetLocaleIdentifier"))
                == [
                    "tabIdentifier": "windowtab1", "filePath": "example-filePath", "stringKey": "example-stringKey",
                    "targetLocaleIdentifier": "example-targetLocaleIdentifier",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogTranslationContext(
                    scope: .workspace("ws-1"), filePath: "example-filePath", stringKey: "example-stringKey",
                    targetLocaleIdentifier: "example-targetLocaleIdentifier"))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "stringKey": "example-stringKey",
                    "targetLocaleIdentifier": "example-targetLocaleIdentifier",
                ])
    }

    @Test("StringCatalogTranslationContext decodes a minimal and a full result")
    func stringCatalogTranslationContextOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.StringCatalogTranslationContext.self,
            #"{"nextSteps":"example","shouldTranslate":true,"similarStrings":[{"k":1}],"sourceValues":{"sourceLocaleIdentifier":"example"},"translations":[{"k":1}],"usageLocations":[{"k":1}]}"#
        )
        let full = try Self.output(
            XcodeMCPTools.StringCatalogTranslationContext.self,
            #"{"appearances":[{"k":1}],"comment":"example","isStringSet":true,"nextSteps":"example","relevantPluralCases":["example"],"shouldTranslate":true,"similarStrings":[{"k":1}],"sourcePluralCasesToAdd":["example"],"sourceValues":{"setValues":["example"],"sourceLocaleIdentifier":"example","value":"example","variationDescription":"example"},"supportedDevices":["example"],"translations":[{"k":1}],"usageDataUnavailable":"example","usageLocations":[{"k":1}]}"#
        )
        #expect(full.appearances != nil)
        #expect(full.comment != nil)
        #expect(full.isStringSet != nil)
        #expect(full.relevantPluralCases != nil)
        #expect(full.sourcePluralCasesToAdd != nil)
        #expect(full.supportedDevices != nil)
        #expect(full.usageDataUnavailable != nil)
    }

    @Test("StringCatalogWriteStrings has its wire name and encodes only the fields that are set")
    func stringCatalogWriteStringsArguments() throws {
        #expect(XcodeMCPTools.StringCatalogWriteStrings.name.rawValue == "StringCatalogWriteStrings")
        #expect(
            try Self.arguments(XcodeMCPTools.StringCatalogWriteStrings(scope: .tab("windowtab1"), filePath: "example-filePath"))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogWriteStrings(
                    scope: .workspace("ws-1"), filePath: "example-filePath", remove: ["example-removeItem"],
                    strings: [
                        .init(
                            key: "example-key", comment: "example-comment", generateSymbol: true,
                            managementState: "example-managementState", reviewState: [.init(locale: "example-locale", needsReview: true)],
                            shouldTranslate: true, sourceValue: "example-sourceValue")
                    ]))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "remove": ["example-removeItem"],
                    "strings": [
                        [
                            "key": "example-key", "comment": "example-comment", "generateSymbol": true,
                            "managementState": "example-managementState",
                            "reviewState": [["locale": "example-locale", "needsReview": true]], "shouldTranslate": true,
                            "sourceValue": "example-sourceValue",
                        ]
                    ],
                ])
    }

    @Test("StringCatalogWriteStrings decodes a minimal and a full result")
    func stringCatalogWriteStringsOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.StringCatalogWriteStrings.self,
            #"{"counts":{"added":3,"blocked":3,"removed":3,"updated":3},"filePath":"example","results":[{"key":"example","outcome":"example"}]}"#
        )
        let full = try Self.output(
            XcodeMCPTools.StringCatalogWriteStrings.self,
            #"{"counts":{"added":3,"blocked":3,"removed":3,"updated":3},"filePath":"example","newValidationIssues":[{"issues":[{"localeIdentifier":"example","message":"example","severity":"example","suggestedFixes":[{"k":1}]}],"key":"example"}],"results":[{"key":"example","notApplied":[{"field":"example","localeIdentifier":"example","reason":"example"}],"outcome":"example","reason":"example","sourcePluralCasesToAdd":["example"],"symbol":"example"}]}"#
        )
        #expect(full.newValidationIssues != nil)
        #expect(full.results.first?.notApplied != nil)
        #expect(full.results.first?.notApplied?.first?.localeIdentifier != nil)
        #expect(full.results.first?.reason != nil)
        #expect(full.results.first?.sourcePluralCasesToAdd != nil)
        #expect(full.results.first?.symbol != nil)
    }

    @Test("StringCatalogWriteTranslation has its wire name and encodes only the fields that are set")
    func stringCatalogWriteTranslationArguments() throws {
        #expect(XcodeMCPTools.StringCatalogWriteTranslation.name.rawValue == "StringCatalogWriteTranslation")
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogWriteTranslation(
                    scope: .tab("windowtab1"), filePath: "example-filePath", stringKey: "example-stringKey",
                    targetLocaleIdentifier: "example-targetLocaleIdentifier"))
                == [
                    "tabIdentifier": "windowtab1", "filePath": "example-filePath", "stringKey": "example-stringKey",
                    "targetLocaleIdentifier": "example-targetLocaleIdentifier",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.StringCatalogWriteTranslation(
                    scope: .workspace("ws-1"), filePath: "example-filePath", stringKey: "example-stringKey",
                    targetLocaleIdentifier: "example-targetLocaleIdentifier", stringSetTranslation: ["example-stringSetTranslationItem"],
                    templateTranslation: .init(
                        substitutions: [.init(name: "count", argNum: 1, formatSpecifier: "lld", variants: ["one": "%arg item"])],
                        template: "example-template"), translation: "example-translation",
                    variationTranslation: .init(
                        topLevelVariation: ["k": "v"],
                        substitutions: [.init(name: "count", argNum: 1, formatSpecifier: "lld", variants: ["one": "%arg item"])])))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "stringKey": "example-stringKey",
                    "targetLocaleIdentifier": "example-targetLocaleIdentifier",
                    "stringSetTranslation": ["example-stringSetTranslationItem"],
                    "templateTranslation": [
                        "substitutions": [["name": "count", "argNum": 1, "formatSpecifier": "lld", "variants": ["one": "%arg item"]]],
                        "template": "example-template",
                    ], "translation": "example-translation",
                    "variationTranslation": [
                        "topLevelVariation": ["k": "v"],
                        "substitutions": [["name": "count", "argNum": 1, "formatSpecifier": "lld", "variants": ["one": "%arg item"]]],
                    ],
                ])
    }

    @Test("StringCatalogWriteTranslation decodes a minimal and a full result")
    func stringCatalogWriteTranslationOutput() throws {
        _ = try Self.output(XcodeMCPTools.StringCatalogWriteTranslation.self, #"{"message":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.StringCatalogWriteTranslation.self,
            #"{"message":"example","success":true}"#
        )
        _ = full
    }
}
