import Foundation
import SwiftyShell
import Testing

@testable import XcrunKit

@Suite("Simctl")
struct SimctlTests {
    private static func simctl() -> Simctl {
        Simctl(context: ShellContext(environment: [:]))
    }

    private static func argv(_ value: Simctl) -> [String] {
        value.command().arguments
    }

    @Test(
        "Inventory and device lifecycle operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help("boot") }, ["help", "boot"]),
            ({ @Sendable in $0.list() }, ["list"]),
            ({ @Sendable in $0.list(.devices, json: true) }, ["list", "--json", "devices"]),
            ({ @Sendable in $0.list(.deviceTypes, verbose: true) }, ["list", "-v", "devicetypes"]),
            (
                { @Sendable in $0.list(.runtimes, searchTerm: "available", json: true, verbose: true) },
                ["list", "--json", "-v", "runtimes", "available"]
            ),
            (
                { @Sendable in $0.list(.devices, json: true, jsonOutput: .file(path: "/out/devices.json"), noEscapeSlashes: true) },
                ["list", "--json", "--json-output=/out/devices.json", "-e", "devices"]
            ),
            ({ @Sendable in $0.list(jsonOutput: .fileDescriptor(3)) }, ["list", "--json", "--json-fd=3"]),
            ({ @Sendable in $0.list(noEscapeSlashes: true) }, ["list", "-e"]),
            ({ @Sendable in $0.create(name: "N", deviceType: "T") }, ["create", "N", "T"]),
            ({ @Sendable in $0.create(name: "N", deviceType: "T", runtime: "R") }, ["create", "N", "T", "R"]),
            ({ @Sendable in $0.clone(device: "U", to: "N") }, ["clone", "U", "N"]),
            ({ @Sendable in $0.clone(device: "U", to: "N", destinationDeviceSet: "/sets/b") }, ["clone", "U", "N", "/sets/b"]),
            ({ @Sendable in $0.delete(devices: ["U", "V"]) }, ["delete", "U", "V"]),
            ({ @Sendable in $0.delete(devices: ["unavailable"]) }, ["delete", "unavailable"]),
            ({ @Sendable in $0.boot(device: "U") }, ["boot", "U"]),
            (
                { @Sendable in
                    $0.boot(device: "U", arch: .arm64, disabledJobs: ["a", "b"], enabledJobs: ["c"], checkedAllocations: true)
                },
                ["boot", "U", "--arch=arm64", "--disabledJob=a", "--disabledJob=b", "--enabledJob=c", "--checked-allocations"]
            ),
            ({ @Sendable in $0.reboot(device: "U") }, ["reboot", "U"]),
            ({ @Sendable in $0.bootStatus(device: "U") }, ["bootstatus", "U"]),
            (
                { @Sendable in $0.bootStatus(device: "U", boot: true, continuous: true, dataMigration: true) },
                ["bootstatus", "U", "-b", "-c", "-d"]
            ),
            ({ @Sendable in $0.shutdown(device: "all") }, ["shutdown", "all"]),
            ({ @Sendable in $0.erase(devices: ["U", "V"]) }, ["erase", "U", "V"]),
            ({ @Sendable in $0.rename(device: "U", to: "N") }, ["rename", "U", "N"]),
            ({ @Sendable in $0.upgrade(device: "U", runtime: "R") }, ["upgrade", "U", "R"]),
            ({ @Sendable in $0.pair(watch: "W", phone: "P") }, ["pair", "W", "P"]),
            ({ @Sendable in $0.unpair(pair: "X") }, ["unpair", "X"]),
            ({ @Sendable in $0.pairActivate(pair: "X") }, ["pair_activate", "X"]),
        ] as [(@Sendable (Simctl) -> Simctl, [String])]
    )
    func lifecycle(build: @Sendable (Simctl) -> Simctl, expected: [String]) {
        let command = build(Self.simctl()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["simctl"] + expected)
    }

    @Test(
        "App operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.install(device: "U", path: "/a.app") }, ["install", "U", "/a.app"]),
            ({ @Sendable in $0.installAppData(device: "U", path: "d.xcappdata") }, ["install_app_data", "U", "d.xcappdata"]),
            ({ @Sendable in $0.uninstall(device: "U", bundleID: "b") }, ["uninstall", "U", "b"]),
            ({ @Sendable in $0.launch(device: "U", bundleID: "b") }, ["launch", "U", "b"]),
            (
                { @Sendable in
                    $0.launch(
                        device: "U", bundleID: "b", arguments: ["-x", "1"], terminateRunning: true, waitForDebugger: true,
                        output: .consolePTY, arch: .x64, checkedAllocations: true)
                },
                [
                    "launch", "--wait-for-debugger", "--arch=x86_64", "--console-pty", "--terminate-running-process",
                    "--checked-allocations", "U", "b", "-x", "1",
                ]
            ),
            ({ @Sendable in $0.launch(device: "U", bundleID: "b", output: .console) }, ["launch", "--console", "U", "b"]),
            (
                { @Sendable in $0.launch(device: "U", bundleID: "b", output: .files(stdout: "/o.log", stderr: "/e.log")) },
                ["launch", "--stdout=/o.log", "--stderr=/e.log", "U", "b"]
            ),
            ({ @Sendable in $0.terminate(device: "U", bundleID: "b") }, ["terminate", "U", "b"]),
            ({ @Sendable in $0.spawnProcess(device: "U", executable: "ls") }, ["spawn", "U", "ls"]),
            (
                { @Sendable in
                    $0.spawnProcess(
                        device: "U", executable: "/bin/ls", arguments: ["-l"], waitForDebugger: true, arch: .arm64,
                        checkedAllocations: true)
                },
                ["spawn", "--wait-for-debugger", "--arch=arm64", "--checked-allocations", "U", "/bin/ls", "-l"]
            ),
            ({ @Sendable in $0.openURL(device: "U", url: "https://example.com") }, ["openurl", "U", "https://example.com"]),
            ({ @Sendable in $0.getAppContainer(device: "U", bundleID: "b") }, ["get_app_container", "U", "b"]),
            ({ @Sendable in $0.getAppContainer(device: "U", bundleID: "b", container: .data) }, ["get_app_container", "U", "b", "data"]),
            (
                { @Sendable in $0.getAppContainer(device: "U", bundleID: "b", container: .group("group.com.example.app")) },
                ["get_app_container", "U", "b", "group.com.example.app"]
            ),
            ({ @Sendable in $0.getenv(device: "U", variable: "HOME") }, ["getenv", "U", "HOME"]),
            ({ @Sendable in $0.listApps(device: "U") }, ["listapps", "U"]),
            ({ @Sendable in $0.appInfo(device: "U", bundleID: "b") }, ["appinfo", "U", "b"]),
        ] as [(@Sendable (Simctl) -> Simctl, [String])]
    )
    func apps(build: @Sendable (Simctl) -> Simctl, expected: [String]) {
        #expect(Self.argv(build(Self.simctl())) == ["simctl"] + expected)
    }

    @Test(
        "Content, state, and host operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.addMedia(device: "U", paths: ["a.png", "b.mov"]) }, ["addmedia", "U", "a.png", "b.mov"]),
            ({ @Sendable in $0.pbcopy(device: "U") }, ["pbcopy", "U"]),
            ({ @Sendable in $0.pbcopy(device: "U", verbose: true) }, ["pbcopy", "-v", "U"]),
            ({ @Sendable in $0.pbpaste(device: "U") }, ["pbpaste", "U"]),
            ({ @Sendable in $0.pbpaste(device: "U", verbose: true) }, ["pbpaste", "-v", "U"]),
            ({ @Sendable in $0.pbsync(source: "host", destination: "U") }, ["pbsync", "host", "U"]),
            (
                { @Sendable in $0.pbsync(source: "U", destination: "host", promise: true, verbose: true) },
                ["pbsync", "-p", "-v", "U", "host"]
            ),
            ({ @Sendable in $0.io(device: "U", .screenshot(path: "s.png")) }, ["io", "U", "screenshot", "s.png"]),
            ({ @Sendable in $0.push(device: "U", path: "p.json") }, ["push", "U", "p.json"]),
            ({ @Sendable in $0.push(device: "U", bundleID: "b", path: "-") }, ["push", "U", "b", "-"]),
            ({ @Sendable in $0.notifyPost(device: "U", notification: "n") }, ["notify_post", "U", "n"]),
            (
                { @Sendable in $0.privacy(device: "U", action: .grant(bundleID: "b"), service: .photos) },
                ["privacy", "U", "grant", "photos", "b"]
            ),
            (
                { @Sendable in $0.privacy(device: "U", action: .revoke(bundleID: "b"), service: .location) },
                ["privacy", "U", "revoke", "location", "b"]
            ),
            (
                { @Sendable in $0.privacy(device: "U", action: .reset(bundleID: "b"), service: .contacts) },
                ["privacy", "U", "reset", "contacts", "b"]
            ),
            ({ @Sendable in $0.privacy(device: "U", action: .reset(), service: .all) }, ["privacy", "U", "reset", "all"]),
            ({ @Sendable in $0.statusBar(device: "U", .clear) }, ["status_bar", "U", "clear"]),
            ({ @Sendable in $0.ui(device: "U", .appearance(.dark)) }, ["ui", "U", "appearance", "dark"]),
            ({ @Sendable in $0.location(device: "U", .list) }, ["location", "U", "list"]),
            ({ @Sendable in $0.keychain(device: "U", .reset) }, ["keychain", "U", "reset"]),
            ({ @Sendable in $0.icloudSync(device: "U") }, ["icloud_sync", "U"]),
            ({ @Sendable in $0.logVerbose(enabled: true) }, ["logverbose", "enable"]),
            ({ @Sendable in $0.logVerbose(device: "U", enabled: false) }, ["logverbose", "U", "disable"]),
            ({ @Sendable in $0.runtime(.list(json: true)) }, ["runtime", "list", "-j"]),
            ({ @Sendable in $0.personalization(.scanAndPersonalize) }, ["personalization", "scan-and-personalize"]),
            ({ @Sendable in $0.personalization(.personalize(identifier: "ID")) }, ["personalization", "personalize", "ID"]),
            ({ @Sendable in $0.diagnose() }, ["diagnose"]),
            (
                { @Sendable in
                    $0.diagnose(
                        devices: ["U", "V"], output: "/diag", timeout: 120, noTimeout: true, noArchive: true, allLogs: true,
                        dataContainer: true, revealInFinder: false)
                },
                [
                    "diagnose", "-b", "-X", "--timeout=120", "--output=/diag", "--no-archive", "--all-logs", "--data-container",
                    "--udid=U", "--udid=V",
                ]
            ),
            ({ @Sendable in $0.diagnose(dataContainer: true) }, ["diagnose", "--data-container"]),
            (
                { @Sendable in $0.io(device: "U", .screenConfig(.power(false), display: "external")) },
                ["io", "U", "screenConfig", "--display=external", "power", "off"]
            ),
        ] as [(@Sendable (Simctl) -> Simctl, [String])]
    )
    func contentStateAndHost(build: @Sendable (Simctl) -> Simctl, expected: [String]) {
        #expect(Self.argv(build(Self.simctl())) == ["simctl"] + expected)
    }

    @Test("A direct launcher runs simctl's own executable with no tool prefix")
    func directLauncher() {
        let command = Simctl(context: ShellContext(environment: [:]), launcher: .direct(path: "/tools/simctl")).boot(device: "U").command()
        #expect(command.executableName == "/tools/simctl")
        #expect(command.arguments == ["boot", "U"])

        let hosted = Simctl(context: ShellContext(environment: [:]), launcher: .xcrun(path: "/usr/bin/xcrun")).list().command()
        #expect(hosted.executableName == "/usr/bin/xcrun")
        #expect(hosted.arguments == ["simctl", "list"])
    }

    @Test("Device set and profiles persist across operations, in either order")
    func optionsPersist() {
        let configured = Self.simctl().deviceSet("/sets/a").profiles("/profiles")
        #expect(Self.argv(configured.boot(device: "U")) == ["simctl", "--set", "/sets/a", "--profiles", "/profiles", "boot", "U"])
        #expect(Self.argv(configured.boot(device: "U").list()) == ["simctl", "--set", "/sets/a", "--profiles", "/profiles", "list"])
        #expect(Self.argv(Self.simctl().boot(device: "U").deviceSet("/sets/a")) == ["simctl", "--set", "/sets/a", "boot", "U"])
        #expect(
            Self.argv(Self.simctl().custom(["personalization", "revoke-manifests"]).profiles("/p")) == [
                "simctl", "--profiles", "/p", "personalization", "revoke-manifests",
            ])
    }

    @Test("Setting an option twice keeps the last value and nil removes it")
    func idempotentSetters() {
        #expect(Self.argv(Self.simctl().deviceSet("/a").deviceSet("/b").list()) == ["simctl", "--set", "/b", "list"])
        #expect(Self.argv(Self.simctl().deviceSet("/a").deviceSet(nil).list()) == ["simctl", "list"])
        #expect(Self.argv(Self.simctl().profiles("/a").profiles("/b").list()) == ["simctl", "--profiles", "/b", "list"])
        #expect(Self.argv(Self.simctl().profiles("/a").profiles(nil).list()) == ["simctl", "list"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(Self.argv(Self.simctl().boot(device: "U").shutdown(device: "V")) == ["simctl", "shutdown", "V"])
        #expect(Self.argv(Self.simctl().boot(device: "U").trailingArguments(["--x"]).shutdown(device: "V")) == ["simctl", "shutdown", "V"])
        #expect(Self.argv(Self.simctl().boot(device: "U").custom(["personalization"])) == ["simctl", "personalization"])
    }

    @Test("custom selects an unmodelled operation and an empty list selects none")
    func custom() {
        #expect(
            Self.argv(Self.simctl().custom(["example_subcommand", "U", "--flag"])) == [
                "simctl", "example_subcommand", "U", "--flag",
            ])
        #expect(Self.argv(Self.simctl().custom([])) == ["simctl"])
        #expect(Self.argv(Self.simctl()) == ["simctl"])
    }

    @Test("Trailing arguments follow the operation, a second call replaces them, and an empty list clears them")
    func trailingArguments() {
        let boot = Self.simctl().boot(device: "U")
        #expect(Self.argv(boot.trailingArguments(["--arch=arm64"])) == ["simctl", "boot", "U", "--arch=arm64"])
        #expect(Self.argv(boot.trailingArguments(["--a"]).trailingArguments(["--b", "c"])) == ["simctl", "boot", "U", "--b", "c"])
        #expect(Self.argv(boot.trailingArguments(["--a"]).trailingArguments([])) == ["simctl", "boot", "U"])
        #expect(Self.argv(Self.simctl().deviceSet("/s").custom(["x"]).trailingArguments(["y"])) == ["simctl", "--set", "/s", "x", "y"])
    }

    @Test("Trailing arguments reach simctl, not the launched app or spawned executable")
    func trailingArgumentsBeforeAppArguments() {
        #expect(
            Self.argv(Self.simctl().launch(device: "U", bundleID: "b", arguments: ["-x"]).trailingArguments(["--stdout=/o"])) == [
                "simctl", "launch", "--stdout=/o", "U", "b", "-x",
            ])
        #expect(
            Self.argv(
                Self.simctl().launch(device: "U", bundleID: "b", arguments: ["-x"], terminateRunning: true)
                    .trailingArguments(["--future-flag"])) == [
                    "simctl", "launch", "--terminate-running-process", "--future-flag", "U", "b", "-x",
                ])
        #expect(
            Self.argv(
                Self.simctl().command(.spawnProcess(device: "U", executable: "log", arguments: ["show"])).trailingArguments(["--standalone"]
                ))
                == ["simctl", "spawn", "--standalone", "U", "log", "show"])
        #expect(
            Self.argv(Self.simctl().launch(device: "U", bundleID: "b", arguments: ["-x"]).trailingArguments(["--a"]).boot(device: "V")) == [
                "simctl", "boot", "V",
            ])
        #expect(
            SimctlCommand.launch(device: "U", bundleID: "b", arguments: ["-x"], terminateRunning: true).arguments == [
                "launch", "--terminate-running-process", "U", "b", "-x",
            ])
    }

    @Test("Empty lists add nothing")
    func emptyLists() {
        #expect(Self.argv(Self.simctl().delete(devices: [])) == ["simctl", "delete"])
        #expect(Self.argv(Self.simctl().erase(devices: [])) == ["simctl", "erase"])
        #expect(Self.argv(Self.simctl().addMedia(device: "U", paths: [])) == ["simctl", "addmedia", "U"])
        #expect(Self.argv(Self.simctl().boot(device: "U", disabledJobs: [], enabledJobs: [])) == ["simctl", "boot", "U"])
        #expect(Self.argv(Self.simctl().diagnose(devices: [])) == ["simctl", "diagnose"])
        #expect(Self.argv(Self.simctl().launch(device: "U", bundleID: "b", arguments: [])) == ["simctl", "launch", "U", "b"])
        #expect(Self.argv(Self.simctl().launch(device: "U", bundleID: "b", output: .files())) == ["simctl", "launch", "U", "b"])
    }

    @Test("Values with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(
            Self.argv(Self.simctl().create(name: "My iPhone", deviceType: "iPhone 18 Pro")) == [
                "simctl", "create", "My iPhone", "iPhone 18 Pro",
            ])
        #expect(Self.argv(Self.simctl().rename(device: "U", to: "-odd name")) == ["simctl", "rename", "U", "-odd name"])
        #expect(
            Self.argv(Self.simctl().launch(device: "U", bundleID: "b", arguments: ["-flag", "two words"])) == [
                "simctl", "launch", "U", "b", "-flag", "two words",
            ])
        #expect(Self.argv(Self.simctl().deviceSet("/My Sets/-a").list()) == ["simctl", "--set", "/My Sets/-a", "list"])
    }

    @Test("A device set or profiles path that starts with a dash stays a separate value, the only form simctl accepts")
    func dashLeadingGlobalOptionValues() {
        #expect(
            Self.argv(Self.simctl().deviceSet("-sets").profiles("-profiles").list()) == [
                "simctl", "--set", "-sets", "--profiles", "-profiles", "list",
            ])
    }

    @Test("command(_:) selects the same argv as the method of the same name")
    func typedCommands() {
        #expect(Self.argv(Self.simctl().command(.boot(device: "U"))) == Self.argv(Self.simctl().boot(device: "U")))
        #expect(
            Self.argv(Self.simctl().command(.launch(device: "U", bundleID: "b", arguments: ["-x"])))
                == Self.argv(Self.simctl().launch(device: "U", bundleID: "b", arguments: ["-x"])))
        #expect(SimctlCommand("personalization", "scan-and-personalize").arguments == ["personalization", "scan-and-personalize"])
        #expect(SimctlCommand.personalization(.scanAndPersonalize) == SimctlCommand("personalization", "scan-and-personalize"))
        #expect(
            Self.argv(Self.simctl().command(.diagnose(dataContainer: true))) == Self.argv(Self.simctl().diagnose(dataContainer: true)))
        #expect(
            Self.argv(Self.simctl().command(.list(jsonOutput: .fileDescriptor(4))))
                == Self.argv(Self.simctl().list(jsonOutput: .fileDescriptor(4))))
        #expect(SimctlCommand.erase(devices: ["all"]) == SimctlCommand("erase", "all"))
        #expect(Set([SimctlCommand.list(), .list(), .help()]).count == 2)
    }

    @Test("Xcrun hosts simctl behind its own options and executable")
    func hostedByXcrun() {
        let xcrun = Xcrun(context: ShellContext(environment: [:]), executablePath: "/usr/bin/xcrun")
            .option(.sdk("iphonesimulator"))
            .tool("ignored", arguments: ["dropped"])
        let command = xcrun.simctl().deviceSet("/s").list(json: true).command()
        #expect(command.executableName == "/usr/bin/xcrun")
        #expect(command.arguments == ["--sdk", "iphonesimulator", "simctl", "--set", "/s", "list", "--json"])
        #expect(Xcrun(context: ShellContext(environment: [:])).simctl().command().arguments == ["simctl"])
    }

    @Test("The configuration and output destinations carry over")
    func configuration() {
        let command = Self.simctl()
            .list()
            .updatingConfiguration { $0.env("A", "1").workingDirectory("/work") }
            .command()
        #expect(command.environmentOverrides == ["A": "1"])
        #expect(command.workingDirectoryOverride == "/work")
    }
}

