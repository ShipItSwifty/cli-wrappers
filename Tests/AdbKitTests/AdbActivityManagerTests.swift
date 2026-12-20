import Foundation
import SwiftyShell
import Testing

@testable import AdbKit

@Suite("Adb activity manager")
struct AdbActivityManagerTests {
    private static func adb() -> Adb {
        Adb(context: ShellContext(environment: [:]), executablePath: "adb")
    }

    private static let main = AdbIntent(component: "com.example.app/.Main")

    @Test(
        "Every am operation emits its full argv",
        arguments: [
            (
                { @Sendable in $0.amStartActivity(main, inVsync: true) },
                ["shell", "am", "start-in-vsync", "-n", "com.example.app/.Main"]
            ),
            (
                { @Sendable in
                    $0.amStartActivity(
                        main, wait: true, user: "10",
                        options: [.debug, .suspend, .display(2), .repeatCount(3), .startProfiler("/data/local/tmp/p.trace")])
                },
                [
                    "shell", "am", "start", "-W", "--user", "10", "-D", "--suspend", "--display", "2", "-R", "3",
                    "--start-profiler", "/data/local/tmp/p.trace", "-n", "com.example.app/.Main",
                ]
            ),
            ({ @Sendable in $0.amIntentToURI(main) }, ["shell", "am", "to-uri", "-n", "com.example.app/.Main"]),
            (
                { @Sendable in $0.amIntentToURI(.view(url: "example://item/1"), format: .intent) },
                ["shell", "am", "to-intent-uri", "-a", "android.intent.action.VIEW", "-d", "example://item/1"]
            ),
            ({ @Sendable in $0.amIntentToURI(main, format: .androidApp) }, ["shell", "am", "to-app-uri", "-n", "com.example.app/.Main"]),
            (
                { @Sendable in $0.amStartService(AdbIntent(component: "com.example.app/.Sync")) },
                ["shell", "am", "start-service", "-n", "com.example.app/.Sync"]
            ),
            (
                { @Sendable in $0.amStartService(AdbIntent(component: "com.example.app/.Sync"), foreground: true, user: "current") },
                ["shell", "am", "start-foreground-service", "--user", "current", "-n", "com.example.app/.Sync"]
            ),
            (
                { @Sendable in $0.amStopService(AdbIntent(component: "com.example.app/.Sync"), user: "0") },
                ["shell", "am", "stop-service", "--user", "0", "-n", "com.example.app/.Sync"]
            ),
            (
                { @Sendable in $0.amBroadcast(AdbIntent(action: "com.example.app.REFRESH")) },
                ["shell", "am", "broadcast", "-a", "com.example.app.REFRESH"]
            ),
            (
                { @Sendable in
                    $0.amBroadcast(
                        AdbIntent(action: "com.example.app.REFRESH", flags: [.receiverForeground], package: "com.example.app"),
                        user: "all", receiverPermission: "com.example.app.PERMISSION", allowBackgroundActivityStarts: true,
                        async: true)
                },
                [
                    "shell", "am", "broadcast", "--user", "all", "--receiver-permission", "com.example.app.PERMISSION",
                    "--allow-background-activity-starts", "--async", "-a", "com.example.app.REFRESH", "--receiver-foreground",
                    "-p", "com.example.app",
                ]
            ),
            (
                { @Sendable in
                    $0.amStartService(
                        AdbIntent(action: "com.example.app.SYNC", extras: [.bool("full", true)], package: "com.example.app"))
                },
                ["shell", "am", "start-service", "-a", "com.example.app.SYNC", "-p", "com.example.app", "--ez", "full", "true"]
            ),
            (
                { @Sendable in $0.amStartActivity(.launcher(package: "com.example.app")) },
                [
                    "shell", "am", "start", "-a", "android.intent.action.MAIN", "-c", "android.intent.category.LAUNCHER", "-p",
                    "com.example.app",
                ]
            ),
            (
                { @Sendable in
                    $0.amInstrument(
                        runner: "com.example.app.test/androidx.test.runner.AndroidJUnitRunner", wait: true, user: "0",
                        arguments: ["class": "com.example.app.ExampleTest"],
                        options: [.noWindowAnimation, .noHiddenAPIChecks, .protobufFile("/sdcard/out.pb")])
                },
                [
                    "shell", "am", "instrument", "-w", "--user", "0", "-e", "class", "com.example.app.ExampleTest",
                    "--no-window-animation", "--no-hidden-api-checks", "-f", "/sdcard/out.pb",
                    "com.example.app.test/androidx.test.runner.AndroidJUnitRunner",
                ]
            ),
            ({ @Sendable in $0.amForceStop(package: "com.example.app") }, ["shell", "am", "force-stop", "com.example.app"]),
            (
                { @Sendable in $0.amForceStop(package: "com.example.app", user: "all") },
                ["shell", "am", "force-stop", "--user", "all", "com.example.app"]
            ),
            ({ @Sendable in $0.amStopApp(package: "com.example.app") }, ["shell", "am", "stop-app", "com.example.app"]),
            (
                { @Sendable in $0.amStopApp(package: "com.example.app", user: "current") },
                ["shell", "am", "stop-app", "--user", "current", "com.example.app"]
            ),
            ({ @Sendable in $0.amKill(package: "com.example.app") }, ["shell", "am", "kill", "com.example.app"]),
            ({ @Sendable in $0.amKill(package: "com.example.app", user: "0") }, ["shell", "am", "kill", "--user", "0", "com.example.app"]),
            ({ @Sendable in $0.amKillAll() }, ["shell", "am", "kill-all"]),
            ({ @Sendable in $0.amCrash(process: "com.example.app") }, ["shell", "am", "crash", "com.example.app"]),
            ({ @Sendable in $0.amCrash(process: "1234", user: "0") }, ["shell", "am", "crash", "--user", "0", "1234"]),
            (
                { @Sendable in $0.amPackageImportance(package: "com.example.app") },
                ["shell", "am", "package-importance", "com.example.app"]
            ),
            (
                { @Sendable in $0.amSendTrimMemory(process: "com.example.app", level: .runningLow) },
                ["shell", "am", "send-trim-memory", "com.example.app", "RUNNING_LOW"]
            ),
            (
                { @Sendable in $0.amSendTrimMemory(process: "1234", level: AdbTrimMemoryLevel(code: 80), user: "0") },
                ["shell", "am", "send-trim-memory", "--user", "0", "1234", "80"]
            ),
            ({ @Sendable in $0.amSetDebugApp(package: "com.example.app") }, ["shell", "am", "set-debug-app", "com.example.app"]),
            (
                { @Sendable in $0.amSetDebugApp(package: "com.example.app", waitForDebugger: true, persistent: true) },
                ["shell", "am", "set-debug-app", "-w", "--persistent", "com.example.app"]
            ),
            ({ @Sendable in $0.amClearDebugApp() }, ["shell", "am", "clear-debug-app"]),
            (
                { @Sendable in $0.amDumpHeap(process: "com.example.app", path: "/data/local/tmp/app.hprof") },
                ["shell", "am", "dumpheap", "com.example.app", "/data/local/tmp/app.hprof"]
            ),
            (
                { @Sendable in
                    $0.amDumpHeap(
                        process: "1234", path: "/data/local/tmp/app.hprof", native: true, forceGC: true, bitmapFormat: .webp,
                        user: "current")
                },
                ["shell", "am", "dumpheap", "--user", "current", "-n", "-g", "-b", "webp", "1234", "/data/local/tmp/app.hprof"]
            ),
            (
                { @Sendable in $0.amProfileStart(process: "com.example.app", path: "/data/local/tmp/app.trace") },
                ["shell", "am", "profile", "start", "com.example.app", "/data/local/tmp/app.trace"]
            ),
            (
                { @Sendable in
                    $0.amProfileStart(
                        process: "com.example.app", path: "/data/local/tmp/app.trace", user: "0", clockType: .threadCPU,
                        outputVersion: 2, samplingInterval: 1000, streaming: true)
                },
                [
                    "shell", "am", "profile", "start", "--user", "0", "--clock-type", "thread-cpu", "--profiler-output-version", "2",
                    "--sampling", "1000", "--streaming", "com.example.app", "/data/local/tmp/app.trace",
                ]
            ),
            ({ @Sendable in $0.amProfileStop(process: "com.example.app") }, ["shell", "am", "profile", "stop", "com.example.app"]),
            (
                { @Sendable in $0.amProfileStop(process: "com.example.app", user: "0") },
                ["shell", "am", "profile", "stop", "--user", "0", "com.example.app"]
            ),
            ({ @Sendable in $0.amGetConfig() }, ["shell", "am", "get-config"]),
            (
                { @Sendable in $0.amGetConfig(days: 3, deviceConfiguration: true, proto: true, display: 1) },
                ["shell", "am", "get-config", "--days", "3", "--device", "--proto", "--display", "1"]
            ),
            (
                { @Sendable in $0.amSetInactive(package: "com.example.app", inactive: true) },
                ["shell", "am", "set-inactive", "com.example.app", "true"]
            ),
            (
                { @Sendable in $0.amSetInactive(package: "com.example.app", inactive: false, user: "0") },
                ["shell", "am", "set-inactive", "--user", "0", "com.example.app", "false"]
            ),
            ({ @Sendable in $0.amGetInactive(package: "com.example.app") }, ["shell", "am", "get-inactive", "com.example.app"]),
            (
                { @Sendable in $0.amSetStandbyBucket(package: "com.example.app", bucket: .workingSet) },
                ["shell", "am", "set-standby-bucket", "com.example.app", "working_set"]
            ),
            (
                { @Sendable in $0.amGetStandbyBucket(package: "com.example.app", user: "0") },
                ["shell", "am", "get-standby-bucket", "--user", "0", "com.example.app"]
            ),
            ({ @Sendable in $0.amMakeUIDIdle(package: "com.example.app") }, ["shell", "am", "make-uid-idle", "com.example.app"]),
            (
                { @Sendable in $0.amSetBackgroundRestrictionLevel(package: "com.example.app", level: .restrictedBucket, user: "0") },
                ["shell", "am", "set-bg-restriction-level", "--user", "0", "com.example.app", "restricted_bucket"]
            ),
            (
                { @Sendable in $0.amGetBackgroundRestrictionLevel(package: "com.example.app") },
                ["shell", "am", "get-bg-restriction-level", "com.example.app"]
            ),
            (
                { @Sendable in $0.amCompatEnable(change: "DOWNSCALED", package: "com.example.app") },
                ["shell", "am", "compat", "enable", "DOWNSCALED", "com.example.app"]
            ),
            (
                { @Sendable in $0.amCompatDisable(change: "135634846", package: "com.example.app", noKill: true) },
                ["shell", "am", "compat", "disable", "--no-kill", "135634846", "com.example.app"]
            ),
            (
                { @Sendable in $0.amCompatReset(change: "DOWNSCALED", package: "com.example.app") },
                ["shell", "am", "compat", "reset", "DOWNSCALED", "com.example.app"]
            ),
            (
                { @Sendable in $0.amCompatEnableAll(targetSDK: 35, package: "com.example.app") },
                ["shell", "am", "compat", "enable-all", "35", "com.example.app"]
            ),
            (
                { @Sendable in $0.amCompatDisableAll(targetSDK: 35, package: "com.example.app") },
                ["shell", "am", "compat", "disable-all", "35", "com.example.app"]
            ),
            (
                { @Sendable in $0.amCompatResetAll(package: "com.example.app", noKill: true) },
                ["shell", "am", "compat", "reset-all", "--no-kill", "com.example.app"]
            ),
            ({ @Sendable in $0.amGetCurrentUser() }, ["shell", "am", "get-current-user"]),
            ({ @Sendable in $0.amSwitchUser(10) }, ["shell", "am", "switch-user", "10"]),
            ({ @Sendable in $0.amStartUser(10) }, ["shell", "am", "start-user", "10"]),
            ({ @Sendable in $0.amStartUser(10, wait: true, display: 2) }, ["shell", "am", "start-user", "-w", "--display", "2", "10"]),
            ({ @Sendable in $0.amStopUser(10) }, ["shell", "am", "stop-user", "10"]),
            ({ @Sendable in $0.amStopUser(10, wait: true, force: true) }, ["shell", "am", "stop-user", "-w", "-f", "10"]),
        ] as [(@Sendable (Adb) -> Adb, [String])]
    )
    func operations(build: @Sendable (Adb) -> Adb, expected: [String]) {
        let command = build(Self.adb()).command()
        #expect(command.executableName == "adb")
        #expect(command.arguments == expected)
    }

