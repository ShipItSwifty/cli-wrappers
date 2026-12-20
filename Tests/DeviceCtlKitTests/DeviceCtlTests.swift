import SwiftyShell
import Testing
import XcrunKit

@testable import DeviceCtlKit

/// A hermetic `devicectl` that runs the tool directly, so `arguments` start at the subcommand.
private func devicectl() -> DeviceCtl {
    DeviceCtl(context: ShellContext(environment: [:]), launcher: .direct(path: "devicectl"))
}

typealias DeviceCtlBuilder = @Sendable (DeviceCtl) -> DeviceCtl

@Suite("DeviceCtl core")
struct DeviceCtlTests {
    @Test("The default launcher runs devicectl through xcrun")
    func xcrunLauncher() {
        let command = DeviceCtl(context: ShellContext(environment: [:])).listDevices().command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["devicectl", "list", "devices"])
        let custom = DeviceCtl(context: ShellContext(environment: [:]), launcher: .xcrun(path: "/usr/bin/xcrun")).listPlugins().command()
        #expect(custom.executableName == "/usr/bin/xcrun")
        #expect(custom.arguments == ["devicectl", "list", "plugins"])
    }

    @Test("The direct launcher runs the devicectl executable with no prefix")
    func directLauncher() {
        let command = DeviceCtl(context: ShellContext(environment: [:]), launcher: .direct(path: "/opt/devicectl")).listDevices().command()
        #expect(command.executableName == "/opt/devicectl")
        #expect(command.arguments == ["list", "devices"])
        #expect(devicectl().command().arguments.isEmpty)
    }

    @Test("Output options render after the operation's options and before its positionals")
    func outputOptionPlacement() {
        let arguments = devicectl()
            .jsonOutput("/tmp/o.json").deviceTimeout(seconds: 5).quiet().verbose().omitDeprecatedFieldsInJSON().logOutput("/tmp/l.log")
            .install(device: "D", path: "A.app", columns: DeviceCtlColumnOptions(columns: ["*"]))
            .command().arguments
        #expect(
            arguments == [
                "device", "install", "app", "--device=D", "--columns=*", "--json-output=/tmp/o.json", "--timeout=5", "--quiet", "--verbose",
                "--omit-deprecated-fields-in-json", "--log-output=/tmp/l.log", "--", "A.app",
            ])
    }

    @Test("Output options persist across an operation change, in either call order")
    func outputOptionsPersist() {
        let expected = ["list", "devices", "--json-output=-", "--timeout=20"]
        #expect(devicectl().jsonOutput().deviceTimeout(seconds: 20).details(device: "D").listDevices().command().arguments == expected)
        #expect(devicectl().details(device: "D").jsonOutput().listDevices().deviceTimeout(seconds: 20).command().arguments == expected)
        #expect(devicectl().jsonOutput().custom(["list", "devices"]).command().arguments == ["list", "devices", "--json-output=-"])
    }

    @Test("Each setter called twice renders once, with its last value")
    func idempotentSetters() {
        let arguments = devicectl().listPlugins()
            .jsonOutput("/a.json").jsonOutput("/b.json")
            .deviceTimeout(seconds: 1).deviceTimeout(seconds: 2)
            .quiet().quiet()
            .verbose().verbose()
            .omitDeprecatedFieldsInJSON().omitDeprecatedFieldsInJSON()
            .logOutput("/a.log").logOutput("/b.log")
            .command().arguments
        #expect(
            arguments == [
                "list", "plugins", "--json-output=/b.json", "--timeout=2", "--quiet", "--verbose", "--omit-deprecated-fields-in-json",
                "--log-output=/b.log",
            ])
    }

    @Test("Setters remove their option with nil or false")
    func settersRemove() {
        let arguments = devicectl().listPlugins()
            .jsonOutput().jsonOutput(nil)
            .deviceTimeout(seconds: 1).deviceTimeout(seconds: nil)
            .quiet().quiet(false)
            .verbose().verbose(false)
            .omitDeprecatedFieldsInJSON().omitDeprecatedFieldsInJSON(false)
            .logOutput("/a.log").logOutput(nil)
            .command().arguments
        #expect(arguments == ["list", "plugins"])
    }

    @Test("Launch keeps every option before a -- that precedes the bundle id and app arguments")
    func launchOrdering() {
        let arguments = devicectl()
            .launch(
                device: "D", bundleID: "com.example.app", terminateExisting: true, environment: ["B": "2", "A": "1"],
                arguments: ["-v", "--timeout", "x"]
            )
            .jsonOutput("/tmp/out.json")
            .trailingArguments(["--future-flag"])
            .command().arguments
        #expect(
            arguments == [
                "device", "process", "launch", "--device=D", "--terminate-existing", #"--environment-variables={"A":"1","B":"2"}"#,
                "--json-output=/tmp/out.json", "--future-flag", "--", "com.example.app", "-v", "--timeout", "x",
            ])
    }

    @Test("Launch renders every option")
    func launchAllOptions() {
        let options = DeviceCtlLaunchOptions(
            user: "501", workingDirectory: "/tmp", architecture: "arm64", activate: false, display: "DISP",
            launchPersistentIdentifier: "AAAA", sanitizer: .tsan, ubsanEnabled: true,
            backgroundContentFetchingEnabled: true)
        let arguments = devicectl()
            .launch(
                device: "D", bundleID: "com.example.app", terminateExisting: true, console: true, startStopped: true,
                environment: ["K": "V"], payloadURL: "exampleapp://x", options: options, arguments: ["--verbose", "two words"]
            )
            .command().arguments
        #expect(
            arguments == [
                "device", "process", "launch", "--device=D", "--user=501", "--working-directory=/tmp", "--arch=arm64", "--no-activate",
                "--display=DISP", "--launch-persistent-identifier=AAAA", "--tsan-enabled", "--ubsan-enabled",
                "--background-content-fetching-enabled", "--terminate-existing", "--console", "--start-stopped",
                #"--environment-variables={"K":"V"}"#, "--payload-url=exampleapp://x", "--", "com.example.app", "--verbose", "two words",
            ])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            devicectl().launch(device: "D", bundleID: "com.example.app", arguments: ["-v"]).listDevices().command().arguments == [
                "list", "devices",
            ])
        #expect(
            devicectl().install(device: "D", path: "A.app").trailingArguments(["--x"]).details(device: "E").command().arguments == [
                "device", "info", "details", "--device=E",
            ])
    }

    @Test("Custom passes its arguments as given, with no separator, and keeps the output options")
    func custom() {
        #expect(
            devicectl().custom(["device", "future", "--device", "D", "positional"]).quiet().command().arguments == [
                "device", "future", "--device", "D", "positional", "--quiet",
            ])
        #expect(
            devicectl().launch(device: "D", bundleID: "b", arguments: ["-v"]).custom(["list", "x"]).command().arguments == ["list", "x"])
        #expect(devicectl().custom([]).command().arguments.isEmpty)
        #expect(devicectl().custom(["list"]).trailingArguments(["devices"]).command().arguments == ["list", "devices"])
    }

    @Test("Trailing arguments go before the separator and a second call replaces the first")
    func trailingArguments() {
        #expect(
            devicectl().uninstall(device: "D", bundleID: "com.example.app").trailingArguments(["--a"]).trailingArguments(["--b", "1"])
                .command().arguments == ["device", "uninstall", "app", "--device=D", "--b", "1", "--", "com.example.app"])
        #expect(
            devicectl().details(device: "D").trailingArguments(["--x"]).command().arguments == [
                "device", "info", "details", "--device=D", "--x",
            ])
        #expect(
            devicectl().details(device: "D").trailingArguments([]).command().arguments == ["device", "info", "details", "--device=D"])
    }

    @Test("Positionals with spaces or a leading dash stay positionals")
    func awkwardPositionals() {
        #expect(
            devicectl().install(device: "my device", path: "-odd.app").command().arguments == [
                "device", "install", "app", "--device=my device", "--", "-odd.app",
            ])
        #expect(
            devicectl().uninstall(device: "D", bundleID: "-com.example.app").command().arguments == [
                "device", "uninstall", "app", "--device=D", "--", "-com.example.app",
            ])
        #expect(
            devicectl().simulateLocationScenario(device: "D", scenario: "City Run").command().arguments == [
                "device", "simulate", "location", "scenario", "--device=D", "--", "City Run",
            ])
    }

    @Test("Option values with spaces or a leading dash stay attached to their option")
    func awkwardOptionValues() {
        #expect(
            devicectl().rename(device: "-Lab", name: "-Lab Phone").command().arguments == [
                "device", "rename", "--device=-Lab", "--name=-Lab Phone",
            ])
        #expect(
            devicectl().simulateLocation(device: "D", latitude: -33.8, longitude: -151.2).command().arguments == [
                "device", "simulate", "location", "coordinate", "--device=D", "--latitude=-33.8", "--longitude=-151.2",
            ])
        #expect(
            devicectl().listDevices(filter: DeviceCtlFilterOptions(search: "-beta", filter: "name BEGINSWITH '-'")).command().arguments == [
                "list", "devices", "--search=-beta", "--filter=name BEGINSWITH '-'",
            ])
        #expect(
            devicectl().copyFromDevice(device: "D", source: "-src", domain: .temporary("-scratch"), destination: "-dst").command()
                .arguments == [
                    "device", "copy", "from", "--device=D", "--source=-src", "--domain-type=temporary", "--domain-identifier=-scratch",
                    "--destination=-dst",
                ])
        #expect(
            devicectl().jsonOutput("-out.json").logOutput("-log.txt").details(device: "D").command().arguments == [
                "device", "info", "details", "--device=D", "--json-output=-out.json", "--log-output=-log.txt",
            ])
    }

    @Test("Empty lists add nothing, and empty positionals add no separator")
    func emptyLists() {
        #expect(
            devicectl().launch(device: "D", bundleID: "com.example.app", environment: [:], arguments: []).command().arguments == [
                "device", "process", "launch", "--device=D", "--", "com.example.app",
            ])
        #expect(
            devicectl().installProfiles(device: "D", paths: []).command().arguments == ["device", "profile", "install", "--device=D"])
        #expect(
            devicectl().postNotifications(device: "D", names: []).command().arguments == ["device", "notification", "post", "--device=D"])
        #expect(devicectl().manageDDIsUpdate(sourceDirectories: []).command().arguments == ["manage", "ddis", "update"])
    }
}

