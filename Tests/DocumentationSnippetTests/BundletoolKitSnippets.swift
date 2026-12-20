import BundletoolKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in BundletoolKit's DocC catalog and doc comments. Never called.
enum BundletoolKitSnippets {
    /// A sample in `Sources/BundletoolKit/Bundletool.swift`.
    static func bundletoolSample1(shell: ShellContext) async throws {
        // Build an APK set for the connected device, then install it
        let apks = try await Bundletool(context: shell)
            .buildApks(bundle: "build/app-release.aab", output: "build/app.apks", mode: .connectedDevice())
            .run()
        let install = try await Bundletool(context: shell).installApks(apks: "build/app.apks", device: "emulator-5554").run()
        _ = apks
        _ = install
    }

    /// A sample in `Sources/BundletoolKit/Bundletool.swift`.
    static func bundletoolSample2(shell: ShellContext) async throws {
        // Universal APK for sideloading; the keystore password is read from a file, not argv.
        let universal = Bundletool(context: shell).buildApks(
            bundle: "app-release.aab",
            output: "app.apks",
            mode: .universal,
            signing: BundletoolSigning(keystorePath: "release.jks", keyAlias: "upload", keystorePassword: .file("ks-pass.txt")),
            overwrite: true
        )
        _ = universal
    }

    /// A sample in `Sources/BundletoolKit/BundletoolKit.docc/BundletoolKit.md`.
    static func bundletoolKitCatalogSample1(shell: ShellContext) async throws {
        let bundletool = Bundletool(context: shell, jarPath: "tools/bundletool.jar")
        let signing = BundletoolSigning(keystorePath: "release.jks", keyAlias: "upload", keystorePassword: .file("keystore-password.txt"))

        let apks = try await bundletool.buildApks(
            bundle: "app-release.aab", output: "app.apks", mode: .universal, signing: signing, overwrite: true
        ).run()
        let install = try await bundletool.installApks(apks: "app.apks", device: "emulator-5554").run()
        _ = bundletool
        _ = signing
        _ = apks
        _ = install
    }

    /// A sample in `Sources/BundletoolKit/Bundletool.swift`.
    static func bundletoolSample3(shell: ShellContext) {
        let manifest = Bundletool(context: shell).dump(.manifest(xpath: "/manifest/@android:versionCode"), bundle: "app.aab")
        _ = manifest
    }
}
