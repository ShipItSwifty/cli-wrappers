import Foundation
import SwiftyShell
import Testing

@testable import AVDManagerKit
@testable import AdbKit
@testable import AndroidCLIKit
@testable import ApkAnalyzerKit
@testable import EmulatorKit
@testable import SDKManagerKit

@Suite("Android SDK lookup opt-out")
struct AndroidSDKLookupOptOutTests {
    private struct Fixture {
        let root: String
        let environment: [String: String]
        var context: ShellContext { ShellContext(environment: environment) }
    }

    private static func fixture(_ relativePaths: [String]) throws -> Fixture {
        let root = NSTemporaryDirectory() + "sdk-lookup-" + UUID().uuidString
        for relative in relativePaths {
            let path = root + "/" + relative
            try FileManager.default.createDirectory(
                atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            #expect(FileManager.default.createFile(atPath: path, contents: Data(), attributes: [.posixPermissions: 0o755]))
        }
        return Fixture(root: root, environment: ["ANDROID_HOME": root])
    }

    @Test("Adb")
    func adb() throws {
        let sdk = try Self.fixture(["platform-tools/adb"])
        defer { try? FileManager.default.removeItem(atPath: sdk.root) }
        #expect(Adb(context: sdk.context).version().command().executableName == sdk.root + "/platform-tools/adb")
        #expect(Adb(context: sdk.context, searchesAndroidSDK: false).version().command().executableName == "adb")
        #expect(
            Adb(context: sdk.context, executablePath: "/custom/adb", searchesAndroidSDK: false).version().command().executableName
                == "/custom/adb")
    }

    @Test("AndroidCLI")
    func androidCLI() throws {
        let sdk = try Self.fixture(["cmdline-tools/latest/bin/android"])
        defer { try? FileManager.default.removeItem(atPath: sdk.root) }
        #expect(
            AndroidCLI(context: sdk.context).info(field: nil).command().executableName == sdk.root + "/cmdline-tools/latest/bin/android")
        #expect(AndroidCLI(context: sdk.context, searchesAndroidSDK: false).info(field: nil).command().executableName == "android")
    }

    @Test("Emulator")
    func emulator() throws {
        let sdk = try Self.fixture(["emulator/emulator"])
        defer { try? FileManager.default.removeItem(atPath: sdk.root) }
        #expect(Emulator(context: sdk.context).version().command().executableName == sdk.root + "/emulator/emulator")
        #expect(Emulator(context: sdk.context, searchesAndroidSDK: false).version().command().executableName == "emulator")
    }

    @Test("AVDManager")
    func avdManager() throws {
        let sdk = try Self.fixture(["cmdline-tools/latest/bin/avdmanager"])
        defer { try? FileManager.default.removeItem(atPath: sdk.root) }
        #expect(AVDManager(context: sdk.context).listAVDs().command().executableName == sdk.root + "/cmdline-tools/latest/bin/avdmanager")
        #expect(AVDManager(context: sdk.context, searchesAndroidSDK: false).listAVDs().command().executableName == "avdmanager")
    }

    @Test("SDKManager")
    func sdkManager() throws {
        let sdk = try Self.fixture(["cmdline-tools/latest/bin/sdkmanager"])
        defer { try? FileManager.default.removeItem(atPath: sdk.root) }
        #expect(SDKManager(context: sdk.context).version().command().executableName == sdk.root + "/cmdline-tools/latest/bin/sdkmanager")
        #expect(SDKManager(context: sdk.context, searchesAndroidSDK: false).version().command().executableName == "sdkmanager")
    }

    @Test("ApkAnalyzer")
    func apkAnalyzer() throws {
        let sdk = try Self.fixture(["cmdline-tools/latest/bin/apkanalyzer"])
        defer { try? FileManager.default.removeItem(atPath: sdk.root) }
        #expect(
            ApkAnalyzer(context: sdk.context).apkSummary("a.apk").command().executableName == sdk.root
                + "/cmdline-tools/latest/bin/apkanalyzer")
        #expect(ApkAnalyzer(context: sdk.context, searchesAndroidSDK: false).apkSummary("a.apk").command().executableName == "apkanalyzer")
    }
}
