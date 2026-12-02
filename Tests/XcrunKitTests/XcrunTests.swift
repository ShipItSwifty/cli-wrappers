import Foundation
import Testing

@testable import XcrunKit

struct XcrunTests {
    @Test func buildsTypedCommandWithOptionsAndToolArguments() {
        let command = Xcrun()
            .option(.sdk("iphonesimulator"))
            .option(.find)
            .tool("simctl")
            .command()

        #expect(command.executableName == "xcrun")
        #expect(
            command.arguments == [
                "--sdk", "iphonesimulator",
                "--find",
                "simctl",
            ])
    }

    @Test func buildsSimctlListCommand() {
        let command = Xcrun()
            .simctl()
            .list(.devices, json: true)
            .buildCommand()

        #expect(command.executableName == "xcrun")
        #expect(
            command.arguments == [
                "simctl",
                "list",
                "devices",
                "--json",
            ])
    }

    @Test func buildsSimctlRuntimeAndIOCommands() {
        let runtime = Simctl()
            .runtime(arguments: ["list"])
            .buildCommand()
        let io = Simctl()
            .io("booted", command: "recordVideo", arguments: ["/tmp/out.mp4"])
            .buildCommand()

        #expect(runtime.arguments == ["simctl", "runtime", "list"])
        #expect(io.arguments == ["simctl", "io", "booted", "recordVideo", "/tmp/out.mp4"])
    }

    @Test func buildsSimctlUpgradeCommand() {
        let command = Simctl()
            .upgrade(["device-uuid-1", "device-uuid-2"])
            .buildCommand()

        #expect(command.arguments == ["simctl", "upgrade", "device-uuid-1", "device-uuid-2"])
    }

    #if os(macOS)
    /// Runs the real tool, so it needs an Xcode toolchain.
    @Test func runsVersionCommand() async throws {
        let output = try await Xcrun()
            .option(.version)
            .run()

        #expect(output.stdout.contains("xcrun version"))
        #expect(output.exitCode == 0)
    }
    #endif
}

struct SimctlLaunchTests {
    @Test func launchRendersFlagsBeforeDeviceAndArgumentsAfterBundle() {
        let command = Simctl(executablePath: "xcrun")
            .launch(
                "booted", bundleIdentifier: "com.example.app", arguments: ["-ui-test", "1"],
                environment: ["MODE": "test"], terminateRunning: true, waitForDebugger: true, console: .pty
            )
            .buildCommand()

        #expect(
            command.arguments == [
                "simctl", "launch", "--terminate-running-process", "--wait-for-debugger", "--console-pty",
                "booted", "com.example.app", "-ui-test", "1",
            ])
        #expect(command.environmentOverrides == ["SIMCTL_CHILD_MODE": "test"])
    }

    @Test func plainLaunchIsUnchanged() {
        let command = Simctl(executablePath: "xcrun").launch("booted", bundleIdentifier: "com.example.app").buildCommand()
        #expect(command.arguments == ["simctl", "launch", "booted", "com.example.app"])
        #expect(command.environmentOverrides.isEmpty)
    }

    @Test func replacingLaunchClearsItsEnvironment() {
        let launch = Simctl(context: .init(environment: [:]), executablePath: "xcrun")
            .env("SIMCTL_CHILD_COMMON", "shared")
            .launch("booted", bundleIdentifier: "com.example.first", environment: ["FIRST": "1"])

        #expect(launch.command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared", "SIMCTL_CHILD_FIRST": "1"])
        #expect(launch.list().command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared"])
        #expect(
            launch.launch("booted", bundleIdentifier: "com.example.second", environment: ["SECOND": "2"])
                .command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared", "SIMCTL_CHILD_SECOND": "2"]
        )
    }

    @Test func explicitEnvironmentConfigurationWins() {
        let command = Simctl(context: .init(environment: [:]), executablePath: "xcrun")
            .env("SIMCTL_CHILD_MODE", "override")
            .command(.launch("booted", bundleIdentifier: "com.example.app", environment: ["MODE": "default", "OTHER": "value"]))
            .unsetEnv("SIMCTL_CHILD_OTHER")
            .command()

        #expect(command.environmentOverrides == ["SIMCTL_CHILD_MODE": "override"])
        #expect(command.unsetEnvironmentVariables == ["SIMCTL_CHILD_OTHER"])
    }

    @Test(
        "bootstatus renders -b after the device",
        arguments: [(false, ["simctl", "bootstatus", "UDID"]), (true, ["simctl", "bootstatus", "UDID", "-b"])]
    )
    func bootStatus(boot: Bool, expected: [String]) {
        #expect(Simctl(executablePath: "xcrun").bootStatus("UDID", boot: boot).buildCommand().arguments == expected)
    }
}

struct SimctlCatalogTests {
    private let simctl = Simctl(executablePath: "xcrun")

