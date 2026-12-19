import Testing

@testable import XcodeBuildKit

@Suite("XcodeBuildDestination")
struct XcodeBuildDestinationTests {
    private static let showDestinationsOutput = """
        Command line invocation:
            /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild -scheme Example -showdestinations

        Resolve Package Graph

        Available destinations for the "Example" scheme:
            { platform:macOS, arch:arm64, variant:Designed for [iPad,iPhone], id:00006000-000A1B2C3D4E5F67, name:My Mac }
            { platform:iOS, id:00008110-0012345600AA001E, name:My iPhone }
            { platform:iOS, id:dvtdevice-DVTiPhonePlaceholder-iphoneos:placeholder, name:Any iOS Device }
            { platform:iOS Simulator, id:dvtdevice-DVTiOSDeviceSimulatorPlaceholder-iphonesimulator:placeholder, name:Any iOS Simulator Device }
            { platform:iOS Simulator, id:EFGH-5678, OS:18.2, name:iPhone 16 }
            { platform:iOS Simulator, id:ABCD-1234, OS:18.2, name:iPhone 16 Pro }
            { platform:iOS Simulator, id:IJKL-9012, OS:18.2, name:iPad (A16, 11-inch) }

        Ineligible destinations for the "Example" scheme:
            { platform:iOS Simulator, id:BAD-ID, OS:17.0, name:iPhone 15, error:device unavailable }
        """

    @Test func parsesRealisticShowDestinationsOutput() {
        let destinations = XcodeBuildDestination.parse(Self.showDestinationsOutput)

        #expect(
            destinations.map(\.name) == [
                "Any iOS Simulator Device", "iPad (A16, 11-inch)", "iPhone 16", "iPhone 16 Pro",
                "Any iOS Device", "My Mac", "My iPhone",
            ])
        #expect(destinations.filter(\.isSimulator).count == 4)
        #expect(destinations.filter(\.isGeneric).count == 2)
        #expect(!destinations.contains { $0.udid == "BAD-ID" })
    }

    @Test func filtersGenericDestinationsOnDemand() {
        let runnable = XcodeBuildDestination.parse(Self.showDestinationsOutput).filter { !$0.isGeneric }

        #expect(runnable.count == 5)
        #expect(runnable.map(\.destinationString).contains("platform=iOS Simulator,id=ABCD-1234"))
    }

    @Test func parsesSimulatorFields() throws {
        let output = "{ platform:iOS Simulator, id:ABCD-1234, OS:18.2, name:iPhone 16 Pro }"

        let destination = try #require(XcodeBuildDestination.parse(output).first)

        #expect(destination.platform == "iOS Simulator")
        #expect(destination.name == "iPhone 16 Pro")
        #expect(destination.os == "18.2")
        #expect(destination.udid == "ABCD-1234")
        #expect(destination.isSimulator)
    }

    @Test func parsesPhysicalDeviceWithoutOS() throws {
        let output = "{ platform:iOS, id:00008110-0012345600AA001E, name:My iPhone }"

        let destination = try #require(XcodeBuildDestination.parse(output).first)

        #expect(destination.os == nil)
        #expect(!destination.isSimulator)
    }

    @Test func sortsSimulatorsBeforeDevicesThenByName() {
        let output = """
            { platform:iOS, id:PHONE-ID, name:My iPhone }
            { platform:iOS Simulator, id:B, OS:18.0, name:iPhone 16 Pro }
            { platform:iOS Simulator, id:A, OS:18.0, name:iPhone 16 }
            """

        #expect(XcodeBuildDestination.parse(output).map(\.name) == ["iPhone 16", "iPhone 16 Pro", "My iPhone"])
    }

    @Test func skipsBlocksWithErrorOrMissingFields() {
        let output = """
            { platform:iOS Simulator, id:BAD, OS:17.0, name:iPhone 15, error:device unavailable }
            { platform:iOS Simulator, id:NO-NAME, OS:17.0 }
            { id:NO-PLATFORM, name:Nameless }
            """

        #expect(XcodeBuildDestination.parse(output).isEmpty)
    }

    @Test func returnsEmptyWithoutBlocks() {
        #expect(XcodeBuildDestination.parse("xcodebuild: error: missing scheme").isEmpty)
        #expect(XcodeBuildDestination.parse("").isEmpty)
    }

    @Test func namesWithCommasSurviveFieldSplitting() {
        let output = "{ platform:iOS Simulator, id:X, OS:18.2, name:iPad (A16, 11-inch) }"

        #expect(XcodeBuildDestination.parse(output).first?.name == "iPad (A16, 11-inch)")
    }

    @Test func specifierPrefersGenericThenIdentifierThenName() {
        let generic = XcodeBuildDestination(
            platform: "iOS", name: "Any iOS Device", udid: "dvtdevice-DVTiPhonePlaceholder-iphoneos:placeholder")
        let identified = XcodeBuildDestination(platform: "iOS Simulator", name: "iPhone 16", os: "18.2", udid: "AAAA")
        let named = XcodeBuildDestination(platform: "iOS Simulator", name: "iPhone 16", os: "18.2")

        #expect(generic.destinationString == "generic/platform=iOS")
        #expect(identified.destinationString == "platform=iOS Simulator,id=AAAA")
        #expect(named.destinationString == "platform=iOS Simulator,name=iPhone 16,OS=18.2")
        #expect(identified.specifier == .id(platform: "iOS Simulator", id: "AAAA"))
    }

    @Test func sameNamedSimulatorsHaveDistinctSpecifiers() {
        let first = XcodeBuildDestination(platform: "iOS Simulator", name: "iPhone 16", os: "18.2", udid: "AAAA")
        let second = XcodeBuildDestination(platform: "iOS Simulator", name: "iPhone 16", os: "18.2", udid: "BBBB")

        #expect(first.destinationString != second.destinationString)
    }
}

