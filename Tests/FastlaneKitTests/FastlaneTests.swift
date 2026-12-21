import Foundation
import SwiftyShell
import Testing

@testable import FastlaneKit

@Suite("Fastlane")
struct FastlaneTests {
    private static func fastlane() -> Fastlane {
        Fastlane(context: ShellContext(environment: [:]), executablePath: "fastlane")
    }

    // MARK: - Executable

    @Test("bundlerPath runs fastlane through bundle exec")
    func bundler() {
        let command = Fastlane(context: ShellContext(environment: [:]), bundlerPath: "bundle").lanes().command()
        #expect(command.executableName == "bundle")
        #expect(command.arguments == ["exec", "fastlane", "lanes"])
        let custom = Fastlane(context: ShellContext(environment: [:]), executablePath: "/opt/fastlane", bundlerPath: "/usr/bin/bundle")
            .verbose().list().command()
        #expect(custom.executableName == "/usr/bin/bundle")
        #expect(custom.arguments == ["exec", "/opt/fastlane", "list", "--verbose"])
    }

    @Test("Without bundlerPath the executable runs directly")
    func direct() {
        #expect(Self.fastlane().list().command().executableName == "fastlane")
        #expect(
            Fastlane(context: ShellContext(environment: [:]), executablePath: "/opt/fastlane").list().command().executableName
                == "/opt/fastlane")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.lane("beta") }, ["trigger", "beta"]),
            ({ @Sendable in $0.lane("beta", platform: "ios") }, ["trigger", "ios", "beta"]),
            ({ @Sendable in $0.lane("docs") }, ["trigger", "docs"]),
            ({ @Sendable in $0.lane("run", platform: "android") }, ["trigger", "android", "run"]),
            (
                { @Sendable in $0.lane("beta", platform: "android", options: ["version": "1.2.3", "build_number": "42"]) },
                ["trigger", "android", "beta", "build_number:42", "version:1.2.3"]
            ),
            ({ @Sendable in $0.lanes() }, ["lanes"]),
            ({ @Sendable in $0.lanes(json: true) }, ["lanes", "--json"]),
            ({ @Sendable in $0.list() }, ["list"]),
            ({ @Sendable in $0.runAction("increment_build_number") }, ["run", "increment_build_number"]),
            (
                { @Sendable in
                    $0.runAction("increment_build_number", parameters: ["xcodeproj": "ExampleApp.xcodeproj", "build_number": "7"])
                },
                ["run", "increment_build_number", "build_number:7", "xcodeproj:ExampleApp.xcodeproj"]
            ),
            ({ @Sendable in $0.actions() }, ["actions"]),
            ({ @Sendable in $0.actions(platform: "android", json: true) }, ["actions", "--platform", "android", "--json"]),
            ({ @Sendable in $0.action("gym") }, ["action", "gym"]),
            ({ @Sendable in $0.action("gym", json: true) }, ["action", "gym", "--json"]),
            ({ @Sendable in $0.environmentReport() }, ["env"]),
            ({ @Sendable in $0.docs() }, ["docs"]),
            ({ @Sendable in $0.docs(force: true) }, ["docs", "--force"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.installPlugins() }, ["install_plugins"]),
            ({ @Sendable in $0.updatePlugins() }, ["update_plugins"]),
            ({ @Sendable in $0.addPlugin("example_plugin") }, ["add_plugin", "example_plugin"]),
        ] as [(@Sendable (Fastlane) -> Fastlane, [String])]
    )
    func operations(build: @Sendable (Fastlane) -> Fastlane, expected: [String]) {
        let command = build(Self.fastlane()).command()
        #expect(command.executableName == "fastlane")
        #expect(command.arguments == expected)
    }

    @Test("Option values with spaces, colons, or a leading dash stay one key:value argument")
    func optionValues() {
        #expect(
            Self.fastlane().lane("release", options: ["notes": "Fixed a crash: see notes", "flag": "-x"]).command().arguments == [
                "trigger", "release", "flag:-x", "notes:Fixed a crash: see notes",
            ])
        #expect(Self.fastlane().lane("beta", options: [:]).command().arguments == ["trigger", "beta"])
        #expect(
            Self.fastlane().runAction("ensure_git_status_clean", parameters: [:]).command().arguments == ["run", "ensure_git_status_clean"])
    }

    @Test("frame_screenshots renders one path:<value> argument, kept whole for spaces, colons, and a leading dash")
    func frameScreenshotsParameters() {
        #expect(
            Self.fastlane().runAction("frame_screenshots", parameters: ["path": "screenshots"]).command().arguments == [
                "run", "frame_screenshots", "path:screenshots",
            ])
        #expect(
            Self.fastlane().runAction("frame_screenshots", parameters: ["path": "My Shots/en: US"]).command().arguments == [
                "run", "frame_screenshots", "path:My Shots/en: US",
            ])
        #expect(
            Self.fastlane().runAction("frame_screenshots", parameters: ["path": "-shots"]).command().arguments == [
                "run", "frame_screenshots", "path:-shots",
            ])
        #expect(
            Self.fastlane().runAction(
                "frame_screenshots", parameters: ["path": "shots", "use_legacy_iphone5s": "true", "force_device_type": "iPhone 15"]
            )
            .command().arguments == [
                "run", "frame_screenshots", "force_device_type:iPhone 15", "path:shots", "use_legacy_iphone5s:true",
            ])
    }

    @Test("frame_screenshots runs through Bundler and keeps global options after the parameters")
    func frameScreenshotsThroughBundler() {
        let command = Fastlane(context: ShellContext(environment: [:]), bundlerPath: "bundle")
            .environments(["staging"]).verbose()
            .runAction("frame_screenshots", parameters: ["path": "screenshots"]).command()
        #expect(command.executableName == "bundle")
        #expect(command.arguments == ["exec", "fastlane", "run", "frame_screenshots", "path:screenshots", "--verbose", "--env", "staging"])
    }

    @Test("A relative path resolves against the working directory: the command's override beats the context's")
    func frameScreenshotsWorkingDirectory() {
        let plain = Self.fastlane().runAction("frame_screenshots", parameters: ["path": "screenshots"]).command()
        #expect(plain.workingDirectoryOverride == nil)
        let overridden = Self.fastlane().workingDirectory("/work/app").runAction("frame_screenshots", parameters: ["path": "screenshots"])
            .command()
        #expect(overridden.workingDirectoryOverride == "/work/app")
        #expect(overridden.arguments == ["run", "frame_screenshots", "path:screenshots"])
        let afterSelecting = Self.fastlane().runAction("frame_screenshots", parameters: ["path": "screenshots"]).workingDirectory(
            "/work/app"
        )
        .command()
        #expect(afterSelecting.workingDirectoryOverride == "/work/app")
        let context = ShellContext(environment: [:], workingDirectory: "/ctx")
        let inContext = Fastlane(context: context, executablePath: "fastlane").runAction(
            "frame_screenshots", parameters: ["path": "screenshots"])
        #expect(inContext.context.workingDirectory == "/ctx")
        #expect(inContext.command().workingDirectoryOverride == nil)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(
            Self.fastlane().lane("beta", platform: "ios", options: ["a": "b"]).lanes(json: true).command().arguments == ["lanes", "--json"])
        #expect(Self.fastlane().lane("beta").trailingArguments(["--disable_runner_upgrades"]).list().command().arguments == ["list"])
    }

    // MARK: - Global options

    @Test("Global options render after the operation and persist in either call order")
    func globalOptions() {
        #expect(
            Self.fastlane().verbose().captureOutput().troubleshoot().environments(["staging", "qa"]).lane("beta", platform: "ios").command()
                .arguments == ["trigger", "ios", "beta", "--verbose", "--capture_output", "--troubleshoot", "--env", "staging,qa"])
        #expect(Self.fastlane().lanes().verbose().command().arguments == ["lanes", "--verbose"])
        #expect(
            Self.fastlane().environments(["staging"]).lane("beta").runAction("clear_derived_data").command().arguments == [
                "run", "clear_derived_data", "--env", "staging",
            ])
    }

    @Test("Global option setters are idempotent and can be turned off")
    func settersTwice() {
        #expect(Self.fastlane().verbose().verbose().list().command().arguments == ["list", "--verbose"])
        #expect(Self.fastlane().verbose().verbose(false).list().command().arguments == ["list"])
        #expect(Self.fastlane().captureOutput().captureOutput(false).list().command().arguments == ["list"])
        #expect(Self.fastlane().troubleshoot().troubleshoot().list().command().arguments == ["list", "--troubleshoot"])
        #expect(Self.fastlane().environments(["a"]).environments(["b"]).list().command().arguments == ["list", "--env", "b"])
        #expect(Self.fastlane().environments(["a"]).environments([]).list().command().arguments == ["list"])
    }

    @Test("Global options render with no operation selected")
    func noOperation() {
        #expect(Self.fastlane().command().arguments.isEmpty)
        #expect(Self.fastlane().verbose().command().arguments == ["--verbose"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation and keeps the global options after it")
    func custom() {
        #expect(
            Self.fastlane().verbose().custom(["match", "development", "--readonly"]).command().arguments == [
                "match", "development", "--readonly", "--verbose",
            ])
        #expect(Self.fastlane().list().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and global options and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.fastlane().verbose().lane("beta").trailingArguments(["--disable_runner_upgrades"]).command().arguments == [
                "trigger", "beta", "--verbose", "--disable_runner_upgrades",
            ])
        #expect(Self.fastlane().list().trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["list", "-b"])
        #expect(Self.fastlane().list().trailingArguments([]).command().arguments == ["list"])
    }

    // MARK: - Decoding

    @Test("decodeLanes reads platforms, lanes, and descriptions, with platform-less lanes under the empty name")
    func decodeLanes() throws {
        let output = """
            {
              "": {
                "test": {
                  "description": "Runs the unit tests"
                }
              },
              "ios": {
                "beta": {
                  "description": "Builds ExampleApp\\nand uploads it to TestFlight"
                },
                "screenshots": {
                  "description": ""
                }
              }
            }
            """
        let lanes = try Fastlane.decodeLanes(output)
        #expect(
            lanes == [
                "": ["test": FastlaneLane(description: "Runs the unit tests")],
                "ios": [
                    "beta": FastlaneLane(description: "Builds ExampleApp\nand uploads it to TestFlight"),
                    "screenshots": FastlaneLane(description: ""),
                ],
            ])
    }

    @Test("decodeLanes ignores text printed around the JSON")
    func decodeLanesWithBanner() throws {
        let output = """
            [12:00:00]: fastlane detected a Gemfile in the current directory
            {"android": {"deploy": {"description": "Deploy a new version to Google Play"}}}
            [12:00:01]: Done
            """
        #expect(
            try Fastlane.decodeLanes(output) == ["android": ["deploy": FastlaneLane(description: "Deploy a new version to Google Play")]])
        #expect(try Fastlane.decodeLanes("{}").isEmpty)
    }

    @Test("decodeLanes throws when the output holds no JSON object", arguments: ["", "No lanes", "} {", "[]"])
    func decodeLanesFailure(output: String) {
        #expect(throws: DecodingError.self) { try Fastlane.decodeLanes(output) }
    }
}