@Suite("DeviceCtl device info")
struct DeviceCtlInfoTests {
    @Test(
        "Every device info operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.details(device: "D") }, ["device", "info", "details", "--device=D"]),
            ({ @Sendable in $0.processes(device: "D") }, ["device", "info", "processes", "--device=D"]),
            ({ @Sendable in $0.displays(device: "D") }, ["device", "info", "displays", "--device=D"]),
            ({ @Sendable in $0.displays(device: "D", stream: true) }, ["device", "info", "displays", "--device=D", "--stream"]),
            ({ @Sendable in $0.appearanceInfo(device: "D") }, ["device", "info", "appearance", "--device=D"]),
            ({ @Sendable in $0.audioInfo(device: "D") }, ["device", "info", "audio", "--device=D"]),
            ({ @Sendable in $0.authListing(device: "D") }, ["device", "info", "authListing", "--device=D"]),
            ({ @Sendable in $0.lockState(device: "D") }, ["device", "info", "lockState", "--device=D"]),
            ({ @Sendable in $0.mountpoint(device: "D") }, ["device", "info", "mountpoint", "--device=D"]),
            ({ @Sendable in $0.standbyInfo(device: "D") }, ["device", "info", "standby", "--device=D"]),
            ({ @Sendable in $0.voiceOverInfo(device: "D") }, ["device", "info", "voiceover", "--device=D"]),
            ({ @Sendable in $0.appResizeInfo(device: "D") }, ["device", "info", "appResize", "--device=D"]),
            ({ @Sendable in $0.ddiServices(device: "D") }, ["device", "info", "ddiServices", "--device=D"]),
            (
                { @Sendable in $0.ddiServices(device: "D", autoMountDDIs: false) },
                ["device", "info", "ddiServices", "--device=D", "--no-auto-mount-ddis"]
            ),
            (
                { @Sendable in $0.ddiServices(device: "D", autoMountDDIs: true) },
                ["device", "info", "ddiServices", "--device=D", "--auto-mount-ddis"]
            ),
            ({ @Sendable in $0.apps(device: "D") }, ["device", "info", "apps", "--device=D"]),
            (
                { @Sendable in $0.apps(device: "D", bundleID: "com.example.app") },
                ["device", "info", "apps", "--device=D", "--bundle-id=com.example.app"]
            ),
            (
                { @Sendable in $0.files(device: "D", domain: .appData(bundleID: "com.example.app")) },
                ["device", "info", "files", "--device=D", "--domain-type=appDataContainer", "--domain-identifier=com.example.app"]
            ),
            (
                { @Sendable in
                    $0.files(
                        device: "D", domain: .crashLogs, username: "mobile", subdirectory: "Retired", recurse: false,
                        filter: DeviceCtlFilterOptions(search: "ips"))
                },
                [
                    "device", "info", "files", "--device=D", "--domain-type=systemCrashLogs", "--username=mobile", "--subdirectory=Retired",
                    "--no-recurse", "--search=ips",
                ]
            ),
            (
                { @Sendable in $0.appIcon(device: "D", app: .bundleID("com.example.app")) },
                ["device", "info", "appIcon", "--device=D", "--app-bundle-id=com.example.app"]
            ),
            (
                { @Sendable in
                    $0.appIcon(
                        device: "D", app: .path("/Applications/ExampleApp.app"), allowPlaceholder: false, width: 60, height: 60.5,
                        scale: 0.00001, destination: "/i.png")
                },
                [
                    "device", "info", "appIcon", "--device=D", "--app-path=/Applications/ExampleApp.app", "--allow-placeholder=false",
                    "--width=60.0", "--height=60.5", "--scale=0.00001", "--destination=/i.png",
                ]
            ),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func operations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }

