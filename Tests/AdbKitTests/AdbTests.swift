import Foundation
import SwiftyShell
import Testing

@testable import AdbKit

@Suite("Adb")
struct AdbTests {
    private static func adb() -> Adb {
        Adb(context: ShellContext(environment: [:]), executablePath: "adb")
    }

    // MARK: - Executable

    @Test("The bare default resolves from the SDK platform-tools directory, then PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk/platform-tools/adb" }
        #expect(Adb.resolveExecutable(environment: ["ANDROID_HOME": "/sdk"], fileExists: exists) == "/sdk/platform-tools/adb")
        #expect(Adb.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: exists) == "/sdk/platform-tools/adb")
        #expect(Adb.resolveExecutable(environment: ["ANDROID_HOME": "/other"], fileExists: exists) == "adb")
        #expect(Adb.resolveExecutable(environment: [:], fileExists: exists) == "adb")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(Adb.resolveExecutable("/custom/adb", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists) == "/custom/adb")
        #expect(Adb.resolveExecutable("adb-wrapper", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists) == "adb-wrapper")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(Adb(context: context, executablePath: "/custom/adb").version().command().executableName == "/custom/adb")
        #expect(Self.adb().version().command().executableName == "adb")
    }

    // MARK: - Device targeting

    @Test("The device persists across operations, in either call order")
    func devicePersists() {
        #expect(Self.adb().device("R5CT2074MZ").devices().command().arguments == ["-s", "R5CT2074MZ", "devices"])
        #expect(Self.adb().devices().device("R5CT2074MZ").command().arguments == ["-s", "R5CT2074MZ", "devices"])
        #expect(
            Self.adb().device("emulator-5554").devices().version().command().arguments == ["-s", "emulator-5554", "version"])
    }

    @Test("Setting the device twice renders it once; nil clears it")
    func deviceIsIdempotent() {
        #expect(Self.adb().device("A").device("B").devices().command().arguments == ["-s", "B", "devices"])
        #expect(Self.adb().device("A").device("A").devices().command().arguments == ["-s", "A", "devices"])
        #expect(Self.adb().device("A").device(nil).devices().command().arguments == ["devices"])
    }

    @Test("An empty or awkward serial is passed through, never dropped")
    func awkwardSerials() {
        #expect(Self.adb().device("").devices().command().arguments == ["-s", "", "devices"])
        #expect(Self.adb().device("A").device("").devices().command().arguments == ["-s", "", "devices"])
        #expect(Self.adb().device("two words").devices().command().arguments == ["-s", "two words", "devices"])
        #expect(Self.adb().device("-dash").devices().command().arguments == ["-s", "-dash", "devices"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation and keeps the device")
    func custom() {
        #expect(Self.adb().device("S").custom(["get-state"]).command().arguments == ["-s", "S", "get-state"])
        #expect(Self.adb().devices(long: true).custom(["get-state"]).command().arguments == ["get-state"])
        #expect(Self.adb().custom([]).command().arguments.isEmpty)
        #expect(Self.adb().custom(["shell", "two words", "-x"]).command().arguments == ["shell", "two words", "-x"])
    }

    @Test("trailingArguments follow the operation, replace earlier ones, and end with the operation")
    func trailingArguments() {
        #expect(
            Self.adb().install(path: "a.apk").trailingArguments(["--instant"]).command().arguments == [
                "install", "a.apk", "--instant",
            ])
        #expect(
            Self.adb().install(path: "a.apk").trailingArguments(["-d"]).trailingArguments(["--instant"]).command().arguments == [
                "install", "a.apk", "--instant",
            ])
        #expect(Self.adb().install(path: "a.apk").trailingArguments(["-d"]).version().command().arguments == ["version"])
        #expect(Self.adb().install(path: "a.apk").trailingArguments([]).command().arguments == ["install", "a.apk"])
        #expect(
            Self.adb().device("S").trailingArguments(["-l"]).custom(["devices"]).command().arguments == ["-s", "S", "devices"])
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.startServer() }, ["start-server"]),
            ({ @Sendable in $0.killServer() }, ["kill-server"]),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.reconnect() }, ["reconnect"]),
            ({ @Sendable in $0.devices() }, ["devices"]),
            ({ @Sendable in $0.devices(long: true) }, ["devices", "-l"]),
            ({ @Sendable in $0.waitForDevice() }, ["wait-for-device"]),
            ({ @Sendable in $0.install(path: "app.apk") }, ["install", "app.apk"]),
            ({ @Sendable in $0.install(path: "app.apk", replace: true) }, ["install", "-r", "app.apk"]),
            (
                { @Sendable in $0.install(path: "my app.apk", replace: true, allowTestPackages: true, grantAllPermissions: true) },
                ["install", "-r", "-t", "-g", "my app.apk"]
            ),
            ({ @Sendable in $0.installMultiple(paths: []) }, ["install-multiple"]),
            (
                { @Sendable in $0.installMultiple(paths: ["a.apk", "b.apk"], replace: true, grantAllPermissions: true) },
                ["install-multiple", "-r", "-g", "a.apk", "b.apk"]
            ),
            (
                { @Sendable in $0.installMultiple(paths: ["a.apk"], allowTestPackages: true) },
                ["install-multiple", "-t", "a.apk"]
            ),
            ({ @Sendable in $0.uninstall(package: "com.example.app") }, ["uninstall", "com.example.app"]),
            ({ @Sendable in $0.amForceStop(package: "com.example.app") }, ["shell", "am", "force-stop", "com.example.app"]),
            ({ @Sendable in $0.getprop("sys.boot_completed") }, ["shell", "getprop", "sys.boot_completed"]),
            ({ @Sendable in $0.pmListPackages() }, ["shell", "pm", "list", "packages"]),
            ({ @Sendable in $0.pmPath(package: "com.example.app") }, ["shell", "pm", "path", "com.example.app"]),
            (
                { @Sendable in $0.pmGrantPermission(package: "com.example.app", permission: "android.permission.CAMERA") },
                ["shell", "pm", "grant", "com.example.app", "android.permission.CAMERA"]
            ),
            (
                { @Sendable in $0.pmRevokePermission(package: "com.example.app", permission: "android.permission.CAMERA") },
                ["shell", "pm", "revoke", "com.example.app", "android.permission.CAMERA"]
            ),
            ({ @Sendable in $0.pmClear(package: "com.example.app") }, ["shell", "pm", "clear", "com.example.app"]),
            (
                { @Sendable in $0.resolveActivity(package: "com.example.app") },
                ["shell", "cmd", "package", "resolve-activity", "com.example.app"]
            ),
            (
                { @Sendable in $0.resolveActivity(package: "com.example.app", brief: true) },
                ["shell", "cmd", "package", "resolve-activity", "--brief", "com.example.app"]
            ),
            (
                { @Sendable in
                    $0.resolveActivity(
                        package: "com.example.app", action: "android.intent.action.MAIN",
                        category: "android.intent.category.LAUNCHER", brief: true)
                },
                [
                    "shell", "cmd", "package", "resolve-activity", "--brief", "-a", "android.intent.action.MAIN", "-c",
                    "android.intent.category.LAUNCHER", "com.example.app",
                ]
            ),
            ({ @Sendable in $0.screencap(path: "/sdcard/screen.png") }, ["shell", "screencap", "/sdcard/screen.png"]),
            (
                { @Sendable in $0.screencap(path: "/sdcard/screen", png: true) },
                ["shell", "screencap", "-p", "/sdcard/screen"]
            ),
            ({ @Sendable in $0.execOutScreencap() }, ["exec-out", "screencap"]),
            ({ @Sendable in $0.execOutScreencap(png: true) }, ["exec-out", "screencap", "-p"]),
            ({ @Sendable in $0.screenrecord(path: "/sdcard/demo.mp4") }, ["shell", "screenrecord", "/sdcard/demo.mp4"]),
            ({ @Sendable in $0.shellPkill(process: "screenrecord") }, ["shell", "pkill", "screenrecord"]),
            (
                { @Sendable in $0.shellPkill(signal: .interrupt, process: "screenrecord") },
                ["shell", "pkill", "-INT", "screenrecord"]
            ),
            (
                { @Sendable in $0.shellPkill(signal: AdbSignal("9"), process: "screenrecord") },
                ["shell", "pkill", "-9", "screenrecord"]
            ),
            ({ @Sendable in $0.inputKeyevent(.home) }, ["shell", "input", "keyevent", "KEYCODE_HOME"]),
            ({ @Sendable in $0.inputKeyevent(AdbKeycode(code: 3)) }, ["shell", "input", "keyevent", "3"]),
            ({ @Sendable in $0.inputKeyevent(AdbKeycode("KEYCODE_CAMERA")) }, ["shell", "input", "keyevent", "KEYCODE_CAMERA"]),
            ({ @Sendable in $0.inputTap(x: 10, y: 20) }, ["shell", "input", "tap", "10", "20"]),
            ({ @Sendable in $0.inputText("hello%sworld") }, ["shell", "input", "text", "hello%sworld"]),
            (
                { @Sendable in $0.inputSwipe(fromX: 1, fromY: 2, toX: 3, toY: 4, durationMilliseconds: 300) },
                ["shell", "input", "swipe", "1", "2", "3", "4", "300"]
            ),
            ({ @Sendable in $0.inputSwipe(fromX: 1, fromY: 2, toX: 3, toY: 4) }, ["shell", "input", "swipe", "1", "2", "3", "4"]),
            ({ @Sendable in $0.cmdUimodeNight(.yes) }, ["shell", "cmd", "uimode", "night", "yes"]),
            ({ @Sendable in $0.cmdUimodeNight(.auto) }, ["shell", "cmd", "uimode", "night", "auto"]),
            ({ @Sendable in $0.cmdUimodeNight(.customBedtime) }, ["shell", "cmd", "uimode", "night", "custom_bedtime"]),
            ({ @Sendable in $0.listForwards() }, ["forward", "--list"]),
            ({ @Sendable in $0.forwardTCP(localPort: 8080, remotePort: 3000) }, ["forward", "tcp:8080", "tcp:3000"]),
            ({ @Sendable in $0.removeForwardTCP(localPort: 8080) }, ["forward", "--remove", "tcp:8080"]),
            ({ @Sendable in $0.reverseTCP(remotePort: 8081, localPort: 8082) }, ["reverse", "tcp:8081", "tcp:8082"]),
            ({ @Sendable in $0.removeReverse(remotePort: 8081) }, ["reverse", "--remove", "tcp:8081"]),
            ({ @Sendable in $0.push(local: "./file.txt", remote: "/sdcard/file.txt") }, ["push", "./file.txt", "/sdcard/file.txt"]),
            ({ @Sendable in $0.pull(remote: "/sdcard/file.txt", local: "./file.txt") }, ["pull", "/sdcard/file.txt", "./file.txt"]),
            ({ @Sendable in $0.removeFile(path: "/sdcard/a.png") }, ["shell", "rm", "/sdcard/a.png"]),
            ({ @Sendable in $0.removeFile(path: "/sdcard/a.png", force: true) }, ["shell", "rm", "-f", "/sdcard/a.png"]),
            ({ @Sendable in $0.shell("getprop | head") }, ["shell", "getprop | head"]),
            ({ @Sendable in $0.emuKill() }, ["emu", "kill"]),
            ({ @Sendable in $0.emuAVDName() }, ["emu", "avd", "name"]),
            (
                { @Sendable in $0.emuGeoFix(longitude: -122.084, latitude: 37.422) },
                ["emu", "geo", "fix", "-122.084", "37.422"]
            ),
            ({ @Sendable in $0.logcat() }, ["logcat"]),
            ({ @Sendable in $0.logcat(filters: ["*:E"]) }, ["logcat", "*:E"]),
            ({ @Sendable in $0.logcat(clear: true) }, ["logcat", "-c"]),
            ({ @Sendable in $0.logcat(dump: true, filters: ["*:E"]) }, ["logcat", "-d", "*:E"]),
            (
                { @Sendable in $0.amInstrument(runner: "com.example.app.test/androidx.test.runner.AndroidJUnitRunner") },
                ["shell", "am", "instrument", "com.example.app.test/androidx.test.runner.AndroidJUnitRunner"]
            ),
            (
                { @Sendable in
                    $0.amInstrument(
                        runner: "com.example.app.test/androidx.test.runner.AndroidJUnitRunner", wait: true, raw: true,
                        arguments: ["class": "A", "annotation": "B"])
                },
                [
                    "shell", "am", "instrument", "-w", "-r", "-e", "annotation", "B", "-e", "class", "A",
                    "com.example.app.test/androidx.test.runner.AndroidJUnitRunner",
                ]
            ),
        ] as [(@Sendable (Adb) -> Adb, [String])]
    )
    func operations(build: @Sendable (Adb) -> Adb, expected: [String]) {
        let command = build(Self.adb()).command()
        #expect(command.executableName == "adb")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one's arguments")
    func operationsReplace() {
        #expect(
            Self.adb().install(path: "a.apk", replace: true).uninstall(package: "com.example.app").command().arguments == [
                "uninstall", "com.example.app",
            ])
        #expect(Self.adb().shell("ls").devices().command().arguments == ["devices"])
    }

    @Test("Small coordinates render as plain decimals")
    func geoFixFixedNotation() {
        #expect(
            Self.adb().emuGeoFix(longitude: 0.00001, latitude: -0.00002).command().arguments == [
                "emu", "geo", "fix", "0.00001", "-0.00002",
            ])
    }

    @Test("Typed shell operations quote whitespace and shell punctuation for the device shell")
    func typedShellQuoting() {
        let adb = Self.adb()
        #expect(
            adb.amStartActivity(.view(url: "https://example.test/?sort=title&size=2")).command().arguments == [
                "shell", "am", "start", "-a", "android.intent.action.VIEW", "-d", "'https://example.test/?sort=title&size=2'",
            ])
        #expect(
            adb.screencap(path: "/sdcard/Today's screenshots/example.png").command().arguments == [
                "shell", "screencap", "'/sdcard/Today'\\''s screenshots/example.png'",
            ])
        #expect(
            adb.amInstrument(runner: "com.example.app/.Runner", arguments: ["label": "two words"]).command().arguments == [
                "shell", "am", "instrument", "-e", "label", "'two words'", "com.example.app/.Runner",
            ])
        #expect(adb.inputText("two words").command().arguments == ["shell", "input", "text", "'two words'"])
        #expect(adb.inputText("").command().arguments == ["shell", "input", "text", "''"])
        #expect(adb.inputText("-n").command().arguments == ["shell", "input", "text", "-n"])
    }

    // MARK: - Activity manager

    @Test("am start renders start options, then the intent")
    func amStartActivity() {
        let intent = AdbIntent(
            component: "com.example.app/.Main",
            flags: [.clearTop],
            extras: [.string("a", "1"), .bool("b", true), .int("c", 2), .long("d", 3), .float("e", 1.5), .string("a", "2")]
        )
        #expect(
            Self.adb().device("emulator-5554").amStartActivity(intent, wait: true, forceStop: true, user: "0").command().arguments
                == [
                    "-s", "emulator-5554", "shell", "am", "start", "-W", "-S", "--user", "0", "--activity-clear-top",
                    "-n", "com.example.app/.Main", "--es", "a", "1", "--ez", "b", "true", "--ei", "c", "2", "--el", "d", "3",
                    "--ef", "e", "1.5", "--es", "a", "2",
                ])
        #expect(
            Self.adb().amStartActivity(AdbIntent(component: "com.example.app/.Main")).command().arguments == [
                "shell", "am", "start", "-n", "com.example.app/.Main",
            ])
        #expect(Self.adb().amStartActivity(AdbIntent()).command().arguments == ["shell", "am", "start"])
        #expect(
            Self.adb().amStartActivity(.view(url: "https://example.com"), user: "current").command().arguments == [
                "shell", "am", "start", "--user", "current", "-a", "android.intent.action.VIEW", "-d", "https://example.com",
            ])
    }
}

