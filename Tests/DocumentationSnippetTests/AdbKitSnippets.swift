import AdbKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in AdbKit's DocC catalog and doc comments. Never called.
enum AdbKitSnippets {
    /// A sample in `Sources/AdbKit/Adb.swift`.
    static func adbSample1(shell: ShellContext) async throws {
        // Install an APK on a specific device
        let install = try await Adb(context: shell)
            .device("emulator-5554")
            .install(path: "./build/app-release.apk", replace: true)
            .run()

        // Launch an activity
        let launch = try await Adb(context: shell)
            .device("emulator-5554")
            .amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.string("mode", "test")]))
            .run()

        // List installed packages
        let packages = try await Adb(context: shell).pmListPackages().run()
        _ = install
        _ = launch
        _ = packages
    }

    /// A sample in `Sources/AdbKit/Adb.swift`.
    static func adbSample2(adb: Adb) async throws {
        // Launch a component with extras and wait for it to draw
        let launch = adb.amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.bool("debug", true)]), wait: true)

        // Open a URL or deep link
        let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
        _ = launch
        _ = deepLink
    }

    /// A sample in `Sources/AdbKit/Adb.swift`.
    static func adbSample3(adb: Adb) async throws {
        let log = adb.logcat(dump: true, filters: ["ExampleApp:D", "*:S"], options: [.format(.time), .buffer(.crash)])
        _ = log
    }

    /// A sample in `Sources/AdbKit/AdbIntent.swift`.
    static func adbIntentSample1() async throws {
        let intent = AdbIntent(
            component: "com.example.app/.MainActivity",
            flags: [.clearTop],
            extras: [.string("mode", "test"), .bool("debug", true)]
        )
        _ = intent
    }

    /// A sample in `Sources/AdbKit/AdbKit.docc/AdbKit.md`.
    static func adbKitCatalogSample1(shell: ShellContext) async throws {
        let adb = Adb(context: shell).device("emulator-5554")

        let launch = adb.amStartActivity(
            AdbIntent(
                component: "com.example.app/.MainActivity",
                extras: [.string("mode", "test"), .bool("debug", true)]
            ),
            wait: true
        )
        let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
        _ = adb
        _ = launch
        _ = deepLink
    }

    /// A sample in `Sources/AdbKit/Adb.swift`.
    static func adbSample4(adb: Adb) {
        let tcp = adb.forward(local: .tcp(8080), remote: .tcp(8080))
        let abstract = adb.forward(local: .tcp(0), remote: .localAbstract("chrome_devtools_remote"))
        _ = tcp
        _ = abstract
    }

    /// A sample in `Sources/AdbKit/Adb.swift`.
    static func adbSample5(adb: Adb) {
        let ready = adb.waitFor(.device)
        let inBootloader = adb.waitFor(.bootloader, transport: .usb)
        _ = ready
        _ = inBootloader
    }

    /// A sample in `Sources/AdbKit/Adb+PackageManager.swift`.
    static func adbSample6(adb: Adb) {
        let thirdParty = adb.pmListPackages(filter: "example", options: [.thirdPartyOnly, .showVersionCode])
        _ = thirdParty
    }

    /// A sample in `Sources/AdbKit/Adb+PackageManager.swift`.
    static func adbSample7(adb: Adb) {
        let resolved = adb.pmResolveActivity(
            AdbIntent(action: "android.intent.action.MAIN", categories: ["android.intent.category.LAUNCHER"], package: "com.example.app"),
            brief: true
        )
        _ = resolved
    }

    /// A sample in `Sources/AdbKit/Adb+PackageManager.swift`.
    static func adbSample8(adb: Adb) {
        // Compile with the installed Baseline Profile
        let compiled = adb.pmCompile(package: "com.example.app", options: [.force, .compilerFilter(.speedProfile)])

        // Reset to the post-install state
        let reset = adb.pmCompile(package: "com.example.app", options: [.reset])
        _ = compiled
        _ = reset
    }

    /// A sample in `Sources/AdbKit/Adb+ActivityManager.swift`.
    static func adbSample9(adb: Adb) {
        // Launch a component with extras and wait for it to draw
        let launch = adb.amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.bool("debug", true)]), wait: true)

        // Open a URL or deep link
        let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
        _ = launch
        _ = deepLink
    }

    /// A sample in `Sources/AdbKit/Adb+DeviceShell.swift`.
    static func adbSample10(adb: Adb) {
        let animationsOff = adb.settingsPut(.global, key: "window_animation_scale", value: "0")
        _ = animationsOff
    }

    /// A sample in `Sources/AdbKit/Adb+DeviceShell.swift`.
    static func adbSample11(adb: Adb) {
        let vertical = adb.inputScroll(axes: [.verticalScroll(2), .scroll(-2.4)])
        let pointer = adb.inputScroll(position: (x: 540, y: 1200), axes: [.verticalScroll(-1)], source: .mouse)
        _ = vertical
        _ = pointer
    }

    /// A sample in `Sources/AdbKit/Adb+DeviceShell.swift`.
    static func adbSample12(adb: Adb) {
        let activities = adb.dumpsys(.service("activity", arguments: ["activities"]))
        let gfxinfo = adb.dumpsys(.service("gfxinfo", arguments: ["com.example.app", "reset"]))
        let services = adb.dumpsys(.list)
        _ = activities
        _ = gfxinfo
        _ = services
    }

    /// A sample in `Sources/AdbKit/AdbKit.docc/AdbKit.md`.
    static func adbKitCatalogSample2(shell: ShellContext) {
        let adb = Adb(context: shell).device("emulator-5554")

        let launch = adb.amStartActivity(
            AdbIntent(
                component: "com.example.app/.MainActivity",
                extras: [.string("mode", "test"), .bool("debug", true)]
            ),
            wait: true
        )
        let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
        let animationsOff = adb.settingsPut(.global, key: "window_animation_scale", value: "0")
        let crashes = adb.logcat(dump: true, options: [.buffer(.crash), .format(.time)])
        _ = adb
        _ = animationsOff
        _ = crashes
        _ = deepLink
        _ = launch
    }

    /// A sample in `Sources/AdbKit/Adb.swift` and `Sources/AdbKit/AdbKit.docc/AdbKit.md`.
    static func adbShellSample(adb: Adb) {
        let clear = adb.shell(.arguments(["pm", "clear", "com.example.app"]))
        let pipeline = adb.shell(.line("dumpsys window | grep mCurrentFocus"))
        _ = clear
        _ = pipeline
    }

    /// A sample in `Sources/AdbKit/AdbHostValues.swift`.
    static func adbShellCommandSample(adb: Adb) {
        let clear = adb.shell(.arguments(["pm", "clear", "com.example.app"]))
        let remove = adb.shell(.arguments(["rm", "-f", "--", "/sdcard/Download/my file.txt"]))
        let pipeline = adb.shell(.line("dumpsys window | grep mCurrentFocus"))
        _ = clear
        _ = remove
        _ = pipeline
    }

    /// A sample in `Sources/AdbKit/AdbIntent.swift`.
    static func adbIntentLauncherSample(adb: Adb) {
        let launch = adb.amStartActivity(.launcher(package: "com.example.app"))
        _ = launch
    }
}
