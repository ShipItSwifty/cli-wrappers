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
}
