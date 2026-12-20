import FlutterKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in FlutterKit's DocC catalog and doc comments. Never called.
enum FlutterKitSnippets {
    /// A sample in `Sources/FlutterKit/Flutter.swift`.
    static func flutterSample1(shell: ShellContext) async throws {
        let dependencies = try await Flutter(context: shell).pubGet().run()
        let app = try await Flutter(context: shell).build(.ios(mode: .debug, simulator: true)).run()

        // Newline-delimited JSON events
        let events = try await Flutter(context: shell).test(machine: true).run()

        // fvm flutter pub get
        let pinned = try await Flutter(context: shell, launcher: ["fvm"]).pubGet().run()
        _ = dependencies
        _ = app
        _ = events
        _ = pinned
    }

    /// A sample in `Sources/FlutterKit/Flutter.swift`.
    static func flutterSample2(shell: ShellContext) async throws {
        // flutter build ios --no-codesign: a compile check without signing
        let compileCheck = Flutter(context: shell).build(.ios(codesign: false))

        // flutter build ipa --flavor prod --export-options-plist=ExportOptions.plist
        let ipa = Flutter(context: shell).build(.ipa(flavor: "prod", export: .optionsPlist("ExportOptions.plist")))
        _ = compileCheck
        _ = ipa
    }

    /// A sample in `Sources/FlutterKit/Flutter.swift`.
    static func flutterSample3(shell: ShellContext) async throws {
        // Unit and widget tests with coverage, as one of four shards
        let shard = Flutter(context: shell).test(coverage: true, totalShards: 4, shardIndex: 0)

        // integration_test on a device, as JSON events
        let integrationTests = Flutter(context: shell).test(paths: ["integration_test"], device: "emulator-5554", machine: true)
        _ = shard
        _ = integrationTests
    }

    /// A sample in `Sources/FlutterKit/FlutterKit.docc/FlutterKit.md`.
    static func flutterKitCatalogSample1(shell: ShellContext) async throws {
        let flutter = Flutter(context: shell, launcher: ["fvm"])

        let dependencies = try await flutter.pubGet(enforceLockfile: true).run()
        let ipa = try await flutter.build(
            .ipa(mode: .release, flavor: "production", dartDefines: ["API_HOST": "api.example.test"], export: .method(.adHoc))
        ).run()
        let tests = try await flutter.test(machine: true, coverage: true).run()
        _ = flutter
        _ = dependencies
        _ = ipa
        _ = tests
    }

    /// A sample in `Sources/FlutterKit/Flutter.swift`.
    static func flutterSample4(shell: ShellContext) {
        let settings = Flutter(context: shell).config([.enableSwiftPackageManager(true), .jdkDir("/opt/jdk-21")])
        _ = settings
    }
}