@Suite("Simctl child environment")
struct SimctlChildEnvironmentTests {
    private static func simctl() -> Simctl {
        Simctl(context: ShellContext(environment: [:]))
    }

    @Test("launch prefixes its environment with SIMCTL_CHILD_")
    func launch() {
        let command = Self.simctl().launch(device: "booted", bundleID: "com.example.app", environment: ["MODE": "test"]).command()
        #expect(command.arguments == ["simctl", "launch", "booted", "com.example.app"])
        #expect(command.environmentOverrides == ["SIMCTL_CHILD_MODE": "test"])
        #expect(Self.simctl().launch(device: "booted", bundleID: "com.example.app").command().environmentOverrides.isEmpty)
    }

    @Test(
        "boot, reboot, and spawn forward their environment the same way",
        arguments: [
            { @Sendable in $0.boot(device: "U", environment: ["MODE": "test"]) },
            { @Sendable in $0.reboot(device: "U", environment: ["MODE": "test"]) },
            { @Sendable in $0.spawnProcess(device: "U", executable: "ls", environment: ["MODE": "test"]) },
        ] as [@Sendable (Simctl) -> Simctl]
    )
    func otherOperations(build: @Sendable (Simctl) -> Simctl) {
        #expect(build(Self.simctl()).command().environmentOverrides == ["SIMCTL_CHILD_MODE": "test"])
    }

