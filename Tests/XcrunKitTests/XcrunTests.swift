import Foundation
import SwiftyShell
import Testing

@testable import XcrunKit

@Suite("Xcrun")
struct XcrunTests {
    private static func xcrun() -> Xcrun {
        Xcrun(context: ShellContext(environment: [:]), executablePath: "xcrun")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.tool("simctl") }, ["simctl"]),
            ({ @Sendable in $0.tool("swift-demangle", arguments: ["--compact", "$s4main"]) }, ["swift-demangle", "--compact", "$s4main"]),
            ({ @Sendable in $0.find("simctl") }, ["--find", "simctl"]),
            ({ @Sendable in $0.showSDKPath() }, ["--show-sdk-path"]),
            ({ @Sendable in $0.showSDKVersion() }, ["--show-sdk-version"]),
            ({ @Sendable in $0.showSDKBuildVersion() }, ["--show-sdk-build-version"]),
            ({ @Sendable in $0.showSDKPlatformPath() }, ["--show-sdk-platform-path"]),
            ({ @Sendable in $0.showSDKPlatformVersion() }, ["--show-sdk-platform-version"]),
            ({ @Sendable in $0.showToolchainPath() }, ["--show-toolchain-path"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.help() }, ["--help"]),
        ] as [(@Sendable (Xcrun) -> Xcrun, [String])]
    )
    func operations(build: @Sendable (Xcrun) -> Xcrun, expected: [String]) {
        let command = build(Self.xcrun()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == expected)
    }

    @Test("Options render before the operation and persist when another is selected, in either order")
    func optionsPersist() {
        let configured = Self.xcrun().option(.sdk("iphonesimulator")).option(.toolchain("swift"))
        #expect(configured.find("simctl").command().arguments == ["--sdk", "iphonesimulator", "--toolchain", "swift", "--find", "simctl"])
        #expect(
            configured.find("simctl").showSDKPath().command().arguments == [
                "--sdk", "iphonesimulator", "--toolchain", "swift", "--show-sdk-path",
            ])
        #expect(Self.xcrun().showSDKVersion().option(.sdk("macosx")).command().arguments == ["--sdk", "macosx", "--show-sdk-version"])
    }

    @Test("Every option renders its flag")
    func options() {
        let command = Self.xcrun()
            .options([.verbose, .log, .noCache, .killCache, .sdk("iphoneos"), .toolchain("XcodeDefault")])
            .tool("clang")
            .command()
        #expect(
            command.arguments == [
                "--verbose", "--log", "--no-cache", "--kill-cache", "--sdk", "iphoneos", "--toolchain", "XcodeDefault", "clang",
            ])
        #expect(XcrunOption("--run").arguments == ["--run"])
        #expect(XcrunOption("--sdk", "watchos").arguments == ["--sdk", "watchos"])
        #expect(Self.xcrun().options([]).tool("clang").command().arguments == ["clang"])
    }

    @Test("option and options append, because xcrun reads the last value of a repeated option")
    func optionsAppend() {
        #expect(
            Self.xcrun().option(.sdk("a")).option(.sdk("b")).showSDKPath().command().arguments == [
                "--sdk", "a", "--sdk", "b", "--show-sdk-path",
            ])
    }

    @Test("Selecting another operation drops the previous tool, its arguments, and trailing arguments")
    func operationReplacement() {
        #expect(Self.xcrun().tool("simctl", arguments: ["list"]).find("xcodebuild").command().arguments == ["--find", "xcodebuild"])
        #expect(Self.xcrun().tool("simctl").trailingArguments(["list"]).showSDKPath().command().arguments == ["--show-sdk-path"])
    }

    @Test("custom selects an unmodelled operation; trailing arguments reach the selected tool")
    func escapeHatches() {
        #expect(
            Self.xcrun().option(.verbose).custom(["--show-sdk-platform-path"]).command().arguments == [
                "--verbose", "--show-sdk-platform-path",
            ])
        #expect(Self.xcrun().custom([]).command().arguments.isEmpty)
        #expect(Self.xcrun().tool("simctl").trailingArguments(["list", "-v"]).command().arguments == ["simctl", "list", "-v"])
        #expect(Self.xcrun().tool("simctl").trailingArguments(["a"]).trailingArguments(["b"]).command().arguments == ["simctl", "b"])
        #expect(Self.xcrun().tool("simctl").trailingArguments(["a"]).trailingArguments([]).command().arguments == ["simctl"])
    }

    @Test("Values with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(Self.xcrun().tool("my tool", arguments: ["-x", "two words"]).command().arguments == ["my tool", "-x", "two words"])
    }

    @Test("The executable path and configuration are honoured")
    func executableAndConfiguration() {
        let command = Xcrun(context: ShellContext(environment: [:]), executablePath: "/usr/bin/xcrun")
            .version()
            .updatingConfiguration { $0.env("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer") }
            .command()
        #expect(command.executableName == "/usr/bin/xcrun")
        #expect(command.environmentOverrides == ["DEVELOPER_DIR": "/Applications/Xcode.app/Contents/Developer"])
        #expect(Self.xcrun().command().arguments.isEmpty)
    }
}
