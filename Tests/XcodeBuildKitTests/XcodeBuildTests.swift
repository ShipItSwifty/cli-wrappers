import Foundation
import SwiftyShell
import Testing

@testable import XcodeBuildKit

@Suite("XcodeBuild")
struct XcodeBuildTests {
    private func xcodebuild() -> XcodeBuild {
        XcodeBuild(context: ShellContext(environment: [:]), executablePath: "xcodebuild")
    }

    @Test func defaultsToTheXcodebuildExecutableWithNoArguments() {
        let command = XcodeBuild(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "xcodebuild")
        #expect(command.arguments.isEmpty)
        #expect(
            XcodeBuild(context: ShellContext(environment: [:]), executablePath: "/usr/bin/xcodebuild").command().executableName
                == "/usr/bin/xcodebuild")
    }

    @Test func rendersContainerOptionsSettingsThenAction() {
        let command = xcodebuild()
            .project("App.xcodeproj")
            .option(.scheme("App"))
            .option(.sdk("iphonesimulator"))
            .buildSetting("SWIFT_VERSION", "6.1")
            .build()
            .command()

        #expect(
            command.arguments == [
                "-project", "App.xcodeproj",
                "-scheme", "App",
                "-sdk", "iphonesimulator",
                "SWIFT_VERSION=6.1",
                "build",
            ])
    }

    @Test func containerRendersBeforeOptionsWhateverTheCallOrder() {
        let arguments = xcodebuild().option(.scheme("App")).test().workspace("App.xcworkspace").command().arguments
        #expect(arguments == ["-workspace", "App.xcworkspace", "-scheme", "App", "test"])
    }

    @Test func operationBuildersPlaceActionsAfterBuildSettings() {
        let build = xcodebuild()
            .project("App.xcodeproj")
            .option(.scheme("App"))
            .buildSetting("SWIFT_VERSION", "6")
            .build(clean: true)
            .command()
        let test = xcodebuild().workspace("App.xcworkspace").option(.scheme("App")).test().command()
        let archive = xcodebuild()
            .option(.scheme("App"))
            .buildSetting("SKIP_INSTALL", "NO")
            .archive(path: "/tmp/App.xcarchive")
            .command()

        #expect(
            build.arguments == [
                "-project", "App.xcodeproj", "-scheme", "App", "SWIFT_VERSION=6", "clean", "build",
            ])
        #expect(test.arguments == ["-workspace", "App.xcworkspace", "-scheme", "App", "test"])
        #expect(
            archive.arguments == [
                "-scheme", "App", "-archivePath", "/tmp/App.xcarchive", "SKIP_INSTALL=NO", "archive",
            ])
        #expect(xcodebuild().archive().command().arguments == ["archive"])
    }

    @Test func buildForTestingAndTestWithoutBuildingEmitTheirActions() {
        let buildForTesting = xcodebuild()
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .option(.derivedDataPath("./build/DerivedData"))
            .buildForTesting()
            .command()
        let testWithoutBuilding = xcodebuild()
            .option(.xctestrun("App.xctestrun"))
            .option(.destination(.simulator(name: "iPhone 16")))
            .testWithoutBuilding()
            .command()

        #expect(
            buildForTesting.arguments == [
                "-workspace", "App.xcworkspace", "-scheme", "App", "-derivedDataPath", "./build/DerivedData", "build-for-testing",
            ])
        #expect(
            testWithoutBuilding.arguments == [
                "-xctestrun", "App.xctestrun", "-destination", "platform=iOS Simulator,name=iPhone 16", "test-without-building",
            ])
    }

    @Test func containerSelectionIsExclusiveAndCanBeCleared() {
        let command = xcodebuild()
            .project("Old.xcodeproj")
            .workspace("App.xcworkspace")
            .project("App.xcodeproj")
            .build()
            .command()

        #expect(command.arguments == ["-project", "App.xcodeproj", "build"])
        #expect(xcodebuild().project("A.xcodeproj").workspace("A.xcworkspace").command().arguments == ["-workspace", "A.xcworkspace"])
        #expect(xcodebuild().container(.workspace("A.xcworkspace")).command().arguments == ["-workspace", "A.xcworkspace"])
        #expect(xcodebuild().project("A.xcodeproj").container(nil).build().command().arguments == ["build"])
    }

    @Test func containerExposesItsArguments() {
        #expect(XcodeBuildContainer.project("A.xcodeproj").arguments == ["-project", "A.xcodeproj"])
        #expect(XcodeBuildContainer.workspace("A B.xcworkspace").arguments == ["-workspace", "A B.xcworkspace"])
    }

    @Test func buildsInspectionAndExportOperations() {
        let settings = xcodebuild().project("App.xcodeproj").showBuildSettings(json: true).command()
        let destinations = xcodebuild().option(.scheme("App")).showDestinations().command()
        let export = xcodebuild()
            .option(.allowProvisioningUpdates)
            .exportArchive(
                archivePath: "/tmp/App.xcarchive",
                exportPath: "/tmp/export",
                exportOptionsPlist: "/tmp/ExportOptions.plist"
            )
            .command()
        let exportWithoutPath = xcodebuild().exportArchive(archivePath: "A.xcarchive", exportOptionsPlist: "E.plist").command()

        #expect(settings.arguments == ["-project", "App.xcodeproj", "-showBuildSettings", "-json"])
        #expect(destinations.arguments == ["-scheme", "App", "-showdestinations"])
        #expect(
            export.arguments == [
                "-exportArchive", "-archivePath", "/tmp/App.xcarchive", "-exportPath", "/tmp/export",
                "-exportOptionsPlist", "/tmp/ExportOptions.plist", "-allowProvisioningUpdates",
            ])
        #expect(exportWithoutPath.arguments == ["-exportArchive", "-archivePath", "A.xcarchive", "-exportOptionsPlist", "E.plist"])
    }

    @Test func groupsXCFrameworkInputArguments() {
        let command = xcodebuild()
            .createXCFramework(
                inputs: [
                    .framework(
                        path: "Foo.framework",
                        archivePath: "/tmp/Foo.xcarchive",
                        debugSymbols: ["/tmp/Foo.framework.dSYM"]
                    ),
                    .library(path: "/tmp/libBar.a", headersPath: "/tmp/include"),
                ],
                output: "/tmp/SDK.xcframework",
                allowInternalDistribution: true
            )
            .command()

        #expect(
            command.arguments == [
                "-create-xcframework",
                "-archive", "/tmp/Foo.xcarchive",
                "-framework", "Foo.framework",
                "-debug-symbols", "/tmp/Foo.framework.dSYM",
                "-library", "/tmp/libBar.a",
                "-headers", "/tmp/include",
                "-output", "/tmp/SDK.xcframework",
                "-allow-internal-distribution",
            ])
    }

    @Test func xcframeworkInputsExposeTheirArguments() {
        #expect(XcodeBuildXCFrameworkInput.framework(path: "Foo.framework").arguments == ["-framework", "Foo.framework"])
        #expect(
            XcodeBuildXCFrameworkInput.library(path: "libBar.a", archivePath: "B.xcarchive", debugSymbols: ["a.dSYM", "b.dSYM"]).arguments
                == [
                    "-archive", "B.xcarchive", "-library", "libBar.a", "-debug-symbols", "a.dSYM", "-debug-symbols", "b.dSYM",
                ])
    }

    @Test func createXCFrameworkWithoutInputsDoesNotTrap() {
        let arguments = xcodebuild().createXCFramework(inputs: [], output: "Out.xcframework").command().arguments
        #expect(arguments == ["-create-xcframework", "-output", "Out.xcframework"])
    }

    #if os(macOS)
    /// Runs the real tool, so it needs an Xcode toolchain.
    @Test func runsVersionCommand() async throws {
        let output = try await XcodeBuild().version().run()

        #expect(output.stdout.contains("Xcode "))
        #expect(output.stdout.contains("Build version "))
        #expect(output.exitCode == 0)
    }
    #endif

    @Test(
        "Every remaining operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.version() }, ["-version"]),
            ({ @Sendable in $0.build() }, ["build"]),
            ({ @Sendable in $0.project("A.xcodeproj").list() }, ["-project", "A.xcodeproj", "-list"]),
            (
                { @Sendable in $0.workspace("A.xcworkspace").list(json: true) },
                ["-workspace", "A.xcworkspace", "-list", "-json"]
            ),
            ({ @Sendable in $0.showBuildSettings() }, ["-showBuildSettings"]),
            ({ @Sendable in $0.showSDKs() }, ["-showsdks"]),
            ({ @Sendable in $0.showSDKs(json: true) }, ["-showsdks", "-json"]),
            ({ @Sendable in $0.option(.scheme("A")).clean() }, ["-scheme", "A", "clean"]),
            ({ @Sendable in $0.option(.scheme("A")).analyze() }, ["-scheme", "A", "analyze"]),
            ({ @Sendable in $0.option(.scheme("A")).docbuild() }, ["-scheme", "A", "docbuild"]),
            ({ @Sendable in $0.option(.target("A")).install() }, ["-target", "A", "install"]),
            ({ @Sendable in $0.option(.target("A")).installsrc() }, ["-target", "A", "installsrc"]),
            (
                { @Sendable in $0.project("A.xcodeproj").resolvePackageDependencies() },
                ["-project", "A.xcodeproj", "-resolvePackageDependencies"]
            ),
        ] as [(@Sendable (XcodeBuild) -> XcodeBuild, [String])]
    )
    func operations(build: @Sendable (XcodeBuild) -> XcodeBuild, expected: [String]) {
        #expect(build(xcodebuild()).command().arguments == expected)
    }

    // MARK: - Build actions

    @Test func actionEnumerationListsEveryDocumentedActionWithItsArgument() {
        #expect(
            XcodeBuildAction.allCases.map(\.rawValue) == [
                "build", "build-for-testing", "analyze", "archive", "test", "test-without-building", "docbuild", "installsrc",
                "install", "clean",
            ])
    }

    @Test func actionsRenderInOrderAfterBuildSettings() {
        let arguments = xcodebuild()
            .project("App.xcodeproj")
            .option(.target("App"))
            .buildSetting("DSTROOT", "/tmp/App dst")
            .actions([.clean, .install])
            .command()
            .arguments
        #expect(arguments == ["-project", "App.xcodeproj", "-target", "App", "DSTROOT=/tmp/App dst", "clean", "install"])
        #expect(xcodebuild().actions([]).command().arguments.isEmpty)
        #expect(xcodebuild().actions(XcodeBuildAction.allCases).command().arguments == XcodeBuildAction.allCases.map(\.rawValue))
    }

    @Test func archiveCanCleanFirstAndKeepsItsPathAfterTheOptions() {
        let arguments = xcodebuild()
            .option(.scheme("App"))
            .buildSetting("SKIP_INSTALL", "NO")
            .archive(path: "/tmp/My App.xcarchive", clean: true)
            .command()
            .arguments
        #expect(arguments == ["-scheme", "App", "-archivePath", "/tmp/My App.xcarchive", "SKIP_INSTALL=NO", "clean", "archive"])
        #expect(xcodebuild().archive(clean: true).command().arguments == ["clean", "archive"])
    }

    @Test func showBuildSettingsTakesASchemeActionAfterTheBuildSettings() {
        let arguments = xcodebuild()
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .buildSetting("A", "1")
            .showBuildSettings(json: true, action: .test)
            .command()
            .arguments
        #expect(arguments == ["-workspace", "App.xcworkspace", "-scheme", "App", "-showBuildSettings", "-json", "A=1", "test"])
        #expect(
            xcodebuild().showBuildSettings(action: .buildForTesting).command().arguments == ["-showBuildSettings", "build-for-testing"])
    }

    // MARK: - Usage forms

    @Test(
        "Every inspection, localization, and component operation emits its full argv",
        arguments: [
            (
                { @Sendable in $0.workspace("A.xcworkspace").option(.scheme("A")).showTestPlans() },
                ["-workspace", "A.xcworkspace", "-scheme", "A", "-showTestPlans"]
            ),
            ({ @Sendable in $0.option(.scheme("A")).showTestPlans(json: true) }, ["-scheme", "A", "-showTestPlans", "-json"]),
            ({ @Sendable in $0.option(.scheme("A")).showBuildSettingsForIndex() }, ["-scheme", "A", "-showBuildSettingsForIndex"]),
            ({ @Sendable in $0.version(json: true) }, ["-version", "-json"]),
            (
                { @Sendable in $0.option(.sdk()).version(json: true) },
                ["-version", "-sdk", "-json"]
            ),
            (
                { @Sendable in $0.option(.sdk("iphonesimulator")).version(infoItem: "SDKVersion") },
                ["-version", "-sdk", "iphonesimulator", "SDKVersion"]
            ),
            (
                { @Sendable in $0.option(.sdk("iphoneos")).findExecutable("clang") },
                ["-find-executable", "clang", "-sdk", "iphoneos"]
            ),
            ({ @Sendable in $0.findLibrary("libz.tbd") }, ["-find-library", "libz.tbd"]),
            ({ @Sendable in $0.usage() }, ["-usage"]),
            ({ @Sendable in $0.help() }, ["-help"]),
            (
                { @Sendable in $0.exportNotarizedApp(archivePath: "/tmp/My App.xcarchive", exportPath: "/tmp/out") },
                ["-exportNotarizedApp", "-archivePath", "/tmp/My App.xcarchive", "-exportPath", "/tmp/out"]
            ),
            (
                { @Sendable in $0.project("A.xcodeproj").exportLocalizations(localizationPath: "/tmp/loc") },
                ["-exportLocalizations", "-localizationPath", "/tmp/loc", "-project", "A.xcodeproj"]
            ),
            (
                { @Sendable in
                    $0.project("A.xcodeproj")
                        .exportLocalizations(
                            localizationPath: "/tmp/loc",
                            exportLanguages: ["zh-Hans", "es-MX"],
                            defaultLanguage: "en",
                            includeScreenshots: true
                        )
                },
                [
                    "-exportLocalizations", "-localizationPath", "/tmp/loc", "-defaultLanguage", "en", "-exportLanguage", "zh-Hans",
                    "-exportLanguage", "es-MX", "-includeScreenshots", "-project", "A.xcodeproj",
                ]
            ),
            (
                { @Sendable in $0.project("A.xcodeproj").importLocalizations(localizationPath: "/tmp/fr.xliff") },
                ["-importLocalizations", "-localizationPath", "/tmp/fr.xliff", "-project", "A.xcodeproj"]
            ),
            (
                { @Sendable in $0.importLocalizations(localizationPath: "/tmp/loc", mergeImport: true) },
                ["-importLocalizations", "-localizationPath", "/tmp/loc", "-mergeImport"]
            ),
            (
                { @Sendable in $0.project("A.xcodeproj").convertProject(format: "-odd format") },
                ["-convert-project", "-odd format", "-project", "A.xcodeproj"]
            ),
            ({ @Sendable in $0.license() }, ["-license"]),
            ({ @Sendable in $0.checkFirstLaunchStatus() }, ["-checkFirstLaunchStatus"]),
            ({ @Sendable in $0.runFirstLaunch() }, ["-runFirstLaunch"]),
            ({ @Sendable in $0.runFirstLaunch(checkForNewerComponents: true) }, ["-runFirstLaunch", "-checkForNewerComponents"]),
            ({ @Sendable in $0.downloadPlatform(.iOS) }, ["-downloadPlatform", "iOS"]),
            (
                { @Sendable in
                    $0.downloadPlatform(.visionOS, exportPath: "/tmp/runtimes", buildVersion: "26.2", architectureVariant: .arm64)
                },
                ["-downloadPlatform", "visionOS", "-exportPath", "/tmp/runtimes", "-buildVersion", "26.2", "-architectureVariant", "arm64"]
            ),
            ({ @Sendable in $0.downloadPlatform(XcodeBuildPlatform("newOS")) }, ["-downloadPlatform", "newOS"]),
            ({ @Sendable in $0.downloadAllPlatforms() }, ["-downloadAllPlatforms"]),
            (
                { @Sendable in $0.downloadAllPlatforms(exportPath: "/tmp/r", architectureVariant: .universal) },
                ["-downloadAllPlatforms", "-exportPath", "/tmp/r", "-architectureVariant", "universal"]
            ),
            ({ @Sendable in $0.importPlatform(path: "/tmp/iOS Runtime.dmg") }, ["-importPlatform", "/tmp/iOS Runtime.dmg"]),
            ({ @Sendable in $0.downloadComponent(.metalToolchain) }, ["-downloadComponent", "metaltoolchain"]),
            (
                { @Sendable in $0.downloadComponent(.deviceSupport, exportPath: "/tmp/c", buildVersion: "1.0") },
                ["-downloadComponent", "devicesupport", "-exportPath", "/tmp/c", "-buildVersion", "1.0"]
            ),
            (
                { @Sendable in $0.importComponent(.metalToolchain, importPath: "/tmp/Metal Toolchain.bundle") },
                ["-importComponent", "metaltoolchain", "-importPath", "/tmp/Metal Toolchain.bundle"]
            ),
            ({ @Sendable in $0.deleteComponent(.metalToolchain) }, ["-deleteComponent", "metaltoolchain"]),
            (
                { @Sendable in $0.deleteComponent(.metalToolchain, buildVersion: "2.0") },
                ["-deleteComponent", "metaltoolchain", "-buildVersion", "2.0"]
            ),
            ({ @Sendable in $0.showComponent(.deviceSupport) }, ["-showComponent", "devicesupport"]),
            (
                { @Sendable in $0.showComponent(XcodeBuildComponent("other"), json: true, buildVersion: "3.0") },
                ["-showComponent", "other", "-json", "-buildVersion", "3.0"]
            ),
            (
                { @Sendable in $0.prepareDeviceSupport(platform: .iOS, osVersion: "26.2") },
                ["-prepareDeviceSupport", "-platform", "iOS", "-osVersion", "26.2"]
            ),
            (
                { @Sendable in
                    $0.prepareDeviceSupport(platform: .macOS, osVersion: "26.0", modelCode: "iMac20,1", architecture: "arm64e")
                },
                [
                    "-prepareDeviceSupport", "-platform", "macOS", "-osVersion", "26.0", "-modelCode", "iMac20,1", "-architecture",
                    "arm64e",
                ]
            ),
        ] as [(@Sendable (XcodeBuild) -> XcodeBuild, [String])]
    )
    func usageForms(build: @Sendable (XcodeBuild) -> XcodeBuild, expected: [String]) {
        #expect(build(xcodebuild()).command().arguments == expected)
    }

    @Test func usageFormsReplaceThePreviousOperationAndKeepConfiguration() {
        let arguments = xcodebuild()
            .project("App.xcodeproj")
            .option(.scheme("App"))
            .test()
            .trailingArguments(["-raw"])
            .showTestPlans(json: true)
            .command()
            .arguments
        #expect(arguments == ["-project", "App.xcodeproj", "-scheme", "App", "-showTestPlans", "-json"])
        #expect(
            xcodebuild().downloadPlatform(.iOS).importPlatform(path: "/tmp/r.dmg").command().arguments == ["-importPlatform", "/tmp/r.dmg"])
    }

    @Test func exportArchiveLeavesOutTheContainerSchemeAndDerivedDataPath() {
        let arguments = xcodebuild()
            .workspace("W")
            .options([.scheme("S"), .derivedDataPath("dd"), XcodeBuildOption("-scheme", "T")])
            .exportArchive(archivePath: "A.xcarchive", exportOptionsPlist: "E.plist")
            .command()
            .arguments
        #expect(arguments == ["-exportArchive", "-archivePath", "A.xcarchive", "-exportOptionsPlist", "E.plist"])
    }

    @Test func exportArchiveKeepsEveryOptionAndBuildSettingItAccepts() {
        let arguments = xcodebuild()
            .project("App.xcodeproj")
            .options([
                .scheme("App"), .allowProvisioningUpdates, .configuration("Release"), .allowProvisioningDeviceRegistration,
                .authenticationKeyPath("/k.p8"), .authenticationKeyID("KEY"), .authenticationKeyIssuerID("ISSUER"), .quiet,
                .verbose, .destination(.generic(platform: .iOS)), .sdk("iphoneos"), .toolchain("swift"),
                .userDefault("IDEDistributionLogLevel", "3"), XcodeBuildOption("-newFlag", "value"),
            ])
            .buildSetting("CODE_SIGN_STYLE", "Manual")
            .exportArchive(archivePath: "A.xcarchive", exportPath: "out", exportOptionsPlist: "E.plist")
            .command()
            .arguments
        #expect(
            arguments == [
                "-exportArchive", "-archivePath", "A.xcarchive", "-exportPath", "out", "-exportOptionsPlist", "E.plist",
                "-allowProvisioningUpdates", "-configuration", "Release", "-allowProvisioningDeviceRegistration",
                "-authenticationKeyPath", "/k.p8", "-authenticationKeyID", "KEY", "-authenticationKeyIssuerID", "ISSUER",
                "-quiet", "-verbose", "-destination", "generic/platform=iOS", "-sdk", "iphoneos", "-toolchain", "swift",
                "-IDEDistributionLogLevel=3", "-newFlag", "value", "CODE_SIGN_STYLE=Manual",
            ])
    }

    @Test func exportNotarizedAppLeavesOutTheSchemeAndDerivedDataPath() {
        let arguments = xcodebuild()
            .workspace("W")
            .options([.scheme("S"), .derivedDataPath("dd"), .quiet])
            .buildSetting("A", "1")
            .exportNotarizedApp(archivePath: "A.xcarchive", exportPath: "out")
            .command()
            .arguments
        #expect(arguments == ["-exportNotarizedApp", "-archivePath", "A.xcarchive", "-exportPath", "out", "-quiet", "A=1"])
    }

    @Test func createXCFrameworkRendersOnlyItsOwnArguments() {
        let arguments = xcodebuild()
            .workspace("W")
            .options([.quiet, .verbose])
            .buildSetting("A", "1")
            .createXCFramework(inputs: [.framework(path: "A.framework")], output: "A.xcframework")
            .command()
            .arguments
        #expect(arguments == ["-create-xcframework", "-framework", "A.framework", "-output", "A.xcframework"])
    }

    @Test(
        "Standalone usage forms render every option and build setting but no container",
        arguments: [
            ({ @Sendable in $0.version() }, ["-version"], ["CODE_SIGNING_ALLOWED=NO"]),
            (
                { @Sendable in $0.option(.sdk("iphonesimulator")).version(json: true, infoItem: "SDKVersion") },
                ["-version"], ["-sdk", "iphonesimulator", "-json", "CODE_SIGNING_ALLOWED=NO", "SDKVersion"]
            ),
            (
                { @Sendable in $0.option(.toolchain("swift")).option(.sdk("iphoneos")).findExecutable("clang") },
                ["-find-executable", "clang"], ["-toolchain", "swift", "-sdk", "iphoneos", "CODE_SIGNING_ALLOWED=NO"]
            ),
            ({ @Sendable in $0.findLibrary("libz.tbd") }, ["-find-library", "libz.tbd"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.showSDKs(json: true) }, ["-showsdks", "-json"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.usage() }, ["-usage"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.help() }, ["-help"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.license() }, ["-license"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.checkFirstLaunchStatus() }, ["-checkFirstLaunchStatus"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.runFirstLaunch() }, ["-runFirstLaunch"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.downloadPlatform(.iOS) }, ["-downloadPlatform", "iOS"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.downloadAllPlatforms() }, ["-downloadAllPlatforms"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.importPlatform(path: "r.dmg") }, ["-importPlatform", "r.dmg"], ["CODE_SIGNING_ALLOWED=NO"]),
            (
                { @Sendable in $0.downloadComponent(.metalToolchain) }, ["-downloadComponent", "metaltoolchain"],
                ["CODE_SIGNING_ALLOWED=NO"]
            ),
            (
                { @Sendable in $0.importComponent(.metalToolchain, importPath: "m.bundle") },
                ["-importComponent", "metaltoolchain", "-importPath", "m.bundle"], ["CODE_SIGNING_ALLOWED=NO"]
            ),
            ({ @Sendable in $0.deleteComponent(.metalToolchain) }, ["-deleteComponent", "metaltoolchain"], ["CODE_SIGNING_ALLOWED=NO"]),
            ({ @Sendable in $0.showComponent(.deviceSupport) }, ["-showComponent", "devicesupport"], ["CODE_SIGNING_ALLOWED=NO"]),
            (
                { @Sendable in $0.prepareDeviceSupport(platform: .iOS, osVersion: "26.2") },
                ["-prepareDeviceSupport", "-platform", "iOS", "-osVersion", "26.2"], ["CODE_SIGNING_ALLOWED=NO"]
            ),
        ] as [(@Sendable (XcodeBuild) -> XcodeBuild, [String], [String])]
    )
    func standaloneForms(build: @Sendable (XcodeBuild) -> XcodeBuild, form: [String], rest: [String]) {
        let configured = xcodebuild()
            .workspace("App.xcworkspace")
            .options([.scheme("App"), .configuration("Release"), .quiet])
            .buildSetting("CODE_SIGNING_ALLOWED", "NO")
        let options = ["-scheme", "App", "-configuration", "Release", "-quiet"]
        #expect(build(configured).command().arguments == form + options + rest)
    }

    @Test func configurationLeftOutOfAStandaloneFormRendersForTheNextOperation() {
        let configured = xcodebuild().workspace("W").option(.scheme("S")).buildSetting("A", "1")
        let exported = configured.exportArchive(archivePath: "A.xcarchive", exportOptionsPlist: "E.plist")
        #expect(exported.build().command().arguments == ["-workspace", "W", "-scheme", "S", "A=1", "build"])
        #expect(exported.trailingArguments(["-extra"]).command().arguments.last == "-extra")
    }

    @Test func formsThatReadTheProjectKeepTheContainerAndBuildSettings() {
        #expect(
            xcodebuild().project("A.xcodeproj").buildSetting("A", "1").exportLocalizations(localizationPath: "loc").command().arguments
                == ["-exportLocalizations", "-localizationPath", "loc", "-project", "A.xcodeproj", "A=1"])
        #expect(
            xcodebuild().workspace("W").option(.scheme("S")).resolvePackageDependencies().command().arguments == [
                "-workspace", "W", "-scheme", "S", "-resolvePackageDependencies",
            ])
    }

    @Test func platformAndComponentValuesMatchTheHelp() {
        #expect(
            [XcodeBuildPlatform.iOS, .watchOS, .tvOS, .visionOS, .macOS].map(\.rawValue) == ["iOS", "watchOS", "tvOS", "visionOS", "macOS"])
        #expect(XcodeBuildArchitectureVariant.allCases.map(\.rawValue) == ["universal", "arm64"])
        #expect([XcodeBuildComponent.metalToolchain, .deviceSupport].map(\.rawValue) == ["metaltoolchain", "devicesupport"])
        #expect(XcodeBuildPlatform("iOS") == .iOS)
        #expect(XcodeBuildComponent("x") != .metalToolchain)
    }

    // MARK: - Options persist, operations replace

    @Test func containerOptionsAndBuildSettingsPersistAcrossOperations() {
        let base = xcodebuild()
            .workspace("App.xcworkspace")
            .option(.scheme("App"))
            .buildSetting("CODE_SIGNING_ALLOWED", "NO")
        let build = base.build()
        let test = build.test()

        #expect(build.command().arguments == ["-workspace", "App.xcworkspace", "-scheme", "App", "CODE_SIGNING_ALLOWED=NO", "build"])
        #expect(test.command().arguments == ["-workspace", "App.xcworkspace", "-scheme", "App", "CODE_SIGNING_ALLOWED=NO", "test"])
    }

    @Test func configurationAppliesInEitherCallOrder() {
        let before = xcodebuild().option(.scheme("App")).buildSetting("A", "1").test().command().arguments
        let after = xcodebuild().test().option(.scheme("App")).buildSetting("A", "1").command().arguments
        #expect(before == ["-scheme", "App", "A=1", "test"])
        #expect(after == before)
    }

    @Test func selectingAnOperationReplacesThePreviousOneAndItsPositionals() {
        let arguments = xcodebuild().option(.scheme("A")).test().analyze().command().arguments
        #expect(arguments == ["-scheme", "A", "analyze"])

        let replaced = xcodebuild()
            .option(.scheme("A"))
            .exportArchive(archivePath: "A.xcarchive", exportOptionsPlist: "E.plist")
            .archive(path: "B.xcarchive")
            .build()
            .command()
            .arguments
        #expect(replaced == ["-scheme", "A", "build"])
    }

    // MARK: - Idempotent setters and list appenders

    @Test func buildSettingSetTwiceRendersOnceWithTheLatestValueInItsFirstPosition() {
        let arguments = xcodebuild()
            .buildSetting("A", "1")
            .buildSetting("B", "2")
            .buildSetting("A", "3")
            .build()
            .command()
            .arguments
        #expect(arguments == ["A=3", "B=2", "build"])
    }

    @Test func buildSettingsMergeInOrder() {
        let arguments = xcodebuild()
            .buildSetting("A", "1")
            .buildSettings(["B": "2", "A": "9", "C": "two words"])
            .command()
            .arguments
        #expect(arguments == ["A=9", "B=2", "C=two words"])
        #expect(xcodebuild().buildSettings([:]).command().arguments.isEmpty)
    }

    @Test func optionsAppendInOrderAndMayRepeat() {
        let arguments = xcodebuild()
            .option(.destination(.simulator(name: "iPhone 16")))
            .options([.destination(.simulator(name: "iPad Air")), .quiet])
            .options([])
            .command()
            .arguments
        #expect(
            arguments == [
                "-destination", "platform=iOS Simulator,name=iPhone 16",
                "-destination", "platform=iOS Simulator,name=iPad Air",
                "-quiet",
            ])
    }

    // MARK: - Escape hatches

    @Test func customSelectsAnUnmodelledOperationAndKeepsConfiguration() {
        let arguments = xcodebuild()
            .project("App.xcodeproj")
            .option(.scheme("App"))
            .buildSetting("A", "1")
            .test()
            .custom(["-newAction"])
            .command()
            .arguments
        #expect(arguments == ["-project", "App.xcodeproj", "-scheme", "App", "A=1", "-newAction"])
        #expect(xcodebuild().custom([]).command().arguments.isEmpty)
        #expect(xcodebuild().custom(["install", "two words", "-dash"]).command().arguments == ["install", "two words", "-dash"])
    }

    @Test func trailingArgumentsFollowEverythingAndAreReplacedNotAppended() {
        let arguments = xcodebuild()
            .option(.scheme("App"))
            .buildSetting("A", "1")
            .build()
            .trailingArguments(["-first"])
            .trailingArguments(["-second", "two words"])
            .command()
            .arguments
        #expect(arguments == ["-scheme", "App", "A=1", "build", "-second", "two words"])
    }

    @Test func selectingAnotherOperationDropsTrailingArguments() {
        let arguments = xcodebuild().build().trailingArguments(["-raw"]).test().command().arguments
        #expect(arguments == ["test"])
        #expect(xcodebuild().build().trailingArguments(["-raw"]).trailingArguments([]).command().arguments == ["build"])
    }

    // MARK: - Configuration

    @Test func updatingConfigurationAndOutputRedirectionSurviveFurtherBuilding() {
        let command = xcodebuild()
            .updatingConfiguration { $0.env("A", "1") }
            .settingStdoutDestination(.discard)
            .settingStderrDestination(.discard)
            .test()
            .command()
        #expect(command.environmentOverrides == ["A": "1"])
        #expect(command.arguments == ["test"])
    }
}