    @Test("Apps renders its filters, bundle id, and table options")
    func appsWithEveryOption() {
        let arguments = devicectl()
            .apps(
                device: "D", bundleID: "com.example.app",
                options: DeviceCtlAppListOptions(
                    includeAppClips: true, includeRemovableApps: false, includeDefaultApps: true, requireContainerAccess: true,
                    includeAppGroupIdentifiers: true, includeContainerPaths: true, includeAllApps: true),
                filter: DeviceCtlFilterOptions(
                    search: "jot", filter: "name CONTAINS 'x'", sortBy: "Name",
                    columns: DeviceCtlColumnOptions(columns: ["a", "b"], hideDefaultColumns: true, hideHeaders: true))
            )
            .command().arguments
        #expect(
            arguments == [
                "device", "info", "apps", "--device=D", "--include-app-clips", "--no-include-removable-apps", "--include-default-apps",
                "--require-container-access", "--include-app-group-identifiers", "--include-container-paths", "--include-all-apps",
                "--bundle-id=com.example.app", "--search=jot", "--filter=name CONTAINS 'x'", "--sort-by=Name", "--columns=a", "--columns=b",
                "--hide-default-columns", "--hide-headers",
            ])
    }
}

@Suite("DeviceCtl apps and processes")
struct DeviceCtlAppTests {
    @Test(
        "Every app and process operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.install(device: "D", path: "A.app") }, ["device", "install", "app", "--device=D", "--", "A.app"]),
            (
                { @Sendable in $0.install(device: "D", path: "A.app", columns: DeviceCtlColumnOptions(columns: ["*"], hideHeaders: true)) },
                ["device", "install", "app", "--device=D", "--columns=*", "--hide-headers", "--", "A.app"]
            ),
            (
                { @Sendable in $0.uninstall(device: "D", bundleID: "com.example.app") },
                ["device", "uninstall", "app", "--device=D", "--", "com.example.app"]
            ),
            (
                { @Sendable in $0.launch(device: "D", bundleID: "com.example.app") },
                ["device", "process", "launch", "--device=D", "--", "com.example.app"]
            ),
            (
                { @Sendable in $0.openURL(device: "D", url: "exampleapp://x") },
                ["device", "process", "openURL", "--device=D", "--", "exampleapp://x"]
            ),
            (
                { @Sendable in
                    $0.openURL(
                        device: "D", url: "https://api.example.test",
                        options: DeviceCtlOpenURLOptions(activate: true, terminateExisting: true, display: "X"))
                },
                [
                    "device", "process", "openURL", "--device=D", "--activate", "--terminate-existing", "--display=X", "--",
                    "https://api.example.test",
                ]
            ),
            (
                { @Sendable in $0.signal(device: "D", pid: 42, signal: .sigusr1) },
                ["device", "process", "signal", "--device=D", "--pid=42", "--signal=SIGUSR1"]
            ),
            ({ @Sendable in $0.terminate(device: "D", pid: 7) }, ["device", "process", "terminate", "--device=D", "--pid=7"]),
            (
                { @Sendable in $0.terminate(device: "D", pid: 7, kill: true, wait: true, waitTimeout: 10) },
                ["device", "process", "terminate", "--device=D", "--pid=7", "--kill", "--wait", "--wait-timeout=10"]
            ),
            ({ @Sendable in $0.suspend(device: "D", pid: 7) }, ["device", "process", "suspend", "--device=D", "--pid=7"]),
            ({ @Sendable in $0.resume(device: "D", pid: 7) }, ["device", "process", "resume", "--device=D", "--pid=7"]),
            (
                { @Sendable in $0.sendMemoryWarning(device: "D", pid: 7) },
                ["device", "process", "sendMemoryWarning", "--device=D", "--pid=7"]
            ),
            (
                { @Sendable in $0.awaitTermination(device: "D", pid: 7) },
                ["device", "process", "awaitTermination", "--device=D", "--pid=7"]
            ),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func operations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }

