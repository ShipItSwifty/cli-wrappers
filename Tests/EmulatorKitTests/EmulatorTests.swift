import SwiftyShell
import Testing

@testable import EmulatorKit

@Suite("Emulator")
struct EmulatorTests {
    private static func emulator() -> Emulator {
        Emulator(context: ShellContext(environment: [:]), executablePath: "emulator")
    }

    // MARK: - Executable

    @Test("The bare default resolves from ANDROID_HOME, then ANDROID_SDK_ROOT, then PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk-root/emulator/emulator" }
        #expect(
            Emulator.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk-root"], fileExists: exists)
                == "/sdk-root/emulator/emulator")
        #expect(
            Emulator.resolveExecutable(
                environment: ["ANDROID_HOME": "/missing", "ANDROID_SDK_ROOT": "/sdk-root"], fileExists: exists)
                == "/sdk-root/emulator/emulator")
        #expect(Emulator.resolveExecutable(environment: [:], fileExists: exists) == "emulator")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            Emulator.resolveExecutable("/custom/emulator", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/custom/emulator")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(Emulator(context: context, executablePath: "/custom/emulator").listAVDs().command().executableName == "/custom/emulator")
        #expect(Self.emulator().listAVDs().command().executableName == "emulator")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.start(avd: "Pixel_8") }, ["-avd", "Pixel_8"]),
            (
                { @Sendable in
                    $0.start(
                        avd: "Pixel_8", noWindow: true, noAudio: true, noBootAnim: true, gpu: .swiftshader,
                        snapshot: .disabled, wipeData: true, readOnly: true, port: 5560)
                },
                [
                    "-avd", "Pixel_8", "-no-window", "-no-audio", "-no-boot-anim", "-gpu", "swiftshader", "-no-snapshot",
                    "-wipe-data", "-read-only", "-port", "5560",
                ]
            ),
            ({ @Sendable in $0.start(avd: "Pixel_8", noWindow: true) }, ["-avd", "Pixel_8", "-no-window"]),
            ({ @Sendable in $0.start(avd: "Pixel_8", snapshot: .loadOnly) }, ["-avd", "Pixel_8", "-no-snapshot-save"]),
            ({ @Sendable in $0.start(avd: "Pixel_8", snapshot: .saveOnly) }, ["-avd", "Pixel_8", "-no-snapshot-load"]),
            (
                { @Sendable in $0.start(avd: "Pixel_8", gpu: EmulatorGPU("swiftshader_indirect")) },
                ["-avd", "Pixel_8", "-gpu", "swiftshader_indirect"]
            ),
            ({ @Sendable in $0.start(avd: "Pixel 8 API 35") }, ["-avd", "Pixel 8 API 35"]),
            ({ @Sendable in $0.start(avd: "-odd") }, ["-avd", "-odd"]),
            ({ @Sendable in $0.listAVDs() }, ["-list-avds"]),
            ({ @Sendable in $0.version() }, ["-version"]),
        ] as [(@Sendable (Emulator) -> Emulator, [String])]
    )
    func operations(build: @Sendable (Emulator) -> Emulator, expected: [String]) {
        let command = build(Self.emulator()).command()
        #expect(command.executableName == "emulator")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(Self.emulator().start(avd: "Pixel_8", noWindow: true).listAVDs().command().arguments == ["-list-avds"])
        #expect(
            Self.emulator().start(avd: "Pixel_8").trailingArguments(["-memory", "4096"]).listAVDs().command().arguments
                == ["-list-avds"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation")
    func custom() {
        #expect(Self.emulator().custom(["-accel-check"]).command().arguments == ["-accel-check"])
        #expect(Self.emulator().listAVDs().custom(["-help-gpu"]).command().arguments == ["-help-gpu"])
        #expect(Self.emulator().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.emulator().start(avd: "Pixel_8", noWindow: true).trailingArguments(["-netdelay", "none"]).command().arguments
                == ["-avd", "Pixel_8", "-no-window", "-netdelay", "none"])
        #expect(
            Self.emulator().start(avd: "P").trailingArguments(["-memory", "2048"]).trailingArguments(["-cores", "4"]).command()
                .arguments == ["-avd", "P", "-cores", "4"])
        #expect(Self.emulator().start(avd: "P").trailingArguments([]).command().arguments == ["-avd", "P"])
    }

    // MARK: - Values

    @Test("Snapshot modes render their flags", arguments: EmulatorSnapshot.allCases)
    func snapshotModes(mode: EmulatorSnapshot) {
        let expected: [EmulatorSnapshot: [String]] = [
            .loadAndSave: [],
            .loadOnly: ["-no-snapshot-save"],
            .saveOnly: ["-no-snapshot-load"],
            .disabled: ["-no-snapshot"],
        ]
        #expect(mode.arguments == expected[mode])
    }

    @Test(
        "GPU modes carry the names emulator -help-gpu lists",
        arguments: [
            (EmulatorGPU.auto, "auto"),
            (.host, "host"),
            (.software, "software"),
            (.lavapipe, "lavapipe"),
            (.swiftshader, "swiftshader"),
            (.swangle, "swangle"),
            (EmulatorGPU("guest"), "guest"),
        ] as [(EmulatorGPU, String)]
    )
    func gpuModes(mode: EmulatorGPU, expected: String) {
        #expect(mode.rawValue == expected)
    }
}