@Suite("XcodeBuildOption")
struct XcodeBuildOptionTests {
    @Test func initializerTakesAFlagAndItsValuesWithoutTrapping() {
        #expect(XcodeBuildOption("-json").arguments == ["-json"])
        #expect(XcodeBuildOption("-flag", "a", "b c").arguments == ["-flag", "a", "b c"])
        #expect(XcodeBuildOption("").arguments == [""])
        #expect(XcodeBuildOption("-flag", "-dash") == XcodeBuildOption("-flag", "-dash"))
        #expect(Set([XcodeBuildOption.quiet, .quiet, .verbose]).count == 2)
    }

    @Test func testFiltersEmitSingleColonJoinedArguments() {
        #expect(
            XcodeBuildOption.onlyTesting("AppTests/LoginTests/testSuccess").arguments == ["-only-testing:AppTests/LoginTests/testSuccess"])
        #expect(XcodeBuildOption.onlyTesting(responseFile: "/tmp/tests.txt").arguments == ["-only-testing", "@/tmp/tests.txt"])
        #expect(XcodeBuildOption.skipTesting("AppTests/FlakyTests").arguments == ["-skip-testing:AppTests/FlakyTests"])
        #expect(XcodeBuildOption.skipTesting(responseFile: "/tmp/skip list.txt").arguments == ["-skip-testing", "@/tmp/skip list.txt"])
    }

    @Test(
        "Closed value sets render the values xcodebuild -help lists",
        arguments: [
            (XcodeBuildOption.collectTestDiagnostics(.onFailure), ["-collect-test-diagnostics", "on-failure"]),
            (.collectTestDiagnostics(.never), ["-collect-test-diagnostics", "never"]),
            (.testEnumerationStyle(.flat), ["-test-enumeration-style", "flat"]),
            (.testEnumerationStyle(.hierarchical), ["-test-enumeration-style", "hierarchical"]),
            (.testEnumerationFormat(.json), ["-test-enumeration-format", "json"]),
            (.testEnumerationFormat(.text), ["-test-enumeration-format", "text"]),
            (.packageAuthorizationProvider(.keychain), ["-packageAuthorizationProvider", "keychain"]),
            (.packageAuthorizationProvider(.netrc), ["-packageAuthorizationProvider", "netrc"]),
            (
                .packageDependencySCMToRegistryTransformation(.noTransformation),
                ["-packageDependencySCMToRegistryTransformation", "none"]
            ),
            (
                .packageDependencySCMToRegistryTransformation(.useRegistryIdentityAndSources),
                ["-packageDependencySCMToRegistryTransformation", "useRegistryIdentityAndSources"]
            ),
            (.packageFingerprintPolicy(.strict), ["-packageFingerprintPolicy", "strict"]),
            (.packageSigningEntityPolicy(.warn), ["-packageSigningEntityPolicy", "warn"]),
            (.scmProvider(.system), ["-scmProvider", "system"]),
            (.scmProvider(.xcode), ["-scmProvider", "xcode"]),
        ] as [(XcodeBuildOption, [String])]
    )
    func closedValueSets(option: XcodeBuildOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test func closedValueSetsListEveryDocumentedValue() {
        #expect(XcodeBuildTestDiagnosticsCollection.allCases.map(\.rawValue) == ["on-failure", "never"])
        #expect(XcodeBuildTestEnumerationStyle.allCases.map(\.rawValue) == ["hierarchical", "flat"])
        #expect(XcodeBuildTestEnumerationFormat.allCases.map(\.rawValue) == ["text", "json"])
        #expect(XcodeBuildPackageAuthorizationProvider.allCases.map(\.rawValue) == ["keychain", "netrc"])
        #expect(
            XcodeBuildPackageRegistryTransformation.allCases.map(\.rawValue) == [
                "none", "useRegistryIdentity", "useRegistryIdentityAndSources",
            ])
        #expect(XcodeBuildPackagePolicy.allCases.map(\.rawValue) == ["warn", "strict"])
        #expect(XcodeBuildSCMProvider.allCases.map(\.rawValue) == ["system", "xcode"])
    }

    @Test func destinationTestingAndProfilingOptionsRenderTheirFlags() {
        #expect(XcodeBuildOption.disableConcurrentDestinationTesting.arguments == ["-disable-concurrent-destination-testing"])
        #expect(XcodeBuildOption.parallelizeTestsAmongDestinations.arguments == ["-parallelize-tests-among-destinations"])
        #expect(XcodeBuildOption.enableCodesizeProfile(true).arguments == ["-enableCodesizeProfile", "YES"])
        #expect(XcodeBuildOption.enableCodesizeProfile(false).arguments == ["-enableCodesizeProfile", "NO"])
        #expect(XcodeBuildOption.codesizeProfileOutputDir("/tmp/code size").arguments == ["-codesizeProfileOutputDir", "/tmp/code size"])
        #expect(XcodeBuildOption.resultBundleVersion(3).arguments == ["-resultBundleVersion", "3"])
        #expect(XcodeBuildOption.testEnumerationOutputPath("-").arguments == ["-test-enumeration-output-path", "-"])
    }

    @Test func userDefaultRendersOneNameEqualsValueArgument() {
        #expect(XcodeBuildOption.userDefault("IDEPackageSupportUseBuiltinSCM", "YES").arguments == ["-IDEPackageSupportUseBuiltinSCM=YES"])
        #expect(XcodeBuildOption.userDefault("Name", "two words").arguments == ["-Name=two words"])
        let arguments = XcodeBuild(context: ShellContext(environment: [:]))
            .option(.scheme("App"))
            .option(.userDefault("Name", "1"))
            .buildSetting("A", "1")
            .build()
            .command()
            .arguments
        #expect(arguments == ["-scheme", "App", "-Name=1", "A=1", "build"])
    }

    @Test(
        "Boolean options render YES or NO",
        arguments: [
            (XcodeBuildOption.parallelTestingEnabled(true), ["-parallel-testing-enabled", "YES"]),
            (.parallelTestingEnabled(false), ["-parallel-testing-enabled", "NO"]),
            (.enableCodeCoverage(false), ["-enableCodeCoverage", "NO"]),
            (.enableAddressSanitizer(true), ["-enableAddressSanitizer", "YES"]),
            (.enableThreadSanitizer(false), ["-enableThreadSanitizer", "NO"]),
            (.enableUndefinedBehaviorSanitizer(true), ["-enableUndefinedBehaviorSanitizer", "YES"]),
            (.enablePerformanceTestsDiagnostics(true), ["-enablePerformanceTestsDiagnostics", "YES"]),
            (.testTimeoutsEnabled(true), ["-test-timeouts-enabled", "YES"]),
            (.testRepetitionRelaunchEnabled(false), ["-test-repetition-relaunch-enabled", "NO"]),
        ] as [(XcodeBuildOption, [String])]
    )
    func booleans(option: XcodeBuildOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Integer options render decimal values",
        arguments: [
            (XcodeBuildOption.jobs(8), ["-jobs", "8"]),
            (.destinationTimeout(30), ["-destination-timeout", "30"]),
            (.parallelTestingWorkerCount(4), ["-parallel-testing-worker-count", "4"]),
            (.maximumParallelTestingWorkers(6), ["-maximum-parallel-testing-workers", "6"]),
            (.maximumConcurrentTestDeviceDestinations(2), ["-maximum-concurrent-test-device-destinations", "2"]),
            (.maximumConcurrentTestSimulatorDestinations(3), ["-maximum-concurrent-test-simulator-destinations", "3"]),
            (.defaultTestExecutionTimeAllowance(60), ["-default-test-execution-time-allowance", "60"]),
            (.maximumTestExecutionTimeAllowance(600), ["-maximum-test-execution-time-allowance", "600"]),
            (.testIterations(5), ["-test-iterations", "5"]),
        ] as [(XcodeBuildOption, [String])]
    )
    func integers(option: XcodeBuildOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test func valueOptionsKeepSpacesAndLeadingDashesInOneArgument() {
        #expect(XcodeBuildOption.scheme("My App").arguments == ["-scheme", "My App"])
        #expect(XcodeBuildOption.configuration("-Odd").arguments == ["-configuration", "-Odd"])
        #expect(XcodeBuildOption.sdk().arguments == ["-sdk"])
        #expect(XcodeBuildOption.sdk("iphonesimulator").arguments == ["-sdk", "iphonesimulator"])
        #expect(XcodeBuildOption.destination(.generic(platform: .iOS)).arguments == ["-destination", "generic/platform=iOS"])
    }
}
