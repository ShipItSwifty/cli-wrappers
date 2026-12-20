import Foundation
import SwiftyShell
import XcodeBuildKit

/// Compiles the Swift samples in XcodeBuildKit's DocC catalog and doc comments. Never called.
enum XcodeBuildKitSnippets {
    /// A sample in `Sources/XcodeBuildKit/XcodeBuild.swift`.
    static func xcodeBuildSample1(shell: ShellContext) async throws {
        let output = try await XcodeBuild(context: shell)
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .option(.destination(.generic(platform: .iOSSimulator)))
            .option(.derivedDataPath("./build/DerivedData"))
            .buildForTesting()
            .run()
        _ = output
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuild.swift`.
    static func xcodeBuildSample2(shell: ShellContext) async throws {
        let output = try await XcodeBuild(context: shell)
            .option(.xctestrun("./build/DerivedData/Build/Products/App_iphonesimulator.xctestrun"))
            .option(.destination(.simulator(name: "iPhone 16")))
            .testWithoutBuilding()
            .run()
        _ = output
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuildDestinationSpecifier.swift`.
    static func xcodeBuildDestinationSpecifierSample1() async throws {
        let option = XcodeBuildOption.destination(.simulator(name: "iPhone 16", os: "18.2"))
        _ = option
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuildKit.docc/XcodeBuildKit.md`.
    static func xcodeBuildKitCatalogSample1(shell: ShellContext, udid: String) async throws {
        let output = try await XcodeBuild(context: shell)
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .option(.destination(.id(platform: .iOSSimulator, id: udid)))
            .option(.parallelTestingEnabled(true))
            .test()
            .run()
        _ = output
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuildKit.docc/XcodeBuildKit.md`.
    static func xcodeBuildKitCatalogSample2(shell: ShellContext) async throws {
        let plans = XcodeBuild(context: shell)
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .option(XcodeBuildOption("-json"))
            .custom(["-showTestPlans"])
        _ = plans
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuild.swift`.
    static func xcodeBuildSample3(shell: ShellContext) {
        // xcodebuild -version -sdk iphonesimulator SDKVersion
        let sdkVersion = XcodeBuild(context: shell).option(.sdk("iphonesimulator")).version(infoItem: "SDKVersion")
        _ = sdkVersion
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuildKit.docc/XcodeBuildKit.md`.
    static func xcodeBuildKitCatalogSample3(shell: ShellContext) {
        // xcodebuild -project App.xcodeproj -target App clean install
        let install = XcodeBuild(context: shell)
            .project("App.xcodeproj")
            .option(.target("App"))
            .actions([.clean, .install])
        _ = install
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuildKit.docc/XcodeBuildKit.md`.
    static func xcodeBuildKitCatalogSample4(shell: ShellContext) {
        let command = XcodeBuild(context: shell)
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .option(XcodeBuildOption("-newFlag", "value"))
            .custom(["-newAction"])
        _ = command
    }

    /// A sample in `Sources/XcodeBuildKit/XcodeBuildKit.docc/XcodeBuildKit.md`.
    static func xcodeBuildKitCatalogSample5(shell: ShellContext) {
        let builder = XcodeBuild(context: shell)
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .option(.allowProvisioningUpdates)
        let archive = builder.archive(path: "build/App.xcarchive")
        // xcodebuild -exportArchive -archivePath build/App.xcarchive -exportOptionsPlist ExportOptions.plist -allowProvisioningUpdates
        let export = builder.exportArchive(archivePath: "build/App.xcarchive", exportOptionsPlist: "ExportOptions.plist")
        _ = archive
        _ = export
    }
}