    @Test("Signals render a name man signal lists, or a number")
    func signals() {
        let named: [DeviceCtlSignal] = [
            .sighup, .sigint, .sigquit, .sigill, .sigtrap, .sigabrt, .sigemt, .sigfpe, .sigkill, .sigbus, .sigsegv, .sigsys, .sigpipe,
            .sigalrm, .sigterm, .sigurg, .sigstop, .sigtstp, .sigcont, .sigchld, .sigttin, .sigttou, .sigio, .sigxcpu, .sigxfsz,
            .sigvtalrm, .sigprof, .sigwinch, .siginfo, .sigusr1, .sigusr2,
        ]
        #expect(Set(named).count == 31)
        #expect(named.allSatisfy { $0.rawValue.hasPrefix("SIG") && $0.rawValue == $0.rawValue.uppercased() })
        #expect(DeviceCtlSignal.sigterm.rawValue == "SIGTERM")
        #expect(DeviceCtlSignal.sigkill == DeviceCtlSignal("SIGKILL"))
        #expect(DeviceCtlSignal(number: 9).rawValue == "9")
        #expect(DeviceCtlSignal(number: 9) != .sigkill)
        #expect(
            devicectl().signal(device: "D", pid: 42, signal: DeviceCtlSignal(number: 9)).command().arguments == [
                "device", "process", "signal", "--device=D", "--pid=42", "--signal=9",
            ])
        #expect(DeviceCtlSignal.all == named)
    }

    @Test("All lists the 31 signals in signal-number order")
    func allSignalsInNumberOrder() {
        #expect(DeviceCtlSignal.all.count == 31)
        #expect(DeviceCtlSignal.all.first == .sighup)
        #expect(DeviceCtlSignal.all[8] == .sigkill)
        #expect(DeviceCtlSignal.all[14] == .sigterm)
        #expect(DeviceCtlSignal.all.last == .sigusr2)
    }

    @Test(
        "A name in any case, with or without SIG, or a number from 1 to 31 returns the static member",
        arguments: [
            ("SIGTERM", DeviceCtlSignal.sigterm), ("sigterm", .sigterm), ("TERM", .sigterm), ("term", .sigterm),
            ("SigKill", .sigkill), ("9", .sigkill), ("09", .sigkill), ("1", .sighup), ("31", .sigusr2), ("usr1", .sigusr1),
            ("winch", .sigwinch),
        ] as [(String, DeviceCtlSignal)]
    )
    func signalNames(input: String, expected: DeviceCtlSignal) {
        #expect(DeviceCtlSignal(name: input) == expected)
        #expect(DeviceCtlSignal(name: input)?.rawValue.hasPrefix("SIG") == true)
    }

    @Test(
        "Anything that names no signal returns nil",
        arguments: [
            "", "SIG", "sig", "KILLL", "SIGSIGKILL", "0", "32", "-9", "+9", " 9", "SIGTERM ", "9.0", "SIG9", "99999999999999999999999",
        ]
    )
    func unknownSignalNames(input: String) {
        #expect(DeviceCtlSignal(name: input) == nil)
    }
}

