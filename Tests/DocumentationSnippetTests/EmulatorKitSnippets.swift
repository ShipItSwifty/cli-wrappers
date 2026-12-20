import EmulatorKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in EmulatorKit's DocC catalog and doc comments. Never called.
enum EmulatorKitSnippets {
    /// A sample in `Sources/EmulatorKit/Emulator.swift`.
    static func emulatorSample1(shell: ShellContext) async throws {
        // Start an emulator without a window. It never exits on its own, so spawn it instead of
        // running it; `run()` would wait forever.
        let emulator = Emulator(context: shell).start(avd: "Pixel_8", noWindow: true, noAudio: true)
        let process = try await emulator.spawn()

        // Stop the emulator when finished, keeping what it printed
        let log = await process.teardownAndWait()
        _ = emulator
        _ = process
        _ = log
    }

    /// A sample in `Sources/EmulatorKit/EmulatorKit.docc/EmulatorKit.md`.
    static func emulatorKitCatalogSample1(shell: ShellContext) async throws {
        let emulator = try await Emulator(context: shell)
            .start(avd: "Pixel_8", noWindow: true, gpu: .swiftshader, snapshot: .disabled, port: 5560)
            .spawn()
        let log = await emulator.teardownAndWait()
        _ = emulator
        _ = log
    }

    /// A sample in `Sources/EmulatorKit/Emulator.swift`.
    static func emulatorSample2(shell: ShellContext) async throws {
        // Start an emulator without a window. It never exits on its own, so spawn it instead of
        // running it; `run()` would wait forever.
        let emulator = Emulator(context: shell)
            .options([.memory(megabytes: 4096), .netspeed(.lte), .prop("persist.example.flag", "1")])
            .start(avd: "Pixel_8", noWindow: true, noAudio: true)
        let process = try await emulator.spawn()

        // Stop the emulator when finished, keeping what it printed
        let log = await process.teardownAndWait()
        _ = emulator
        _ = log
        _ = process
    }

    /// A sample in `Sources/EmulatorKit/EmulatorOption.swift`.
    static func emulatorOptionSample1(shell: ShellContext) {
        let emulator = Emulator(context: shell)
            .options([.memory(megabytes: 4096), .cores(4), .netdelay(.umts), .feature("Vulkan", enabled: false)])
            .start(avd: "Pixel_8", noWindow: true)
        _ = emulator
    }
}