    @Test(
        "Every typed simctl operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.boot("U") }, ["simctl", "boot", "U"]),
            ({ @Sendable in $0.reboot("U") }, ["simctl", "reboot", "U"]),
            ({ @Sendable in $0.shutdown(["U", "V"]) }, ["simctl", "shutdown", "U", "V"]),
            ({ @Sendable in $0.erase(["all"]) }, ["simctl", "erase", "all"]),
            ({ @Sendable in $0.create(name: "N", deviceType: "T", runtime: "R") }, ["simctl", "create", "N", "T", "R"]),
            ({ @Sendable in $0.clone("U", to: "N") }, ["simctl", "clone", "U", "N"]),
            ({ @Sendable in $0.delete(["unavailable"]) }, ["simctl", "delete", "unavailable"]),
            ({ @Sendable in $0.rename("U", to: "N") }, ["simctl", "rename", "U", "N"]),
            ({ @Sendable in $0.install("U", appAt: "/a.app") }, ["simctl", "install", "U", "/a.app"]),
            ({ @Sendable in $0.uninstall("U", bundleIdentifier: "b") }, ["simctl", "uninstall", "U", "b"]),
            ({ @Sendable in $0.terminate("U", bundleIdentifier: "b") }, ["simctl", "terminate", "U", "b"]),
            (
                { @Sendable in $0.spawn("U", executable: "/bin/ls", arguments: ["-l"]) },
                ["simctl", "spawn", "U", "/bin/ls", "-l"]
            ),
            ({ @Sendable in $0.openURL("U", "https://example.com") }, ["simctl", "openurl", "U", "https://example.com"]),
            ({ @Sendable in $0.getenv("U", variable: "HOME") }, ["simctl", "getenv", "U", "HOME"]),
            ({ @Sendable in $0.listApps("U") }, ["simctl", "listapps", "U"]),
            ({ @Sendable in $0.appInfo("U", bundleIdentifier: "b") }, ["simctl", "appinfo", "U", "b"]),
            ({ @Sendable in $0.addMedia("U", files: ["a.png", "b.mov"]) }, ["simctl", "addmedia", "U", "a.png", "b.mov"]),
            ({ @Sendable in $0.pbcopy("U") }, ["simctl", "pbcopy", "U"]),
            ({ @Sendable in $0.pbpaste("U") }, ["simctl", "pbpaste", "U"]),
            (
                { @Sendable in $0.privacy("U", action: "grant", service: "photos", bundleIdentifier: "b") },
                ["simctl", "privacy", "U", "grant", "photos", "b"]
            ),
            ({ @Sendable in $0.privacy("U", action: "reset", service: "all") }, ["simctl", "privacy", "U", "reset", "all"]),
            ({ @Sendable in $0.statusBar("U", arguments: ["clear"]) }, ["simctl", "status_bar", "U", "clear"]),
            (
                { @Sendable in $0.push("U", bundleIdentifier: "b", payloadAt: "p.json") },
                ["simctl", "push", "U", "b", "p.json"]
            ),
            ({ @Sendable in $0.notifyPost("U", notification: "n") }, ["simctl", "notify_post", "U", "n"]),
            ({ @Sendable in $0.icloudSync("U") }, ["simctl", "icloud_sync", "U"]),
            ({ @Sendable in $0.upgrade(["U"]) }, ["simctl", "upgrade", "U"]),
            ({ @Sendable in $0.pair("W", with: "P") }, ["simctl", "pair", "W", "P"]),
            ({ @Sendable in $0.unpair("W") }, ["simctl", "unpair", "W"]),
        ] as [(@Sendable (Simctl) -> Simctl, [String])]
    )
    func operations(build: @Sendable (Simctl) -> Simctl, expected: [String]) {
        #expect(build(Simctl(context: .init(environment: [:]), executablePath: "xcrun")).command().arguments == expected)
    }

    @Test func selectingAnOperationKeepsTrailingArgumentsAfterIt() {
        #expect(simctl.boot("U").arg("--arch=arm64").command().arguments == ["simctl", "boot", "U", "--arch=arm64"])
    }

    @Test func executablePathReachesNestedFamilies() {
        #expect(Simctl(executablePath: "/opt/xcrun").boot("U").command().executableName == "/opt/xcrun")
        #expect(XCResultTool(executablePath: "/opt/xcrun").testResultsSummary(path: "a").command().executableName == "/opt/xcrun")
        #expect(Agvtool(executablePath: "/opt/xcrun").whatVersionTerse().command().executableName == "/opt/xcrun")
    }
}

#if os(macOS)
@Suite(.enabled(if: ProcessInfo.processInfo.environment["XCODE_CLI_SMOKE_TESTS"] == "1"))
struct XcodeCLISmokeTests {
    @Test func simctlRecognizesReboot() async throws {
        let output = try await Simctl(executablePath: "/usr/bin/xcrun").help("reboot").timeout(.seconds(20)).run()
        #expect((output.stdout + output.stderr).contains("Usage: simctl reboot <device>"))
    }

    @Test func xcresulttoolReportsVersion() async throws {
        let output = try await XCResultTool(executablePath: "/usr/bin/xcrun").version().timeout(.seconds(20)).run()
        #expect(output.stdout.contains("xcresulttool version"))
    }
}
#endif