@Suite("DeviceCtl files and capture")
struct DeviceCtlFileTests {
    @Test(
        "Every copy and capture operation emits its full argv",
        arguments: [
            (
                { @Sendable in
                    $0.copyToDevice(
                        device: "D", sources: ["/a", "/b c"], domain: .appData(bundleID: "com.example.app"), destination: "Documents",
                        options: DeviceCtlCopyOptions(user: "mobile", removeExistingContent: true))
                },
                [
                    "device", "copy", "to", "--device=D", "--source=/a", "--source=/b c", "--domain-type=appDataContainer",
                    "--domain-identifier=com.example.app", "--destination=Documents", "--user=mobile", "--remove-existing-content=true",
                ]
            ),
            (
                { @Sendable in $0.copyFromDevice(device: "D", source: "log.txt", domain: .temporary("scratch"), destination: "/out") },
                [
                    "device", "copy", "from", "--device=D", "--source=log.txt", "--domain-type=temporary", "--domain-identifier=scratch",
                    "--destination=/out",
                ]
            ),
            (
                { @Sendable in
                    $0.copyFromDevice(
                        device: "D", source: "x", domain: .appGroup("group.com.example.app"),
                        options: DeviceCtlCopyOptions(removeExistingContent: false))
                },
                [
                    "device", "copy", "from", "--device=D", "--source=x", "--domain-type=appGroupDataContainer",
                    "--domain-identifier=group.com.example.app", "--remove-existing-content=false",
                ]
            ),
            (
                { @Sendable in $0.copyFromDevice(device: "D", source: "x", domain: DeviceCtlFileDomain(.systemCrashLogs)) },
                ["device", "copy", "from", "--device=D", "--source=x", "--domain-type=systemCrashLogs"]
            ),
            (
                { @Sendable in $0.screenshot(device: "D", destination: "/s.png") },
                ["device", "capture", "screenshot", "--device=D", "--destination=/s.png"]
            ),
            (
                { @Sendable in $0.screenshot(device: "D", destination: "/s.png", displayUniqueID: "U") },
                ["device", "capture", "screenshot", "--device=D", "--destination=/s.png", "--display-unique-id=U"]
            ),
            (
                { @Sendable in $0.screenRecord(device: "D", destination: "/r.mp4") },
                ["device", "capture", "screenrecording", "--device=D", "--destination=/r.mp4"]
            ),
            (
                { @Sendable in
                    $0.screenRecord(
                        device: "D", destination: "/r.mp4", displayUniqueID: "U", codec: .hevc, maskPolicy: .premultipliedAlpha,
                        duration: 5, wakeDisplay: false)
                },
                [
                    "device", "capture", "screenrecording", "--device=D", "--destination=/r.mp4", "--display-unique-id=U", "--codec=hevc",
                    "--mask-policy=premultipliedAlpha", "--duration=5.0", "--no-wake-display",
                ]
            ),
            (
                { @Sendable in $0.screenRecord(device: "D", destination: "/r.mp4", wakeDisplay: true) },
                ["device", "capture", "screenrecording", "--device=D", "--destination=/r.mp4", "--wake-display"]
            ),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func operations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }
}

@Suite("DeviceCtl settings and simulation")
struct DeviceCtlSettingsTests {
    @Test(
        "Every settings, orientation, and device action emits its full argv",
        arguments: [
            (
                { @Sendable in $0.appearance(device: "D", DeviceCtlAppearanceSettings(mode: .dark)) },
                ["device", "settings", "appearance", "--device=D", "--mode=dark"]
            ),
            (
                { @Sendable in $0.appearance(device: "D", DeviceCtlAppearanceSettings()) },
                ["device", "settings", "appearance", "--device=D"]
            ),
            (
                { @Sendable in $0.audio(device: "D", outputDevice: "systemDefault", inputDevice: "UID", volume: 40) },
                ["device", "settings", "audio", "--device=D", "--output-device=systemDefault", "--input-device=UID", "--volume=40"]
            ),
            ({ @Sendable in $0.audio(device: "D") }, ["device", "settings", "audio", "--device=D"]),
            ({ @Sendable in $0.biometrics(device: "D") }, ["device", "settings", "biometrics", "--device=D"]),
            ({ @Sendable in $0.biometrics(device: "D", .enable) }, ["device", "settings", "biometrics", "--device=D", "--enable"]),
            ({ @Sendable in $0.biometrics(device: "D", .disable) }, ["device", "settings", "biometrics", "--device=D", "--disable"]),
            ({ @Sendable in $0.standby(device: "D", .show) }, ["device", "settings", "standby", "--device=D", "--show"]),
            (
                { @Sendable in $0.standby(device: "D", .hide, duration: 3) },
                ["device", "settings", "standby", "--device=D", "--hide", "--duration=3.0"]
            ),
            ({ @Sendable in $0.voiceOver(device: "D", enabled: true) }, ["device", "settings", "voiceover", "--device=D", "--enable"]),
            (
                { @Sendable in $0.voiceOver(device: "D", enabled: false) },
                ["device", "settings", "voiceover", "--device=D", "--disable"]
            ),
            ({ @Sendable in $0.resetDevice(device: "D") }, ["device", "settings", "reset", "--device=D"]),
            ({ @Sendable in $0.orientation(device: "D") }, ["device", "orientation", "get", "--device=D"]),
            (
                { @Sendable in $0.setOrientation(device: "D", .landscapeLeft) },
                ["device", "orientation", "set", "--device=D", "--", "landscapeLeft"]
            ),
            ({ @Sendable in $0.rotate(device: "D", .right) }, ["device", "orientation", "rotate", "--device=D", "--", "right"]),
            ({ @Sendable in $0.observeAppResize(device: "D") }, ["device", "appResize", "observe", "--device=D"]),
            (
                { @Sendable in $0.setAppResize(device: "D", preferredSize: "800x600", cornerRadius: 12) },
                ["device", "appResize", "set", "--device=D", "--preferred-size=800x600", "--corner-radius=12.0"]
            ),
            ({ @Sendable in $0.startAppResize(device: "D") }, ["device", "appResize", "start", "--device=D"]),
            (
                { @Sendable in $0.startAppResize(device: "D", preferredSize: "1x1", cornerRadius: 0.5) },
                ["device", "appResize", "start", "--device=D", "--preferred-size=1x1", "--corner-radius=0.5"]
            ),
            ({ @Sendable in $0.reboot(device: "D") }, ["device", "reboot", "--device=D"]),
            (
                { @Sendable in $0.reboot(device: "D", style: .userspace, waitForDevice: true) },
                ["device", "reboot", "--device=D", "--style=userspace", "--wait-for-device"]
            ),
            ({ @Sendable in $0.rename(device: "D", name: "Lab Phone") }, ["device", "rename", "--device=D", "--name=Lab Phone"]),
            ({ @Sendable in $0.sysdiagnose(device: "D") }, ["device", "sysdiagnose", "--device=D"]),
            (
                { @Sendable in $0.sysdiagnose(device: "D", destination: "/d", gatherFullLogs: true, dryRunOnly: true) },
                ["device", "sysdiagnose", "--device=D", "--destination=/d", "--gather-full-logs", "--dry-run-only"]
            ),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func operations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }

    @Test("Appearance renders every setting")
    func appearanceSettings() {
        let settings = DeviceCtlAppearanceSettings(
            mode: .light, lookAndFeel: .tinted, textSize: .accessibilityLarge, largerAccessibilitySizes: true, increaseContrast: false,
            reduceMotion: true, reduceTransparency: false, showBorders: true, liquidGlassOpacity: 0.5, colorFilter: true,
            colorFilterType: .deuteranopia, colorFilterIntensity: 0.75)
        #expect(
            devicectl().appearance(device: "D", settings).command().arguments == [
                "device", "settings", "appearance", "--device=D", "--mode=light", "--look-and-feel=tinted",
                "--text-size=accessibility-large", "--larger-accessibility-sizes=on", "--increase-contrast=off", "--reduce-motion=on",
                "--reduce-transparency=off", "--show-borders=on", "--liquid-glass-opacity=0.5", "--color-filter=on",
                "--color-filter-type=deuteranopia", "--color-filter-intensity=0.75",
            ])
    }

