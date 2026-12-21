import Foundation
import SwiftyShell
import Testing

@testable import AdbKit

@Suite("Adb device shell tools")
struct AdbDeviceShellTests {
    private static func adb() -> Adb {
        Adb(context: ShellContext(environment: [:]), executablePath: "adb")
    }

    @Test(
        "Every device shell operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.getprop() }, ["shell", "getprop"]),
            ({ @Sendable in $0.getprop("sys.boot_completed") }, ["shell", "getprop", "--", "sys.boot_completed"]),
            ({ @Sendable in $0.getprop("persist.example", defaultValue: "-1") }, ["shell", "getprop", "--", "persist.example", "-1"]),
            (
                { @Sendable in $0.getprop("persist.example", defaultValue: "0", detail: .types) },
                ["shell", "getprop", "-T", "--", "persist.example", "0"]
            ),
            ({ @Sendable in $0.getprop(defaultValue: "ignored", detail: .contexts) }, ["shell", "getprop", "-Z"]),
            ({ @Sendable in $0.setprop("debug.example", value: "1") }, ["shell", "setprop", "debug.example", "1"]),
            (
                { @Sendable in $0.settingsGet(.global, key: "animator_duration_scale") },
                ["shell", "settings", "get", "global", "animator_duration_scale"]
            ),
            (
                { @Sendable in $0.settingsGet(.secure, key: "android_id", user: "current") },
                ["shell", "settings", "get", "--user", "current", "secure", "android_id"]
            ),
            (
                { @Sendable in $0.settingsPut(.global, key: "window_animation_scale", value: "0") },
                ["shell", "settings", "put", "global", "window_animation_scale", "0"]
            ),
            (
                { @Sendable in $0.settingsPut(.secure, key: "k", value: "v", tag: "t", makeDefault: true, user: "0") },
                ["shell", "settings", "put", "--user", "0", "secure", "k", "v", "t", "default"]
            ),
            (
                { @Sendable in $0.settingsPut(.global, key: "k", value: "v", makeDefault: true) },
                ["shell", "settings", "put", "global", "k", "v", "default"]
            ),
            ({ @Sendable in $0.settingsDelete(.system, key: "k") }, ["shell", "settings", "delete", "system", "k"]),
            (
                { @Sendable in $0.settingsReset(.global, target: .untrustedDefaults) },
                ["shell", "settings", "reset", "global", "untrusted_defaults"]
            ),
            (
                { @Sendable in $0.settingsReset(.secure, target: .package("com.example.app"), user: "0") },
                ["shell", "settings", "reset", "--user", "0", "secure", "com.example.app"]
            ),
            ({ @Sendable in $0.settingsList(.system) }, ["shell", "settings", "list", "system"]),
            ({ @Sendable in $0.inputText("hello") }, ["shell", "input", "text", "hello"]),
            (
                { @Sendable in $0.inputText("hello", source: .keyboard, display: 1) },
                ["shell", "input", "keyboard", "-d", "1", "text", "hello"]
            ),
            ({ @Sendable in $0.inputKeyevent([.home]) }, ["shell", "input", "keyevent", "KEYCODE_HOME"]),
            ({ @Sendable in $0.inputKeyevent([.home, .back]) }, ["shell", "input", "keyevent", "KEYCODE_HOME", "KEYCODE_BACK"]),
            ({ @Sendable in $0.inputKeyevent([]) }, ["shell", "input", "keyevent"]),
            (
                { @Sendable in
                    $0.inputKeyevent([.power], press: .longPress, doubleTap: true, async: true, delayMilliseconds: 50, display: 0)
                },
                ["shell", "input", "-d", "0", "keyevent", "--longpress", "--doubletap", "--async", "--delay", "50", "KEYCODE_POWER"]
            ),
            (
                { @Sendable in $0.inputKeyevent([.enter], press: .duration(milliseconds: 1500)) },
                ["shell", "input", "keyevent", "--duration", "1500", "KEYCODE_ENTER"]
            ),
            (
                { @Sendable in $0.inputKeyCombination([AdbKeycode("KEYCODE_CTRL_LEFT"), AdbKeycode("KEYCODE_A")]) },
                ["shell", "input", "keycombination", "KEYCODE_CTRL_LEFT", "KEYCODE_A"]
            ),
            (
                { @Sendable in
                    $0.inputKeyCombination(
                        [AdbKeycode("KEYCODE_META_LEFT"), .tab], durationMilliseconds: 200, source: .keyboard)
                },
                ["shell", "input", "keyboard", "keycombination", "-t", "200", "KEYCODE_META_LEFT", "KEYCODE_TAB"]
            ),
            ({ @Sendable in $0.inputTap(x: 10, y: 20) }, ["shell", "input", "tap", "10", "20"]),
            ({ @Sendable in $0.inputTap(x: 10, y: 20, source: .stylus) }, ["shell", "input", "stylus", "tap", "10", "20"]),
            (
                { @Sendable in $0.inputSwipe(fromX: 1, fromY: 2, toX: 3, toY: 4, durationMilliseconds: 300, display: 2) },
                ["shell", "input", "-d", "2", "swipe", "1", "2", "3", "4", "300"]
            ),
            (
                { @Sendable in $0.inputDragAndDrop(fromX: 1, fromY: 2, toX: 3, toY: 4) },
                ["shell", "input", "draganddrop", "1", "2", "3", "4"]
            ),
            (
                { @Sendable in $0.inputDragAndDrop(fromX: 1, fromY: 2, toX: 3, toY: 4, durationMilliseconds: 800, source: .mouse) },
                ["shell", "input", "mouse", "draganddrop", "1", "2", "3", "4", "800"]
            ),
            ({ @Sendable in $0.inputPress() }, ["shell", "input", "press"]),
            ({ @Sendable in $0.inputRoll(dx: -1, dy: 2) }, ["shell", "input", "roll", "-1", "2"]),
            ({ @Sendable in $0.inputMotionEvent(.down, x: 5, y: 6) }, ["shell", "input", "motionevent", "DOWN", "5", "6"]),
            (
                { @Sendable in $0.inputMotionEvent(.cancel, x: 5, y: 6, source: .touchscreen, display: 0) },
                ["shell", "input", "touchscreen", "-d", "0", "motionevent", "CANCEL", "5", "6"]
            ),
            ({ @Sendable in $0.inputScroll() }, ["shell", "input", "scroll"]),
            (
                { @Sendable in $0.inputScroll(axes: [.verticalScroll(2), .scroll(-2.4)]) },
                ["shell", "input", "scroll", "--axis", "VSCROLL,2.0", "--axis", "SCROLL,-2.4"]
            ),
            (
                { @Sendable in
                    $0.inputScroll(
                        position: (x: 540, y: 1200), axes: [.horizontalScroll(0.00001), AdbInputAxisValue(axis: "X", value: 3)],
                        source: .mouse)
                },
                ["shell", "input", "mouse", "scroll", "540", "1200", "--axis", "HSCROLL,0.00001", "--axis", "X,3.0"]
            ),
            ({ @Sendable in $0.wmSize() }, ["shell", "wm", "size"]),
            ({ @Sendable in $0.wmSize(.pixels(width: 1080, height: 1920)) }, ["shell", "wm", "size", "1080x1920"]),
            ({ @Sendable in $0.wmSize(.dp(width: 360, height: 640), display: 1) }, ["shell", "wm", "size", "360dpx640dp", "-d", "1"]),
            ({ @Sendable in $0.wmSize(.reset) }, ["shell", "wm", "size", "reset"]),
            ({ @Sendable in $0.wmDensity() }, ["shell", "wm", "density"]),
            ({ @Sendable in $0.wmDensity(.dpi(320), display: 0) }, ["shell", "wm", "density", "320", "-d", "0"]),
            ({ @Sendable in $0.wmDensity(.reset, uniqueID: "local:1") }, ["shell", "wm", "density", "reset", "-u", "local:1"]),
            ({ @Sendable in $0.wmScaling(.off) }, ["shell", "wm", "scaling", "off"]),
            ({ @Sendable in $0.wmScaling(.auto, display: 1) }, ["shell", "wm", "scaling", "auto", "-d", "1"]),
            ({ @Sendable in $0.wmDismissKeyguard() }, ["shell", "wm", "dismiss-keyguard"]),
            ({ @Sendable in $0.wmUserRotation() }, ["shell", "wm", "user-rotation"]),
            ({ @Sendable in $0.wmUserRotation(.free) }, ["shell", "wm", "user-rotation", "free"]),
            ({ @Sendable in $0.wmUserRotation(.lock()) }, ["shell", "wm", "user-rotation", "lock"]),
            (
                { @Sendable in $0.wmUserRotation(.lock(.rotation90), display: 0) },
                ["shell", "wm", "user-rotation", "-d", "0", "lock", "1"]
            ),
            ({ @Sendable in $0.wmFixedToUserRotation() }, ["shell", "wm", "fixed-to-user-rotation"]),
            (
                { @Sendable in $0.wmFixedToUserRotation(.enabledIfNoAutoRotation, display: 0) },
                ["shell", "wm", "fixed-to-user-rotation", "-d", "0", "enabled_if_no_auto_rotation"]
            ),
            (
                { @Sendable in $0.wmSetIgnoreOrientationRequest(true) },
                ["shell", "wm", "set-ignore-orientation-request", "true"]
            ),
            (
                { @Sendable in $0.wmSetIgnoreOrientationRequest(false, display: 1) },
                ["shell", "wm", "set-ignore-orientation-request", "-d", "1", "false"]
            ),
            ({ @Sendable in $0.wmGetIgnoreOrientationRequest() }, ["shell", "wm", "get-ignore-orientation-request"]),
            ({ @Sendable in $0.wmReset() }, ["shell", "wm", "reset"]),
            ({ @Sendable in $0.wmReset(display: 1) }, ["shell", "wm", "reset", "-d", "1"]),
            ({ @Sendable in $0.dumpsys() }, ["shell", "dumpsys"]),
            ({ @Sendable in $0.dumpsys(.list) }, ["shell", "dumpsys", "-l"]),
            ({ @Sendable in $0.dumpsys(.allExcept(["meminfo", "cpuinfo"])) }, ["shell", "dumpsys", "--skip", "meminfo,cpuinfo"]),
            ({ @Sendable in $0.dumpsys(.service("battery")) }, ["shell", "dumpsys", "battery"]),
            (
                { @Sendable in
                    $0.dumpsys(
                        .service("gfxinfo", arguments: ["com.example.app", "reset"]), timeout: .seconds(30), priority: .high,
                        mode: .dump, proto: true)
                },
                ["shell", "dumpsys", "-t", "30", "--priority", "HIGH", "--dump", "--proto", "gfxinfo", "com.example.app", "reset"]
            ),
            (
                { @Sendable in $0.dumpsys(.service("activity"), timeout: .milliseconds(500), mode: .pid) },
                ["shell", "dumpsys", "-T", "500", "--pid", "activity"]
            ),
            ({ @Sendable in $0.screencap(path: "/sdcard/screen.png") }, ["shell", "screencap", "/sdcard/screen.png"]),
            ({ @Sendable in $0.screencap(path: "/sdcard/screen", png: true) }, ["shell", "screencap", "-p", "/sdcard/screen"]),
            (
                { @Sendable in
                    $0.screencap(
                        path: "/sdcard/s.png", png: true, allDisplays: true, display: 4_619_827_259_835_644_672, hintForSeamless: true)
                },
                ["shell", "screencap", "-a", "-p", "-d", "4619827259835644672", "--hint-for-seamless", "/sdcard/s.png"]
            ),
            ({ @Sendable in $0.execOutScreencap() }, ["exec-out", "screencap"]),
            ({ @Sendable in $0.execOutScreencap(png: true) }, ["exec-out", "screencap", "-p"]),
            (
                { @Sendable in $0.execOutScreencap(png: true, display: 1, hintForSeamless: true) },
                ["exec-out", "screencap", "-p", "-d", "1", "--hint-for-seamless"]
            ),
            ({ @Sendable in $0.screenrecord(path: "/sdcard/demo.mp4") }, ["shell", "screenrecord", "/sdcard/demo.mp4"]),
            (
                { @Sendable in
                    $0.screenrecord(
                        path: "/sdcard/demo.mp4", size: (width: 1280, height: 720), bitRate: 4_000_000, bugreport: true, timeLimit: 0,
                        displayID: 1, verbose: true)
                },
                [
                    "shell", "screenrecord", "--size", "1280x720", "--bit-rate", "4000000", "--bugreport", "--time-limit", "0",
                    "--display-id", "1", "--verbose", "/sdcard/demo.mp4",
                ]
            ),
            ({ @Sendable in $0.cmd("jobscheduler") }, ["shell", "cmd", "jobscheduler"]),
            (
                { @Sendable in $0.cmd("jobscheduler", arguments: ["run", "-f", "com.example.app", "1"], waitForService: true) },
                ["shell", "cmd", "-w", "jobscheduler", "run", "-f", "com.example.app", "1"]
            ),
            ({ @Sendable in $0.cmdListServices() }, ["shell", "cmd", "-l"]),
            ({ @Sendable in $0.cmdUimodeNight() }, ["shell", "cmd", "uimode", "night"]),
            ({ @Sendable in $0.cmdUimodeNight(.yes) }, ["shell", "cmd", "uimode", "night", "yes"]),
            ({ @Sendable in $0.cmdUimodeNight(.auto) }, ["shell", "cmd", "uimode", "night", "auto"]),
            ({ @Sendable in $0.cmdUimodeNight(.customBedtime) }, ["shell", "cmd", "uimode", "night", "custom_bedtime"]),
            ({ @Sendable in $0.cmdUimodeCar() }, ["shell", "cmd", "uimode", "car"]),
            ({ @Sendable in $0.cmdUimodeCar(true) }, ["shell", "cmd", "uimode", "car", "yes"]),
            ({ @Sendable in $0.cmdUimodeCar(false) }, ["shell", "cmd", "uimode", "car", "no"]),
            ({ @Sendable in $0.cmdUimodeTime(.start, time: "22:00") }, ["shell", "cmd", "uimode", "time", "start", "22:00"]),
            ({ @Sendable in $0.cmdUimodeTime(.end, time: "06:30") }, ["shell", "cmd", "uimode", "time", "end", "06:30"]),
            ({ @Sendable in $0.shellPkill(process: "screenrecord") }, ["shell", "pkill", "--", "screenrecord"]),
            (
                { @Sendable in $0.shellPkill(signal: .interrupt, process: "screenrecord") },
                ["shell", "pkill", "-l", "INT", "--", "screenrecord"]
            ),
            ({ @Sendable in $0.shellPkill(signal: .kill, process: "-x") }, ["shell", "pkill", "-l", "KILL", "--", "-x"]),
            ({ @Sendable in $0.shellPkill(signal: .user1, process: "app") }, ["shell", "pkill", "-l", "USR1", "--", "app"]),
            ({ @Sendable in $0.shellPkill(signal: .user2, process: "app") }, ["shell", "pkill", "-l", "USR2", "--", "app"]),
            ({ @Sendable in $0.removeFile(path: "/sdcard/a.png") }, ["shell", "rm", "--", "/sdcard/a.png"]),
            ({ @Sendable in $0.removeFile(path: "/sdcard/a.png", force: true) }, ["shell", "rm", "-f", "--", "/sdcard/a.png"]),
            ({ @Sendable in $0.removeFile(path: "-rf", force: true) }, ["shell", "rm", "-f", "--", "-rf"]),
        ] as [(@Sendable (Adb) -> Adb, [String])]
    )
    func operations(build: @Sendable (Adb) -> Adb, expected: [String]) {
        let command = build(Self.adb()).command()
        #expect(command.executableName == "adb")
        #expect(command.arguments == expected)
    }

    @Test("Device shell operations quote values for the device shell and keep the device")
    func quotingAndDevice() {
        #expect(
            Self.adb().device("S").settingsPut(.system, key: "k", value: "two words").command().arguments == [
                "-s", "S", "shell", "settings", "put", "system", "k", "'two words'",
            ])
        #expect(
            Self.adb().cmd("example", arguments: ["say", "it's"]).command().arguments == [
                "shell", "cmd", "example", "say", "'it'\\''s'",
            ])
        #expect(Self.adb().inputText("-n").command().arguments == ["shell", "input", "text", "-n"])
    }

    @Test("Device shell value sets carry each tool's spellings")
    func valueSets() {
        #expect(AdbPropertyDetail.allCases.map(\.rawValue) == ["-T", "-Z"])
        #expect(AdbSettingsNamespace.allCases.map(\.rawValue) == ["system", "secure", "global"])
        #expect(AdbSettingsResetTarget.untrustedClear.rawValue == "untrusted_clear")
        #expect(AdbSettingsResetTarget.trustedDefaults.rawValue == "trusted_defaults")
        let sources: [AdbInputSource] = [
            .touchNavigation, .touchscreen, .joystick, .stylus, .touchpad, .gamepad, .dpad, .mouse, .keyboard, .trackball,
            .rotaryEncoder,
        ]
        #expect(
            sources.map(\.rawValue) == [
                "touchnavigation", "touchscreen", "joystick", "stylus", "touchpad", "gamepad", "dpad", "mouse", "keyboard",
                "trackball", "rotaryencoder",
            ])
        #expect(AdbInputSource("custom").rawValue == "custom")
        #expect(AdbMotionAction.allCases.map(\.rawValue) == ["DOWN", "UP", "MOVE", "CANCEL"])
        #expect(AdbDisplayScaling.allCases.map(\.rawValue) == ["off", "auto"])
        #expect(AdbRotation.allCases.map(\.rawValue) == [0, 1, 2, 3])
        #expect(AdbFixedToUserRotation.allCases.map(\.rawValue) == ["enabled", "disabled", "default", "enabled_if_no_auto_rotation"])
        #expect(AdbDumpsysPriority.allCases.map(\.rawValue) == ["CRITICAL", "HIGH", "NORMAL"])
        #expect(AdbDumpsysMode.allCases.map(\.rawValue) == ["--clients", "--dump", "--pid", "--thread", "--stability"])
        #expect(AdbUimodeTimeBoundary.allCases.map(\.rawValue) == ["start", "end"])
    }
}
