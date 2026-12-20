import DeviceCtlKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in DeviceCtlKit's DocC catalog and doc comments. Never called.
enum DeviceCtlKitSnippets {
    /// A sample in `Sources/DeviceCtlKit/DeviceCtl+Settings.swift`.
    static func deviceCtlSettingsSample1(shell: ShellContext, udid: String) async throws {
        let darkMode = DeviceCtl(context: shell).appearance(device: udid, DeviceCtlAppearanceSettings(mode: .dark))
        _ = darkMode
    }

    /// A sample in `Sources/DeviceCtlKit/DeviceCtl.swift`.
    static func deviceCtlSample1(shell: ShellContext, udid: String) async throws {
        let output = try await DeviceCtl(context: shell)
            .jsonOutput("-")
            .launch(device: udid, bundleID: "com.example.app", terminateExisting: true)
            .run()
        _ = output
    }

    /// A sample in `Sources/DeviceCtlKit/DeviceCtlOptions.swift`.
    static func deviceCtlOptionsSample1() {
        let signal = DeviceCtlSignal(name: "term") ?? .sigkill
        _ = signal
    }

    /// A sample in `Sources/DeviceCtlKit/DeviceCtlDisplays.swift`.
    static func deviceCtlDisplaysSample1(output: ShellOutput) async throws {
        let displays = try DeviceCtlDisplays(jsonOutput: Data(output.stdout.utf8))
        let active = displays.displays.filter { $0.active == true }
        _ = displays
        _ = active
    }
}