    @Test(
        "Every simulation emits its full argv",
        arguments: [
            (
                { @Sendable in $0.simulateLocation(device: "D", latitude: 1.5, longitude: -2) },
                ["device", "simulate", "location", "coordinate", "--device=D", "--latitude=1.5", "--longitude=-2.0"]
            ),
            (
                { @Sendable in $0.simulateLocation(device: "D", latitude: 0.00001, longitude: -0.00002) },
                ["device", "simulate", "location", "coordinate", "--device=D", "--latitude=0.00001", "--longitude=-0.00002"]
            ),
            ({ @Sendable in $0.clearSimulatedLocation(device: "D") }, ["device", "simulate", "location", "clear", "--device=D"]),
            ({ @Sendable in $0.listLocationScenarios(device: "D") }, ["device", "simulate", "location", "list", "--device=D"]),
            (
                { @Sendable in $0.simulateLocationRoute(device: "D", .file("/r.json")) },
                ["device", "simulate", "location", "route", "--device=D", "--route-file=/r.json"]
            ),
            (
                { @Sendable in
                    $0.simulateLocationRoute(
                        device: "D",
                        .waypoints(
                            [.init(latitude: 37.5, longitude: -122.5), .init(latitude: 40, longitude: -74)], pacing: .distance(meters: 100),
                            speed: 5))
                },
                [
                    "device", "simulate", "location", "route", "--device=D", "--mode=distance", "--distance=100.0", "--speed=5.0",
                    "--waypoints=37.5,-122.5", "--waypoints=40.0,-74.0",
                ]
            ),
            (
                { @Sendable in
                    $0.simulateLocationRoute(
                        device: "D", .waypoints([.init(latitude: 0.00001, longitude: 2)], pacing: .interval(seconds: 2), speed: nil))
                },
                ["device", "simulate", "location", "route", "--device=D", "--mode=interval", "--interval=2.0", "--waypoints=0.00001,2.0"]
            ),
            ({ @Sendable in $0.showStatusBar(device: "D") }, ["device", "simulate", "statusBar", "show", "--device=D"]),
            ({ @Sendable in $0.clearStatusBar(device: "D") }, ["device", "simulate", "statusBar", "clear", "--device=D"]),
            (
                { @Sendable in $0.applyStatusBarPreset(device: "D", .lowBattery) },
                ["device", "simulate", "statusBar", "preset", "--device=D", "--", "low-battery"]
            ),
            (
                { @Sendable in
                    $0.overrideStatusBar(
                        device: "D",
                        DeviceCtlStatusBarOverride(
                            time: "9:41", dataNetwork: .fiveGUWB, wifiMode: .active, wifiStrength: 3, cellularMode: .active,
                            cellularStrength: 5, batteryState: .charging, batteryLevel: 80, batteryFailingToCharge: true))
                },
                [
                    "device", "simulate", "statusBar", "override", "--device=D", "--time=9:41", "--data-network=5GUWB",
                    "--wifi-mode=active", "--wifi-strength=3", "--cellular-mode=active", "--cellular-strength=5",
                    "--battery-state=charging", "--battery-level=80", "--battery-failing-to-charge",
                ]
            ),
            (
                { @Sendable in $0.simulateBiometrics(device: "D", .success) },
                ["device", "simulate", "biometrics", "--device=D", "--success"]
            ),
            (
                { @Sendable in $0.simulateBiometrics(device: "D", .failure) },
                ["device", "simulate", "biometrics", "--device=D", "--failure"]
            ),
            ({ @Sendable in $0.simulateShake(device: "D") }, ["device", "simulate", "shake", "--device=D"]),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func simulations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }

    @Test("Closed value sets match the values devicectl help lists")
    func rawValues() {
        #expect(
            DeviceCtlOrientation.allCases.map(\.rawValue) == [
                "portrait", "portraitUpsideDown", "landscapeLeft", "landscapeRight", "faceUp", "faceDown",
            ])
        #expect(DeviceCtlRotationDirection.allCases.map(\.rawValue) == ["left", "right"])
        #expect(DeviceCtlAppearance.allCases.map(\.rawValue) == ["light", "dark"])
        #expect(DeviceCtlLookAndFeel.allCases.map(\.rawValue) == ["clear", "tinted"])
        #expect(
            DeviceCtlTextSize.allCases.map(\.rawValue) == [
                "extra-small", "small", "medium", "large", "extra-large", "extra-extra-large", "extra-extra-extra-large",
                "accessibility-medium", "accessibility-large", "accessibility-extra-large", "accessibility-extra-extra-large",
                "accessibility-extra-extra-extra-large",
            ])
        #expect(DeviceCtlColorFilterType.allCases.map(\.rawValue) == ["grayscale", "protanopia", "deuteranopia", "tritanopia"])
        #expect(DeviceCtlRebootStyle.allCases.map(\.rawValue) == ["full", "userspace"])
        #expect(DeviceCtlCaptureCodec.allCases.map(\.rawValue) == ["h264", "hevc"])
        #expect(DeviceCtlMaskPolicy.allCases.map(\.rawValue) == ["ignored", "premultipliedAlpha", "black"])
        #expect(
            DeviceCtlStatusBarDataNetwork.allCases.map(\.rawValue) == [
                "hide", "wifi", "hotspot", "1x", "GPRS", "Edge", "UMTS", "4G", "LTE", "LTEA", "LTEPlus", "5G", "5GPlus", "5GUWB", "5GUC",
            ])
        #expect(DeviceCtlStatusBarConnectionMode.allCases.map(\.rawValue) == ["notSupported", "searching", "failed", "active"])
        #expect(DeviceCtlStatusBarBatteryState.allCases.map(\.rawValue) == ["draining", "charging", "charged"])
        #expect(DeviceCtlStatusBarPreset.allCases.map(\.rawValue) == ["screenshot", "low-battery", "no-service", "charging"])
        #expect(
            DeviceCtlPasteboardDataPolicy.allCases.map(\.rawValue) == [
                "match-source", "all-resolved", "all-promised", "promise-secondary", "threshold-data",
            ])
        #expect(DeviceCtlProfileType.allCases.map(\.rawValue) == ["provisioning", "configuration"])
        #expect(
            DeviceCtlFileDomain.Kind.allCases.map(\.rawValue) == [
                "temporary", "appDataContainer", "appGroupDataContainer", "systemCrashLogs",
            ])
        #expect(DeviceCtlStandbyAction.allCases.map(\.rawValue) == ["show", "hide"])
        #expect(DeviceCtlBiometricOutcome.allCases.map(\.rawValue) == ["success", "failure"])
    }
}