    @Test("Selecting another operation replaces the environment")
    func replacement() {
        let launch = Self.simctl()
            .env("SIMCTL_CHILD_COMMON", "shared")
            .launch(device: "booted", bundleID: "com.example.first", environment: ["FIRST": "1"])

        #expect(launch.command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared", "SIMCTL_CHILD_FIRST": "1"])
        #expect(launch.list().command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared"])
        #expect(launch.custom(["x"]).command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared"])
        #expect(
            launch.launch(device: "booted", bundleID: "com.example.second", environment: ["SECOND": "2"])
                .command().environmentOverrides == ["SIMCTL_CHILD_COMMON": "shared", "SIMCTL_CHILD_SECOND": "2"]
        )
    }

    @Test("Explicit configuration of a prefixed name wins")
    func explicitConfigurationWins() {
        let command = Self.simctl()
            .env("SIMCTL_CHILD_MODE", "override")
            .launch(device: "booted", bundleID: "com.example.app", environment: ["MODE": "default", "OTHER": "value"])
            .unsetEnv("SIMCTL_CHILD_OTHER")
            .command()

        #expect(command.environmentOverrides == ["SIMCTL_CHILD_MODE": "override"])
        #expect(command.unsetEnvironmentVariables == ["SIMCTL_CHILD_OTHER"])
    }
}

