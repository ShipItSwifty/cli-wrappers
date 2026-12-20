import SwiftyShell
import Testing

@testable import AVDManagerKit

@Suite("AVDManager")
struct AVDManagerTests {
    private static func manager() -> AVDManager {
        AVDManager(context: ShellContext(environment: [:]), executablePath: "avdmanager")
    }

    // MARK: - Executable

    @Test("The bare default resolves cmdline-tools/latest before the legacy tools directory, then PATH")
    func executableResolution() {
        let both: (String) -> Bool = {
            ["/sdk/cmdline-tools/latest/bin/avdmanager", "/sdk/tools/bin/avdmanager"].contains($0)
        }
        let legacy: (String) -> Bool = { $0 == "/sdk/tools/bin/avdmanager" }
        #expect(
            AVDManager.resolveExecutable(environment: ["ANDROID_HOME": "/sdk"], fileExists: both)
                == "/sdk/cmdline-tools/latest/bin/avdmanager")
        #expect(
            AVDManager.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: legacy)
                == "/sdk/tools/bin/avdmanager")
        #expect(AVDManager.resolveExecutable(environment: [:], fileExists: both) == "avdmanager")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            AVDManager.resolveExecutable("/opt/avdmanager", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/opt/avdmanager")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(AVDManager(context: context, executablePath: "/opt/avdmanager").listAVDs().command().executableName == "/opt/avdmanager")
        #expect(Self.manager().listAVDs().command().executableName == "avdmanager")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.listAVDs() }, ["list", "avd"]),
            ({ @Sendable in $0.listAVDs(compact: true) }, ["list", "avd", "--compact"]),
            ({ @Sendable in $0.listDeviceProfiles() }, ["list", "device"]),
            ({ @Sendable in $0.listDeviceProfiles(compact: true) }, ["list", "device", "--compact"]),
            ({ @Sendable in $0.listTargets() }, ["list", "target"]),
            ({ @Sendable in $0.listTargets(compact: true) }, ["list", "target", "--compact"]),
            ({ @Sendable in $0.list() }, ["list"]),
            ({ @Sendable in $0.listAVDs(compact: true, null: true) }, ["list", "avd", "--compact", "--null"]),
            ({ @Sendable in $0.listDeviceProfiles(compact: true, null: true) }, ["list", "device", "--compact", "--null"]),
            ({ @Sendable in $0.listTargets(compact: true, null: true) }, ["list", "target", "--compact", "--null"]),
            ({ @Sendable in $0.listTargets(null: true) }, ["list", "target", "--null"]),
            (
                { @Sendable in $0.createAVD(name: "P", package: "system-images;android-35;google_apis;arm64-v8a") },
                ["create", "avd", "--name", "P", "--package", "system-images;android-35;google_apis;arm64-v8a"]
            ),
            (
                { @Sendable in
                    $0.createAVD(
                        name: "My Device", package: "system-images;android-35;google_apis;arm64-v8a", device: "pixel_8",
                        tag: "google_apis", abi: "arm64-v8a", skin: "pixel_8", sdcard: "512M", path: "/avds/my device",
                        force: true)
                },
                [
                    "create", "avd", "--name", "My Device", "--package", "system-images;android-35;google_apis;arm64-v8a",
                    "--device", "pixel_8", "--tag", "google_apis", "--abi", "arm64-v8a", "--skin", "pixel_8",
                    "--sdcard", "512M", "--path", "/avds/my device", "--force",
                ]
            ),
            ({ @Sendable in $0.deleteAVD(name: "P") }, ["delete", "avd", "--name", "P"]),
            ({ @Sendable in $0.deleteAVD(name: "-odd") }, ["delete", "avd", "--name", "-odd"]),
            ({ @Sendable in $0.moveAVD(name: "P") }, ["move", "avd", "--name", "P"]),
            (
                { @Sendable in $0.moveAVD(name: "P", rename: "Q", path: "/avds") },
                ["move", "avd", "--name", "P", "--rename", "Q", "--path", "/avds"]
            ),
        ] as [(@Sendable (AVDManager) -> AVDManager, [String])]
    )
    func operations(build: @Sendable (AVDManager) -> AVDManager, expected: [String]) {
        let command = build(Self.manager()).command()
        #expect(command.executableName == "avdmanager")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(Self.manager().createAVD(name: "P", package: "p", force: true).listAVDs().command().arguments == ["list", "avd"])
        #expect(
            Self.manager().listAVDs().trailingArguments(["--null"]).deleteAVD(name: "P").command().arguments == [
                "delete", "avd", "--name", "P",
            ])
    }

    // MARK: - Options

    @Test("Global options render before the action and persist in either call order")
    func globalOptions() {
        #expect(
            Self.manager().silent().verbose().clearCache().listAVDs().command().arguments == [
                "--silent", "--verbose", "--clear-cache", "list", "avd",
            ])
        #expect(Self.manager().deleteAVD(name: "P").verbose().command().arguments == ["--verbose", "delete", "avd", "--name", "P"])
        #expect(
            Self.manager().silent().listAVDs().deleteAVD(name: "P").command().arguments == ["--silent", "delete", "avd", "--name", "P"])
    }

    @Test("Setters are idempotent and can be turned off")
    func settersTwice() {
        #expect(Self.manager().silent().silent().listAVDs().command().arguments == ["--silent", "list", "avd"])
        #expect(Self.manager().verbose().verbose(false).listAVDs().command().arguments == ["list", "avd"])
        #expect(Self.manager().clearCache().clearCache().listAVDs().command().arguments == ["--clear-cache", "list", "avd"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation and keeps global options")
    func custom() {
        #expect(Self.manager().verbose().custom(["list"]).command().arguments == ["--verbose", "list"])
        #expect(Self.manager().listAVDs().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.manager().listAVDs(compact: true).trailingArguments(["--null"]).command().arguments == [
                "list", "avd", "--compact", "--null",
            ])
        #expect(
            Self.manager().listAVDs().trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "list", "avd", "-b",
            ])
        #expect(Self.manager().listAVDs().trailingArguments([]).command().arguments == ["list", "avd"])
    }
}