@Suite("DeviceCtl pasteboard and notifications")
struct DeviceCtlPasteboardTests {
    @Test(
        "Every pasteboard and notification operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.pasteboardCopy(device: "D") }, ["device", "pasteboard", "copy", "--device=D"]),
            (
                { @Sendable in $0.pasteboardCopy(device: "D", type: "public.png", files: ["a.png", "b c.png"], devicePasteboard: "p") },
                [
                    "device", "pasteboard", "copy", "--device=D", "--type=public.png", "--file=a.png", "--file=b c.png",
                    "--device-pasteboard=p",
                ]
            ),
            (
                { @Sendable in $0.pasteboardPaste(device: "D", type: "public.png", item: 1, devicePasteboard: "p") },
                ["device", "pasteboard", "paste", "--device=D", "--type=public.png", "--item=1", "--device-pasteboard=p"]
            ),
            ({ @Sendable in $0.pasteboardPaste(device: "D") }, ["device", "pasteboard", "paste", "--device=D"]),
            (
                { @Sendable in $0.pasteboardInfo(device: "D", devicePasteboard: "p") },
                ["device", "pasteboard", "info", "--device=D", "--device-pasteboard=p"]
            ),
            ({ @Sendable in $0.pasteboardInfo(device: "D") }, ["device", "pasteboard", "info", "--device=D"]),
            (
                { @Sendable in $0.pasteboardMonitor(device: "D", sessionTimeout: 30, devicePasteboard: "p") },
                ["device", "pasteboard", "monitor", "--device=D", "--session-timeout=30", "--device-pasteboard=p"]
            ),
            ({ @Sendable in $0.pasteboardTransferToDevice(device: "D") }, ["device", "pasteboard", "transfer", "to", "--device=D"]),
            ({ @Sendable in $0.pasteboardTransferFromDevice(device: "D") }, ["device", "pasteboard", "transfer", "from", "--device=D"]),
            ({ @Sendable in $0.pasteboardSyncWithHost(device: "D") }, ["device", "pasteboard", "sync-with-host", "--device=D"]),
            (
                { @Sendable in $0.postNotifications(device: "D", names: ["com.example.a", "com.example.b"]) },
                ["device", "notification", "post", "--device=D", "--name=com.example.a", "--name=com.example.b"]
            ),
            (
                { @Sendable in $0.observeNotifications(device: "D", names: ["com.example.a"], sessionTimeout: 10) },
                ["device", "notification", "observe", "--device=D", "--name=com.example.a", "--session-timeout=10"]
            ),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func operations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }

    @Test("Pasteboard transfers and sync render data policy options")
    func transfers() {
        let transfer = DeviceCtlPasteboardTransfer(
            dataPolicy: .thresholdData, dataThresholdBytes: 1024, devicePasteboard: "dp", hostPasteboard: "hp")
        let expected = ["--data-policy=threshold-data", "--data-threshold-bytes=1024", "--device-pasteboard=dp", "--host-pasteboard=hp"]
        #expect(transfer.arguments == expected)
        #expect(
            devicectl().pasteboardTransferToDevice(device: "D", options: transfer).command().arguments == [
                "device", "pasteboard", "transfer", "to", "--device=D",
            ] + expected)
        #expect(
            devicectl().pasteboardTransferFromDevice(device: "D", options: transfer).command().arguments == [
                "device", "pasteboard", "transfer", "from", "--device=D",
            ] + expected)
        let sync = DeviceCtlPasteboardSync(
            sessionTimeout: 60, devicePasteboard: "dp", hostPasteboard: "hp", dataPolicy: .allResolved,
            dataPolicyFromDevice: .allPromised, dataPolicyToDevice: .matchSource, dataThresholdBytes: 8)
        #expect(
            devicectl().pasteboardSyncWithHost(device: "D", options: sync).command().arguments == [
                "device", "pasteboard", "sync-with-host", "--device=D", "--session-timeout=60", "--device-pasteboard=dp",
                "--host-pasteboard=hp", "--data-policy=all-resolved", "--data-policy-from-device=all-promised",
                "--data-policy-to-device=match-source", "--data-threshold-bytes=8",
            ])
    }
}

