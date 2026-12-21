import Foundation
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

    /// The Mac rows `xcodebuild -showdestinations` lists for a package that supports iOS and macOS.
    private static let macDestinationsOutput = """
        Available destinations for the "Example" scheme:
                { platform:macOS, arch:arm64, id:00006000-000A1B2C3D4E5F67, name:My Mac }
                { platform:macOS, arch:arm64, variant:Mac Catalyst, id:00006000-000A1B2C3D4E5F67, name:My Mac }
                { platform:macOS, arch:arm64, variant:DriverKit, id:00006000-000A1B2C3D4E5F67, name:My Mac }
                { platform:macOS, arch:arm64, variant:Designed for [iPad,iPhone], id:00006000-000A1B2C3D4E5F67, name:My Mac }
                { platform:DriverKit, name:Any DriverKit Host }
                { platform:macOS, name:Any Mac }
                { platform:macOS, variant:Mac Catalyst, name:Any Mac }
                { platform:iOS Simulator, arch:arm64, id:ABCD-1234, OS:18.2, name:iPhone 16 Pro }
        """

    @Test func parsesRealisticShowDestinationsOutputInListedOrder() {
        let destinations = XcodeBuildDestination.parse(Self.showDestinationsOutput)

        #expect(
            destinations.map(\.name) == [
                "My Mac", "My iPhone", "Any iOS Device", "Any iOS Simulator Device", "iPhone 16", "iPhone 16 Pro",
                "iPad (A16, 11-inch)",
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
        let output = "{ platform:iOS Simulator, arch:arm64, id:ABCD-1234, OS:18.2, name:iPhone 16 Pro }"

        let destination = try #require(XcodeBuildDestination.parse(output).first)

        #expect(destination.platform == .iOSSimulator)
        #expect(destination.name == "iPhone 16 Pro")
        #expect(destination.os == "18.2")
        #expect(destination.udid == "ABCD-1234")
        #expect(destination.arch == "arm64")
        #expect(destination.variant == nil)
        #expect(destination.isSimulator)
        #expect(destination.destinationString == "platform=iOS Simulator,arch=arm64,id=ABCD-1234")
    }

    @Test func parsesPhysicalDeviceWithoutOS() throws {
        let output = "{ platform:iOS, id:00008110-0012345600AA001E, name:My iPhone }"

        let destination = try #require(XcodeBuildDestination.parse(output).first)

        #expect(destination.os == nil)
        #expect(destination.arch == nil)
        #expect(!destination.isSimulator)
    }

    @Test func keepsTheMacArchitectureAndVariantSoEachRowSelectsItself() {
        let destinations = XcodeBuildDestination.parse(Self.macDestinationsOutput)

        #expect(
            destinations.map(\.variant) == [
                nil, .macCatalyst, .driverKit, .designedForiPad, nil, nil, .macCatalyst, nil,
            ])
        #expect(destinations.map(\.arch) == ["arm64", "arm64", "arm64", "arm64", nil, nil, nil, "arm64"])
        #expect(
            destinations.map(\.destinationString) == [
                "platform=macOS,arch=arm64,id=00006000-000A1B2C3D4E5F67",
                "platform=macOS,arch=arm64,variant=Mac Catalyst,id=00006000-000A1B2C3D4E5F67",
                "platform=macOS,arch=arm64,variant=DriverKit,id=00006000-000A1B2C3D4E5F67",
                "platform=macOS,arch=arm64,variant=Designed for iPad,id=00006000-000A1B2C3D4E5F67",
                "generic/platform=DriverKit",
                "generic/platform=macOS",
                "generic/platform=macOS,variant=Mac Catalyst",
                "platform=iOS Simulator,arch=arm64,id=ABCD-1234",
            ])
        #expect(Set(destinations.map(\.destinationString)).count == destinations.count)
    }

    @Test func destinationsWithoutAnIdentifierAreGeneric() {
        let destinations = XcodeBuildDestination.parse(Self.macDestinationsOutput)

        #expect(destinations.filter(\.isGeneric).map(\.name) == ["Any DriverKit Host", "Any Mac", "Any Mac"])
        #expect(destinations.filter(\.isGeneric).map(\.platform) == [.driverKit, .macOS, .macOS])
        #expect(XcodeBuildDestination(platform: .macOS, name: "Any Mac", udid: "").isGeneric)
    }

    @Test func keepsTheListedOrder() {
        let output = """
            { platform:iOS, id:PHONE-ID, name:My iPhone }
            { platform:iOS Simulator, id:B, OS:18.0, name:iPhone 16 Pro }
            { platform:iOS Simulator, id:A, OS:18.0, name:iPhone 16 }
            """

        #expect(XcodeBuildDestination.parse(output).map(\.name) == ["My iPhone", "iPhone 16 Pro", "iPhone 16"])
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

    @Test func specifierIsGenericWithoutARealIdentifierAndOtherwiseUsesTheIdentifier() {
        let placeholder = XcodeBuildDestination(
            platform: .iOS, name: "Any iOS Device", udid: "dvtdevice-DVTiPhonePlaceholder-iphoneos:placeholder")
        let identified = XcodeBuildDestination(platform: .iOSSimulator, name: "iPhone 16", os: "18.2", udid: "AAAA")
        let withoutIdentifier = XcodeBuildDestination(platform: .macOS, name: "Any Mac", variant: .macCatalyst)

        #expect(placeholder.destinationString == "generic/platform=iOS")
        #expect(identified.destinationString == "platform=iOS Simulator,id=AAAA")
        #expect(withoutIdentifier.destinationString == "generic/platform=macOS,variant=Mac Catalyst")
        #expect(identified.specifier == .id(platform: .iOSSimulator, id: "AAAA"))
    }

    @Test func aHandBuiltDestinationWithoutAnIdentifierIsGenericAndLeavesOutItsName() {
        let named = XcodeBuildDestination(platform: .iOSSimulator, name: "iPhone 16", os: "18.2")

        #expect(named.isGeneric)
        #expect(named.specifier == .generic(platform: .iOSSimulator))
        #expect(named.specifier != .named(platform: .iOSSimulator, name: "iPhone 16", os: "18.2"))
    }

    @Test func sameNamedSimulatorsHaveDistinctSpecifiers() {
        let first = XcodeBuildDestination(platform: .iOSSimulator, name: "iPhone 16", os: "18.2", udid: "AAAA")
        let second = XcodeBuildDestination(platform: .iOSSimulator, name: "iPhone 16", os: "18.2", udid: "BBBB")

        #expect(first.destinationString != second.destinationString)
    }

    @Test func roundTripsThroughJSONWithPlatformAndVariantAsStrings() throws {
        let destination = XcodeBuildDestination(
            platform: .macOS, name: "My Mac", udid: "00006000-000A1B2C3D4E5F67", arch: "arm64", variant: .macCatalyst)

        let data = try JSONEncoder().encode(destination)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["platform"] as? String == "macOS")
        #expect(object["variant"] as? String == "Mac Catalyst")
        #expect(try JSONDecoder().decode(XcodeBuildDestination.self, from: data) == destination)
        let older = Data(#"{"platform":"iOS","name":"My iPhone","udid":"X"}"#.utf8)
        #expect(
            try JSONDecoder().decode(XcodeBuildDestination.self, from: older)
                == XcodeBuildDestination(platform: .iOS, name: "My iPhone", udid: "X"))
    }
}