@Suite("XcodeBuildDestinationSpecifier")
struct XcodeBuildDestinationSpecifierTests {
    @Test func factoriesRenderDestinationStrings() {
        #expect(XcodeBuildDestinationSpecifier.simulator(name: "iPhone 16").value == "platform=iOS Simulator,name=iPhone 16")
        #expect(
            XcodeBuildDestinationSpecifier.simulator(name: "iPhone 16", os: "18.2").value
                == "platform=iOS Simulator,name=iPhone 16,OS=18.2")
        #expect(
            XcodeBuildDestinationSpecifier.simulator(platform: "tvOS Simulator", name: "Apple TV").value
                == "platform=tvOS Simulator,name=Apple TV")
        #expect(
            XcodeBuildDestinationSpecifier.named(platform: "iOS", name: "My iPhone").value == "platform=iOS,name=My iPhone")
        #expect(XcodeBuildDestinationSpecifier.id(platform: "iOS", id: "ABC").value == "platform=iOS,id=ABC")
        #expect(XcodeBuildDestinationSpecifier.generic(platform: "iOS Simulator").value == "generic/platform=iOS Simulator")
        #expect(XcodeBuildDestinationSpecifier.macOS().value == "platform=macOS")
        #expect(XcodeBuildDestinationSpecifier.macOS(arch: "arm64").value == "platform=macOS,arch=arm64")
        #expect(
            XcodeBuildDestinationSpecifier.macOS(arch: "arm64", variant: "Mac Catalyst").value
                == "platform=macOS,arch=arm64,variant=Mac Catalyst")
        #expect(XcodeBuildDestinationSpecifier("platform=watchOS").value == "platform=watchOS")
    }

    @Test func destinationOptionEmitsTypedSpecifier() {
        let command = XcodeBuild()
            .option(.scheme("App"))
            .option(.destination(.id(platform: "iOS Simulator", id: "ABCD-1234")))
            .test()
            .command()

        #expect(command.arguments == ["-scheme", "App", "-destination", "platform=iOS Simulator,id=ABCD-1234", "test"])
    }
}