@Suite("DeviceCtl profiles, pairings, and host")
struct DeviceCtlHostTests {
    @Test(
        "Every profile, pairing, list, manage, and diagnose operation emits its full argv",
        arguments: [
            (
                { @Sendable in
                    $0.installProfiles(
                        device: "D", paths: ["a.mobileprovision", "-b.mobileconfig"], type: .provisioning, replaceExisting: false)
                },
                [
                    "device", "profile", "install", "--device=D", "--type=provisioning", "--no-replace-existing", "--", "a.mobileprovision",
                    "-b.mobileconfig",
                ]
            ),
            (
                { @Sendable in $0.listProfiles(device: "D", type: .configuration, filter: DeviceCtlFilterOptions(search: "x")) },
                ["device", "profile", "list", "--device=D", "--type=configuration", "--search=x"]
            ),
            ({ @Sendable in $0.listProfiles(device: "D") }, ["device", "profile", "list", "--device=D"]),
            (
                { @Sendable in $0.removeProfiles(device: "D", identifiers: ["U1", "U2"], type: .provisioning, forceRemoval: true) },
                ["device", "profile", "remove", "--device=D", "--type=provisioning", "--force-removal", "--", "U1", "U2"]
            ),
            ({ @Sendable in $0.validateProfiles(["p.mobileprovision"]) }, ["device", "profile", "validate", "--", "p.mobileprovision"]),
            (
                { @Sendable in $0.validateProfiles(["p"], type: .configuration) },
                ["device", "profile", "validate", "--type=configuration", "--", "p"]
            ),
            ({ @Sendable in $0.listPairings(device: "D") }, ["device", "pairings", "list", "--device=D"]),
            (
                { @Sendable in $0.pairWatches(phone: "P", watches: ["W1", "W2"]) },
                ["device", "pairings", "pair", "--phone=P", "--watch=W1", "--watch=W2"]
            ),
            (
                { @Sendable in $0.setActivePairing(phone: "P", watch: "W") },
                ["device", "pairings", "set-active", "--phone=P", "--watch=W"]
            ),
            (
                { @Sendable in $0.unpairWatches(phone: "P", watches: ["W"]) },
                ["device", "pairings", "unpair", "--phone=P", "--watch=W"]
            ),
            ({ @Sendable in $0.listDevices() }, ["list", "devices"]),
            (
                { @Sendable in $0.listDevices(filter: DeviceCtlFilterOptions(search: "iPhone", sortBy: "Name")) },
                ["list", "devices", "--search=iPhone", "--sort-by=Name"]
            ),
            ({ @Sendable in $0.listAudioDevices() }, ["list", "audioDevices"]),
            ({ @Sendable in $0.listPlugins() }, ["list", "plugins"]),
            ({ @Sendable in $0.listPreferredDDI() }, ["list", "preferredDDI"]),
            ({ @Sendable in $0.listPreferredDDI(platform: "iOS") }, ["list", "preferredDDI", "--platform=iOS"]),
            ({ @Sendable in $0.manageDDIsClean() }, ["manage", "ddis", "clean"]),
            ({ @Sendable in $0.manageDDIsUpdate() }, ["manage", "ddis", "update"]),
            (
                { @Sendable in
                    $0.manageDDIsUpdate(sourceDirectories: ["/a", "/b"], clean: true, includeCoreDevice: false, includeXcode: false)
                },
                [
                    "manage", "ddis", "update", "--source-dir=/a", "--source-dir=/b", "--clean", "--no-include-coredevice",
                    "--no-include-xcode",
                ]
            ),
            ({ @Sendable in $0.registerLoggingProfile() }, ["manage", "loggingProfile", "register"]),
            ({ @Sendable in $0.pairDevice(device: "D") }, ["manage", "pair", "--device=D"]),
            (
                { @Sendable in $0.unpairDevice(device: "D", columns: DeviceCtlColumnOptions(hideHeaders: true)) },
                ["manage", "unpair", "--device=D", "--hide-headers"]
            ),
            ({ @Sendable in $0.diagnose() }, ["diagnose"]),
            (
                { @Sendable in
                    $0.diagnose(
                        devices: ["D", "-E"], finder: false, keepTempDirectory: true, archiveDestination: "/d.zip", archive: false,
                        includeHostSysdiagnose: false)
                },
                [
                    "diagnose", "--devices=D", "--devices=-E", "--no-finder", "--keep-temp-dir", "--archive-destination=/d.zip",
                    "--no-archive",
                    "--no-include-host-sysdiagnose",
                ]
            ),
        ] as [(DeviceCtlBuilder, [String])]
    )
    func operations(build: DeviceCtlBuilder, expected: [String]) {
        #expect(build(devicectl()).command().arguments == expected)
    }

    @Test("Value types expose the arguments they render")
    func valueArguments() {
        #expect(DeviceCtlColumnOptions().arguments.isEmpty)
        #expect(DeviceCtlFilterOptions().arguments.isEmpty)
        #expect(DeviceCtlAppListOptions().arguments.isEmpty)
        #expect(DeviceCtlLaunchOptions().arguments.isEmpty)
        #expect(DeviceCtlOpenURLOptions().arguments.isEmpty)
        #expect(DeviceCtlCopyOptions().arguments.isEmpty)
        #expect(DeviceCtlAppearanceSettings().arguments.isEmpty)
        #expect(DeviceCtlStatusBarOverride().arguments.isEmpty)
        #expect(DeviceCtlPasteboardTransfer().arguments.isEmpty)
        #expect(DeviceCtlPasteboardSync().arguments.isEmpty)
        #expect(DeviceCtlBiometricsAction.query.arguments.isEmpty)
        #expect(DeviceCtlSanitizer.allCases.map(\.arguments) == [["--asan-enabled"], ["--tsan-enabled"], ["--mtasan-enabled"]])
        #expect(DeviceCtlFileDomain.crashLogs.arguments == ["--domain-type=systemCrashLogs"])
        #expect(DeviceCtlAppReference.bundleID("com.example.app").arguments == ["--app-bundle-id=com.example.app"])
        #expect(DeviceCtlAppReference.path("/a.app").arguments == ["--app-path=/a.app"])
        #expect(DeviceCtlLocationRoute.Waypoint(latitude: -33.8, longitude: 151.2).argument == "-33.8,151.2")
        #expect(Set([DeviceCtlAppReference.bundleID("a"), .bundleID("a"), .path("a")]).count == 2)
    }
}