    @Test("am operations keep the device and quote values for the device shell")
    func deviceAndQuoting() {
        #expect(
            Self.adb().device("S").amBroadcast(AdbIntent(action: "a", extras: [.string("title", "two words")])).command().arguments
                == ["-s", "S", "shell", "am", "broadcast", "-a", "a", "--es", "title", "'two words'"])
        #expect(
            Self.adb().amDumpHeap(process: "com.example.app", path: "/sdcard/my heap.hprof").command().arguments == [
                "shell", "am", "dumpheap", "com.example.app", "'/sdcard/my heap.hprof'",
            ])
    }

    @Test(
        "Activity start options render their documented flags",
        arguments: [
            (AdbActivityStartOption.debug, ["-D"]),
            (.suspend, ["--suspend"]),
            (.nativeDebug, ["-N"]),
            (.startProfiler("/sdcard/p"), ["--start-profiler", "/sdcard/p"]),
            (.profileUntilIdle("/sdcard/p"), ["-P", "/sdcard/p"]),
            (.sampling(100), ["--sampling", "100"]),
            (.clockType(.wall), ["--clock-type", "wall"]),
            (.streaming, ["--streaming"]),
            (.profilerOutputVersion(2), ["--profiler-output-version", "2"]),
            (.attachAgent("/data/local/tmp/agent.so"), ["--attach-agent", "/data/local/tmp/agent.so"]),
            (.attachAgentBind("/data/local/tmp/agent.so"), ["--attach-agent-bind", "/data/local/tmp/agent.so"]),
            (.repeatCount(5), ["-R", "5"]),
            (.trackAllocation, ["--track-allocation"]),
            (.windowingMode(5), ["--windowingMode", "5"]),
            (.activityType(1), ["--activityType", "1"]),
            (.display(0), ["--display", "0"]),
            (.splashscreenIcon, ["--splashscreen-icon"]),
            (AdbActivityStartOption("--task", "12"), ["--task", "12"]),
        ] as [(AdbActivityStartOption, [String])]
    )
    func startOptions(option: AdbActivityStartOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Instrument options render their documented flags",
        arguments: [
            (AdbInstrumentOption.profilingFile("/sdcard/p"), ["-p", "/sdcard/p"]),
            (.protobuf, ["-m"]),
            (.protobufFile("/sdcard/out.pb"), ["-f", "/sdcard/out.pb"]),
            (.noHiddenAPIChecks, ["--no-hidden-api-checks"]),
            (.noTestAPIAccess, ["--no-test-api-access"]),
            (.noIsolatedStorage, ["--no-isolated-storage"]),
            (.noWindowAnimation, ["--no-window-animation"]),
            (.abi("arm64-v8a"), ["--abi", "arm64-v8a"]),
            (AdbInstrumentOption("--no-logcat"), ["--no-logcat"]),
        ] as [(AdbInstrumentOption, [String])]
    )
    func instrumentOptions(option: AdbInstrumentOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Activity manager value sets carry am's spellings")
    func valueSets() {
        #expect(AdbProfilerClockType.allCases.map(\.rawValue) == ["wall", "thread-cpu", "dual"])
        #expect(AdbHeapBitmapFormat.allCases.map(\.rawValue) == ["png", "jpg", "webp"])
        #expect(AdbIntentURIFormat.allCases.map(\.rawValue) == ["to-uri", "to-intent-uri", "to-app-uri"])
        #expect(AdbStandbyBucket.allCases.map(\.rawValue) == ["active", "working_set", "frequent", "rare", "restricted"])
        #expect(
            AdbBackgroundRestrictionLevel.allCases.map(\.rawValue) == [
                "unrestricted", "exempted", "adaptive_bucket", "restricted_bucket", "background_restricted", "hibernation",
            ])
        let levels: [AdbTrimMemoryLevel] = [
            .hidden, .runningModerate, .background, .runningLow, .moderate, .runningCritical, .complete,
        ]
        #expect(
            levels.map(\.rawValue) == [
                "HIDDEN", "RUNNING_MODERATE", "BACKGROUND", "RUNNING_LOW", "MODERATE", "RUNNING_CRITICAL", "COMPLETE",
            ])
    }

    @Test("Intents render the identifier after the type and the package as -p, never as a trailing argument")
    func intentIdentifierAndPackage() {
        let intent = AdbIntent(
            component: "com.example.app/.Main", action: "a", mimeType: "text/plain", identifier: "id-1",
            categories: ["c"], extras: [.int("n", 1)], package: "com.example.app")
        #expect(
            intent.arguments == [
                "-a", "a", "-t", "text/plain", "-i", "id-1", "-c", "c", "-n", "com.example.app/.Main", "-p", "com.example.app",
                "--ei", "n", "1",
            ])
        #expect(AdbIntent(package: "com.example.app").arguments == ["-p", "com.example.app"])
        #expect(AdbIntent().arguments.isEmpty)
    }

    @Test("String array extras reach am escaped once for am and quoted once for the device shell")
    func stringArrayExtraFullArgv() {
        let intent = AdbIntent(
            component: "com.example.app/.Main", extras: [.stringArray("tags", ["a", "b,c d"]), .stringList("names", ["x", ""])])
        #expect(
            Self.adb().amStartActivity(intent).command().arguments == [
                "shell", "am", "start", "-n", "com.example.app/.Main", "--esa", "tags", "'a,b\\,c d'", "--esal", "names", "x,",
            ])
    }

    @Test(
        "Non-finite float and double extras render as Java reads them",
        arguments: [
            (AdbIntentExtra.float("k", .nan), ["--ef", "k", "NaN"]),
            (.double("k", .infinity), ["--ed", "k", "Infinity"]),
            (.double("k", -.infinity), ["--ed", "k", "-Infinity"]),
            (.floatArray("k", [1, .infinity, -.infinity, .nan]), ["--efa", "k", "1.0,Infinity,-Infinity,NaN"]),
            (.doubleList("k", [0.00001]), ["--edal", "k", "0.00001"]),
        ] as [(AdbIntentExtra, [String])]
    )
    func nonFiniteExtras(extra: AdbIntentExtra, expected: [String]) {
        #expect(extra.arguments == expected)
    }

    @Test(
        "Array and list extras join their values with commas",
        arguments: [
            (AdbIntentExtra.intArray("k", [1, -2]), ["--eia", "k", "1,-2"]),
            (.intList("k", [3]), ["--eial", "k", "3"]),
            (.longArray("k", [9_000_000_000]), ["--ela", "k", "9000000000"]),
            (.longList("k", []), ["--elal", "k", ""]),
            (.floatArray("k", [1.5, 0.00001]), ["--efa", "k", "1.5,0.00001"]),
            (.floatList("k", [2]), ["--efal", "k", "2.0"]),
            (.doubleArray("k", [0.25]), ["--eda", "k", "0.25"]),
            (.doubleList("k", [-1, 1]), ["--edal", "k", "-1.0,1.0"]),
            (.stringArray("k", ["a", "b,c"]), ["--esa", "k", "a,b\\,c"]),
            (.stringList("k", ["two words"]), ["--esal", "k", "two words"]),
        ] as [(AdbIntentExtra, [String])]
    )
    func arrayExtras(extra: AdbIntentExtra, expected: [String]) {
        #expect(extra.arguments == expected)
    }

    @Test(
        "Receiver and resolution intent flags render their am flags",
        arguments: [
            (AdbIntentFlag.debugLogResolution, "--debug-log-resolution"),
            (.receiverRegisteredOnly, "--receiver-registered-only"),
            (.receiverReplacePending, "--receiver-replace-pending"),
            (.receiverForeground, "--receiver-foreground"),
            (.receiverNoAbort, "--receiver-no-abort"),
            (.receiverIncludeBackground, "--receiver-include-background"),
        ] as [(AdbIntentFlag, String)]
    )
    func receiverFlags(flag: AdbIntentFlag, expected: String) {
        #expect(flag.arguments == [expected])
    }
}