@Suite("XcodeBuildDestinationPlatform")
struct XcodeBuildDestinationPlatformTests {
    @Test func staticMembersUseTheNamesXcodebuildPrints() {
        #expect(
            [
                XcodeBuildDestinationPlatform.iOS, .iOSSimulator, .macOS, .tvOS, .tvOSSimulator, .watchOS, .watchOSSimulator, .visionOS,
                .visionOSSimulator, .driverKit,
            ].map(\.rawValue) == [
                "iOS", "iOS Simulator", "macOS", "tvOS", "tvOS Simulator", "watchOS", "watchOS Simulator", "visionOS",
                "visionOS Simulator", "DriverKit",
            ])
        #expect(
            [XcodeBuildDestinationVariant.macCatalyst, .driverKit, .designedForiPad].map(\.rawValue) == [
                "Mac Catalyst", "DriverKit", "Designed for iPad",
            ])
        #expect(XcodeBuildDestinationPlatform("xrOS Simulator").isSimulator)
        #expect(XcodeBuildDestinationPlatform("iOS Simulator") == .iOSSimulator)
    }

    @Test func onlySimulatorPlatformsAreSimulators() {
        #expect(
            [XcodeBuildDestinationPlatform.iOSSimulator, .tvOSSimulator, .watchOSSimulator, .visionOSSimulator].allSatisfy {
                $0.isSimulator
            })
        #expect(![XcodeBuildDestinationPlatform.iOS, .macOS, .tvOS, .watchOS, .visionOS, .driverKit].contains { $0.isSimulator })
        #expect(!XcodeBuildDestinationPlatform("SimulatorOS").isSimulator)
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
            XcodeBuildDestinationSpecifier.simulator(platform: .tvOSSimulator, name: "Apple TV").value
                == "platform=tvOS Simulator,name=Apple TV")
        #expect(
            XcodeBuildDestinationSpecifier.named(platform: .iOS, name: "My iPhone").value == "platform=iOS,name=My iPhone")
        #expect(XcodeBuildDestinationSpecifier.id(platform: .iOS, id: "ABC").value == "platform=iOS,id=ABC")
        #expect(
            XcodeBuildDestinationSpecifier.id(platform: .macOS, id: "ABC", arch: "arm64", variant: .macCatalyst).value
                == "platform=macOS,arch=arm64,variant=Mac Catalyst,id=ABC")
        #expect(
            XcodeBuildDestinationSpecifier.id(platform: .macOS, id: "ABC", variant: .driverKit).value
                == "platform=macOS,variant=DriverKit,id=ABC")
        #expect(XcodeBuildDestinationSpecifier.generic(platform: .iOSSimulator).value == "generic/platform=iOS Simulator")
        #expect(
            XcodeBuildDestinationSpecifier.generic(platform: .macOS, variant: .macCatalyst).value
                == "generic/platform=macOS,variant=Mac Catalyst")
        #expect(XcodeBuildDestinationSpecifier.macOS().value == "platform=macOS")
        #expect(XcodeBuildDestinationSpecifier.macOS(arch: "arm64").value == "platform=macOS,arch=arm64")
        #expect(
            XcodeBuildDestinationSpecifier.macOS(arch: "arm64", variant: .macCatalyst).value
                == "platform=macOS,arch=arm64,variant=Mac Catalyst")
        #expect(
            XcodeBuildDestinationSpecifier.macOS(variant: XcodeBuildDestinationVariant("macos")).value == "platform=macOS,variant=macos")
        #expect(XcodeBuildDestinationSpecifier("platform=watchOS").value == "platform=watchOS")
    }

    @Test func destinationOptionEmitsTypedSpecifier() {
        let command = XcodeBuild()
            .option(.scheme("App"))
            .option(.destination(.id(platform: .iOSSimulator, id: "ABCD-1234")))
            .test()
            .command()

        #expect(command.arguments == ["-scheme", "App", "-destination", "platform=iOS Simulator,id=ABCD-1234", "test"])
    }
}