@Suite("Adb intents and values")
struct AdbIntentTests {
    @Test("An intent renders action, data, type, categories, flags, component, then extras")
    func intentOrder() {
        let intent = AdbIntent(
            component: "com.example.app/.Main",
            action: "android.intent.action.SEND",
            data: "content://example/1",
            mimeType: "text/plain",
            categories: ["android.intent.category.DEFAULT", "android.intent.category.BROWSABLE"],
            flags: [.clearTask, .noAnimation, .raw(268_435_456)],
            extras: [.string("title", "two words")]
        )
        #expect(
            intent.arguments == [
                "-a", "android.intent.action.SEND", "-d", "content://example/1", "-t", "text/plain",
                "-c", "android.intent.category.DEFAULT", "-c", "android.intent.category.BROWSABLE",
                "--activity-clear-task", "--activity-no-animation", "-f", "268435456",
                "-n", "com.example.app/.Main", "--es", "title", "two words",
            ])
    }

    @Test("An empty intent renders nothing and a view intent carries the URL")
    func intentFactories() {
        #expect(AdbIntent().arguments.isEmpty)
        #expect(AdbIntent.view(url: "example://item/1").arguments == ["-a", "android.intent.action.VIEW", "-d", "example://item/1"])
        #expect(AdbIntent.view(url: "a") == AdbIntent(action: "android.intent.action.VIEW", data: "a"))
        #expect(Set([AdbIntent(), AdbIntent(), AdbIntent(component: "a/.B")]).count == 2)
    }

    @Test(
        "Intent flags render the documented am flags",
        arguments: [
            (AdbIntentFlag.broughtToFront, ["--activity-brought-to-front"]),
            (.clearTop, ["--activity-clear-top"]),
            (.clearTask, ["--activity-clear-task"]),
            (.clearWhenTaskReset, ["--activity-clear-when-task-reset"]),
            (.excludeFromRecents, ["--activity-exclude-from-recents"]),
            (.launchedFromHistory, ["--activity-launched-from-history"]),
            (.multipleTask, ["--activity-multiple-task"]),
            (.noAnimation, ["--activity-no-animation"]),
            (.noHistory, ["--activity-no-history"]),
            (.noUserAction, ["--activity-no-user-action"]),
            (.previousIsTop, ["--activity-previous-is-top"]),
            (.reorderToFront, ["--activity-reorder-to-front"]),
            (.resetTaskIfNeeded, ["--activity-reset-task-if-needed"]),
            (.singleTop, ["--activity-single-top"]),
            (.taskOnHome, ["--activity-task-on-home"]),
            (.matchExternal, ["--activity-match-external"]),
            (.grantReadURIPermission, ["--grant-read-uri-permission"]),
            (.grantWriteURIPermission, ["--grant-write-uri-permission"]),
            (.grantPersistableURIPermission, ["--grant-persistable-uri-permission"]),
            (.grantPrefixURIPermission, ["--grant-prefix-uri-permission"]),
            (.includeStoppedPackages, ["--include-stopped-packages"]),
            (.excludeStoppedPackages, ["--exclude-stopped-packages"]),
            (.raw(4), ["-f", "4"]),
            (AdbIntentFlag("--receiver-foreground"), ["--receiver-foreground"]),
            (AdbIntentFlag("-f", "0x10000000"), ["-f", "0x10000000"]),
        ] as [(AdbIntentFlag, [String])]
    )
    func intentFlags(flag: AdbIntentFlag, expected: [String]) {
        #expect(flag.arguments == expected)
    }

    @Test(
        "Extras render their typed option",
        arguments: [
            (AdbIntentExtra.string("k", "v"), ["--es", "k", "v"]),
            (.string("k", ""), ["--es", "k", ""]),
            (.bool("k", true), ["--ez", "k", "true"]),
            (.bool("k", false), ["--ez", "k", "false"]),
            (.int("k", -1), ["--ei", "k", "-1"]),
            (.long("k", 9_000_000_000), ["--el", "k", "9000000000"]),
            (.float("k", 1.5), ["--ef", "k", "1.5"]),
            (.float("k", 0.00001), ["--ef", "k", "0.00001"]),
            (.null("k"), ["--esn", "k"]),
            (.double("k", 0.00002), ["--ed", "k", "0.00002"]),
            (.uri("k", "content://example/1"), ["--eu", "k", "content://example/1"]),
            (.componentName("k", "com.example.app/.Main"), ["--ecn", "k", "com.example.app/.Main"]),
        ] as [(AdbIntentExtra, [String])]
    )
    func extras(extra: AdbIntentExtra, expected: [String]) {
        #expect(extra.arguments == expected)
    }

    @Test("Signals carry the name pkill takes")
    func signals() {
        #expect(AdbSignal.hangup.rawValue == "HUP")
        #expect(AdbSignal.interrupt.rawValue == "INT")
        #expect(AdbSignal.quit.rawValue == "QUIT")
        #expect(AdbSignal.kill.rawValue == "KILL")
        #expect(AdbSignal.terminate.rawValue == "TERM")
        #expect(AdbSignal.user1.rawValue == "USR1")
        #expect(AdbSignal.user2.rawValue == "USR2")
        #expect(AdbSignal.stop.rawValue == "STOP")
        #expect(AdbSignal.continue.rawValue == "CONT")
        #expect(AdbSignal("WINCH") == AdbSignal("WINCH"))
        #expect(AdbSignal("WINCH") != .interrupt)
    }

    @Test(
        "Keycodes carry Android's KEYCODE names",
        arguments: [
            (AdbKeycode.home, "KEYCODE_HOME"),
            (.back, "KEYCODE_BACK"),
            (.menu, "KEYCODE_MENU"),
            (.enter, "KEYCODE_ENTER"),
            (.power, "KEYCODE_POWER"),
            (.volumeUp, "KEYCODE_VOLUME_UP"),
            (.volumeDown, "KEYCODE_VOLUME_DOWN"),
            (.appSwitch, "KEYCODE_APP_SWITCH"),
            (.delete, "KEYCODE_DEL"),
            (.tab, "KEYCODE_TAB"),
            (.escape, "KEYCODE_ESCAPE"),
            (.dpadUp, "KEYCODE_DPAD_UP"),
            (.dpadDown, "KEYCODE_DPAD_DOWN"),
            (.dpadLeft, "KEYCODE_DPAD_LEFT"),
            (.dpadRight, "KEYCODE_DPAD_RIGHT"),
            (.dpadCenter, "KEYCODE_DPAD_CENTER"),
            (.wakeup, "KEYCODE_WAKEUP"),
            (.sleep, "KEYCODE_SLEEP"),
            (AdbKeycode("KEYCODE_SEARCH"), "KEYCODE_SEARCH"),
            (AdbKeycode(code: 66), "66"),
        ] as [(AdbKeycode, String)]
    )
    func keycodes(keycode: AdbKeycode, expected: String) {
        #expect(keycode.rawValue == expected)
    }

    @Test("UimodeNight lists every value the tool takes")
    func uimodeNight() {
        #expect(
            Adb.UimodeNight.allCases.map(\.rawValue) == ["yes", "no", "auto", "custom_schedule", "custom_bedtime"])
    }
}
