import Testing

@testable import XcodeMCPProtocol

extension XcodeMCPSchemaConformanceTests {
    static let localizationAndDeviceToolsEntries: [Entry] = [
        Entry { XcodeMCPTools.LocalizationPlanner(scope: $0, targetLocaleIdentifiers: ["example-targetLocaleIdentifier"]) },
        Entry {
            XcodeMCPTools.LocalizationStatus(scope: $0, queryKind: .translation, filePath: "example-filePath", locale: "example-locale")
        },
        Entry {
            XcodeMCPTools.StringCatalogRead(
                scope: $0, filePath: "example-filePath", keyLimit: 2, locale: "example-locale", offset: 2, query: "example-query")
        },
        Entry {
            XcodeMCPTools.StringCatalogReadMetadata(
                scope: $0, filePath: "example-filePath", stringKeys: ["example-stringKey"], locale: "example-locale")
        },
        Entry {
            XcodeMCPTools.StringCatalogTranslationContext(
                scope: $0, filePath: "example-filePath", stringKey: "example-stringKey",
                targetLocaleIdentifier: "example-targetLocaleIdentifier")
        },
        Entry {
            XcodeMCPTools.StringCatalogWriteStrings(
                scope: $0, filePath: "example-filePath", remove: ["example-removeItem"],
                strings: [
                    .init(
                        key: "example-key", comment: "example-comment", generateSymbol: true, managementState: "example-managementState",
                        reviewState: [.init(locale: "example-locale", needsReview: true)], shouldTranslate: true,
                        sourceValue: "example-sourceValue")
                ])
        },
        Entry {
            XcodeMCPTools.StringCatalogWriteTranslation(
                scope: $0, filePath: "example-filePath", stringKey: "example-stringKey",
                targetLocaleIdentifier: "example-targetLocaleIdentifier", stringSetTranslation: ["example-stringSetTranslationItem"],
                templateTranslation: .init(
                    substitutions: [.init(name: "count", argNum: 1, formatSpecifier: "lld", variants: ["one": "%arg item"])],
                    template: "example-template"), translation: "example-translation",
                variationTranslation: .init(
                    topLevelVariation: ["k": "v"],
                    substitutions: [.init(name: "count", argNum: 1, formatSpecifier: "lld", variants: ["one": "%arg item"])]))
        },
        Entry { _ in
            XcodeMCPTools.DeviceInteractionStartSession(
                deviceIdentifier: "example-deviceIdentifier", sessionIdentifier: "example-sessionIdentifier")
        },
        Entry {
            XcodeMCPTools.DeviceInteractionStartWorkspaceSession(
                scope: $0, sessionIdentifier: "example-sessionIdentifier", deviceIdentifier: "example-deviceIdentifier")
        },
        Entry {
            XcodeMCPTools.DeviceInteractionInstallAndRun(
                scope: $0, interactionSessionKey: "example-interactionSessionKey", commandLineArguments: ["example-commandLineArgument"],
                environmentVariables: ["k": "v"])
        },
        Entry { _ in
            XcodeMCPTools.DeviceInteractionSynthesize(
                interactSessionKey: "example-interactSessionKey", activationBundleID: "example-activationBundleId",
                interactionCommand: "example-interactionCommand")
        },
        Entry { _ in XcodeMCPTools.DeviceInteractionEndSession(interactionSessionKey: "example-interactionSessionKey") },
        Entry {
            XcodeMCPTools.GetTopCrashIssues(
                scope: $0, appVersion: "example-app_version", bundleID: "example-bundle_id", count: 2, isBeta: true,
                platform: "example-platform")
        },
        Entry {
            XcodeMCPTools.GetCrashIssueLogs(
                scope: $0, signatureName: "example-signature_name", appVersion: "example-app_version", bundleID: "example-bundle_id",
                isBeta: true, platform: "example-platform")
        },
        Entry {
            XcodeMCPTools.GetTopFieldPerformanceIssues(
                scope: $0, diagnosticType: "example-diagnostic_type", appVersion: "example-app_version", bundleID: "example-bundle_id",
                isBeta: true, platform: "example-platform")
        },
        Entry {
            XcodeMCPTools.GetFieldPerformanceIssueLogs(
                scope: $0, appVersion: "example-app_version", diagnosticType: "example-diagnostic_type",
                signatureName: "example-signature_name", bundleID: "example-bundle_id", isBeta: true, platform: "example-platform")
        },
        Entry { _ in XcodeMCPTools.XcodeMessageSend(workspaceIdentifier: "id-1", message: "example-message", params: ["k": "v"]) },
    ]

    @Test(
        "Localization, device, and Organizer tools: encoded arguments match the tool's inputSchema",
        arguments: localizationAndDeviceToolsEntries)
    func localizationAndDeviceToolsInput(entry: Entry) throws {
        try Self.checkInput(entry)
    }

    @Test(
        "Localization, device, and Organizer tools: instances of the tool's outputSchema decode into Output",
        arguments: localizationAndDeviceToolsEntries)
    func localizationAndDeviceToolsOutput(entry: Entry) throws {
        try Self.checkOutput(entry)
    }
}