@Suite("Simctl values")
struct SimctlValueTests {
    @Test("Raw values match simctl help")
    func rawValues() {
        #expect(SimctlListTarget.allCases.map(\.rawValue) == ["devices", "devicetypes", "runtimes", "pairs"])
        #expect(SimctlArchitecture.allCases.map(\.rawValue) == ["arm64", "x86_64"])
        #expect(
            [SimctlPrivacyAction.grant(bundleID: "b"), .revoke(bundleID: "b"), .reset()].map(\.name) == ["grant", "revoke", "reset"])
        #expect(
            [SimctlPrivacyAction.grant(bundleID: "a"), .revoke(bundleID: "b"), .reset(bundleID: "c"), .reset()].map(\.bundleID) == [
                "a", "b", "c", nil,
            ])
        #expect(
            [
                SimctlPrivacyService.all, .calendar, .contactsLimited, .contacts, .location, .locationAlways, .photosAdd, .photos,
                .mediaLibrary, .microphone, .motion, .reminders, .siri,
            ].map(\.rawValue) == [
                "all", "calendar", "contacts-limited", "contacts", "location", "location-always", "photos-add", "photos",
                "media-library", "microphone", "motion", "reminders", "siri",
            ])
        #expect(SimctlPrivacyService("focus").rawValue == "focus")
        #expect(
            SimctlStatusBarDataNetwork.allCases.map(\.rawValue) == [
                "hide", "wifi", "3g", "4g", "lte", "lte-a", "lte+", "5g", "5g+", "5g-uwb", "5g-uc",
            ])
        #expect(SimctlStatusBarWiFiMode.allCases.map(\.rawValue) == ["searching", "failed", "active"])
        #expect(SimctlStatusBarCellularMode.allCases.map(\.rawValue) == ["notSupported", "searching", "failed", "active"])
        #expect(SimctlStatusBarBatteryState.allCases.map(\.rawValue) == ["charging", "charged", "discharging"])
        #expect(SimctlAppearance.allCases.map(\.rawValue) == ["light", "dark"])
        #expect(
            SimctlContentSize.allCases.map(\.rawValue) == [
                "extra-small", "small", "medium", "large", "extra-large", "extra-extra-large", "extra-extra-extra-large",
                "accessibility-medium", "accessibility-large", "accessibility-extra-large", "accessibility-extra-extra-large",
                "accessibility-extra-extra-extra-large",
            ])
        #expect(SimctlVideoCodec.allCases.map(\.rawValue) == ["h264", "hevc"])
        #expect(SimctlMaskPolicy.allCases.map(\.rawValue) == ["ignored", "alpha", "black"])
        #expect(SimctlScreenshotType.allCases.map(\.rawValue) == ["png", "tiff", "bmp", "gif", "jpeg"])
    }

    @Test(
        "Location actions render their arguments",
        arguments: [
            (SimctlLocationAction.list, ["list"]),
            (.clear, ["clear"]),
            (.set(SimctlCoordinate(latitude: 37.5, longitude: -122.25)), ["set", "37.5,-122.25"]),
            (.set(SimctlCoordinate(latitude: 0.00001, longitude: 1)), ["set", "0.00001,1.0"]),
            (.run(scenario: "City Run"), ["run", "City Run"]),
            (
                .start(waypoints: [SimctlCoordinate(latitude: 1, longitude: 2), SimctlCoordinate(latitude: 3, longitude: 4)]),
                ["start", "1.0,2.0", "3.0,4.0"]
            ),
            (
                .start(
                    waypoints: [SimctlCoordinate(latitude: 1, longitude: 2), SimctlCoordinate(latitude: 3, longitude: 4)], speed: 260,
                    pacing: .distance(meters: 1000)),
                ["start", "--speed=260.0", "--distance=1000.0", "1.0,2.0", "3.0,4.0"]
            ),
            (.start(waypoints: [], pacing: .interval(seconds: 0.5)), ["start", "--interval=0.5"]),
            (.startFromStdin(), ["start", "-"]),
            (.startFromStdin(speed: 12.5, pacing: .interval(seconds: 2)), ["start", "--speed=12.5", "--interval=2.0", "-"]),
        ] as [(SimctlLocationAction, [String])]
    )
    func locationActions(action: SimctlLocationAction, expected: [String]) {
        #expect(action.arguments == expected)
    }

    @Test("A status bar override renders only the fields it sets, in a fixed order")
    func statusBarOverride() {
        let all = SimctlStatusBarOverride(
            time: "9:41", dataNetwork: .fiveGPlus, wifiMode: .active, wifiBars: 3, cellularMode: .notSupported, cellularBars: 0,
            operatorName: "", batteryState: .charged, batteryLevel: 100)
        #expect(
            SimctlStatusBarAction.override(all).arguments == [
                "override", "--time", "9:41", "--dataNetwork", "5g+", "--wifiMode", "active", "--wifiBars", "3", "--cellularMode",
                "notSupported", "--cellularBars", "0", "--operatorName", "", "--batteryState", "charged", "--batteryLevel", "100",
            ])
        #expect(
            SimctlStatusBarAction.override(SimctlStatusBarOverride(batteryLevel: 50)).arguments == ["override", "--batteryLevel", "50"])
        #expect(SimctlStatusBarAction.override(SimctlStatusBarOverride()).arguments == ["override"])
        #expect(SimctlStatusBarAction.list.arguments == ["list"])
        #expect(SimctlStatusBarAction.clear.arguments == ["clear"])
    }

    @Test(
        "UI options read without a value and set with one",
        arguments: [
            (SimctlUIOption.appearance(), ["appearance"]),
            (.appearance(.light), ["appearance", "light"]),
            (.increaseContrast(), ["increase_contrast"]),
            (.increaseContrast(true), ["increase_contrast", "enabled"]),
            (.increaseContrast(false), ["increase_contrast", "disabled"]),
            (.contentSize(), ["content_size"]),
            (.contentSize(.accessibilityExtraLarge), ["content_size", "accessibility-extra-large"]),
            (.incrementContentSize, ["content_size", "increment"]),
            (.decrementContentSize, ["content_size", "decrement"]),
        ] as [(SimctlUIOption, [String])]
    )
    func uiOptions(option: SimctlUIOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Keychain actions and app containers render their arguments")
    func keychainAndContainers() {
        #expect(SimctlKeychainAction.addRootCert(path: "ca.pem").arguments == ["add-root-cert", "ca.pem"])
        #expect(SimctlKeychainAction.addCert(path: "-odd.pem").arguments == ["add-cert", "-odd.pem"])
        #expect(SimctlKeychainAction.reset.arguments == ["reset"])
        #expect(
            [SimctlAppContainer.app, .data, .groups, .group("group.com.example")].map(\.argument) == [
                "app", "data", "groups", "group.com.example",
            ])
    }

    @Test(
        "Runtime operations render their arguments",
        arguments: [
            (SimctlRuntimeOperation.add(path: "r.dmg"), ["add", "r.dmg"]),
            (.add(path: "r.dmg", move: true, async: true), ["add", "r.dmg", "--move", "--async"]),
            (.delete(.identifier("ID")), ["delete", "ID"]),
            (.delete(.all, dryRun: true, keepAsset: true), ["delete", "all", "--dry-run", "--keep-asset"]),
            (.delete(.notUsedSinceDays(30)), ["delete", "--notUsedSinceDays", "30"]),
            (.delete(.unusable), ["delete", "--unusable"]),
            (.delete(.outdated), ["delete", "--outdated"]),
            (.unmount(identifier: "ID"), ["unmount", "ID"]),
            (.verify(identifier: "ID"), ["verify", "ID"]),
            (.verify(identifier: "ID", strict: true), ["verify", "--strict", "ID"]),
            (.list(), ["list"]),
            (.list(verbose: true, json: true), ["list", "-v", "-j"]),
            (.list(json: true, jsonOutput: .file(path: "/out/My Runtimes.json")), ["list", "-j", "--json-output=/out/My Runtimes.json"]),
            (.list(jsonOutput: .fileDescriptor(3)), ["list", "-j", "--json-fd=3"]),
            (.scanAndMount, ["scan-and-mount"]),
            (.matchList(), ["match", "list"]),
            (.matchList(verbose: true, json: true), ["match", "list", "-v", "-j"]),
            (.matchList(verbose: true, jsonOutput: .file(path: "/m.json")), ["match", "list", "-v", "-j", "--json-output=/m.json"]),
            (.matchSet(sdk: "iphoneos27.3", runtimeBuild: "24D1"), ["match", "set", "iphoneos27.3", "24D1"]),
            (
                .matchSet(sdk: "iphoneos27.3", runtimeBuild: nil, sdkBuild: "24D2"),
                ["match", "set", "iphoneos27.3", "--default", "--sdkBuild", "24D2"]
            ),
            (.updateDyldSharedCache(runtime: "R"), ["dyld_shared_cache", "update", "R"]),
            (.updateDyldSharedCache(runtime: nil, force: true), ["dyld_shared_cache", "update", "--all", "--force"]),
            (.removeDyldSharedCache(runtime: nil), ["dyld_shared_cache", "remove", "--all"]),
        ] as [(SimctlRuntimeOperation, [String])]
    )
    func runtimeOperations(operation: SimctlRuntimeOperation, expected: [String]) {
        #expect(operation.arguments == expected)
    }

    @Test(
        "IO operations render their arguments",
        arguments: [
            (SimctlIOOperation.enumerate(), ["enumerate"]),
            (.enumerate(poll: true), ["enumerate", "--poll"]),
            (.poll, ["poll"]),
            (.recordVideo(path: "v.mov"), ["recordVideo", "v.mov"]),
            (
                .recordVideo(path: "My Video.mov", codec: .h264, display: "internal", mask: .black, force: true),
                ["recordVideo", "--codec=h264", "--display=internal", "--mask=black", "--force", "My Video.mov"]
            ),
            (.screenshot(path: "-"), ["screenshot", "-"]),
            (
                .screenshot(path: "s.jpg", type: .jpeg, display: "1", mask: .alpha),
                ["screenshot", "--type=jpeg", "--display=1", "--mask=alpha", "s.jpg"]
            ),
            (.screenConfig(.power(true)), ["screenConfig", "power", "on"]),
            (.screenConfig(.power(false), display: "Internal-1"), ["screenConfig", "--display=Internal-1", "power", "off"]),
            (.screenConfig(.geometry(width: 1179, height: 2556)), ["screenConfig", "geometry", "1179x2556"]),
            (
                .screenConfig(.geometry(width: 393, height: 852, scale: 3), display: "1"),
                ["screenConfig", "--display=1", "geometry", "393x852@3.0"]
            ),
            (.screenConfig(.geometry(width: 800, height: 600, scale: 1.5)), ["screenConfig", "geometry", "800x600@1.5"]),
        ] as [(SimctlIOOperation, [String])]
    )
    func ioOperations(operation: SimctlIOOperation, expected: [String]) {
        #expect(operation.arguments == expected)
    }

    @Test(
        "Personalization actions render their arguments",
        arguments: [
            (SimctlPersonalizationAction.personalize(identifier: "ID"), ["personalize", "ID"]),
            (.removeManifest(identifier: "ID"), ["remove-manifest", "ID"]),
            (.removeAllManifests, ["remove-all-manifests"]),
            (.removePersonalization(identifier: "-ID with space"), ["remove-personalization", "-ID with space"]),
            (.revokeManifests, ["revoke-manifests"]),
            (.scanAndPersonalize, ["scan-and-personalize"]),
        ] as [(SimctlPersonalizationAction, [String])]
    )
    func personalizationActions(action: SimctlPersonalizationAction, expected: [String]) {
        #expect(action.arguments == expected)
    }

    @Test("JSON destinations render one equals-form flag")
    func jsonDestinations() {
        #expect(SimctlJSONDestination.fileDescriptor(5).arguments == ["--json-fd=5"])
        #expect(SimctlJSONDestination.file(path: "/My Dir/out.json").arguments == ["--json-output=/My Dir/out.json"])
    }

    @Test("Launch outputs render their flags")
    func launchOutputs() {
        #expect(SimctlLaunchOutput.console.arguments == ["--console"])
        #expect(SimctlLaunchOutput.consolePTY.arguments == ["--console-pty"])
        #expect(SimctlLaunchOutput.files(stdout: "/o").arguments == ["--stdout=/o"])
        #expect(SimctlLaunchOutput.files(stderr: "/e").arguments == ["--stderr=/e"])
        #expect(SimctlLaunchOutput.files().arguments.isEmpty)
    }
}
