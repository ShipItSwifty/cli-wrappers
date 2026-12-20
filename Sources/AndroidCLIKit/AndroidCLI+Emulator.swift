import Foundation
internal import WrapperSupport

// MARK: - Emulator commands

extension AndroidCLI {

    /// **Mutating**: `android emulator create [profile]` — Create a virtual device from a device
    /// profile.
    ///
    /// - Parameter profile: A profile from ``emulatorListProfiles()``. `nil` uses the tool's default.
    public func emulatorCreate(profile: String? = nil) -> Self {
        operation(["emulator", "create"] + (profile.map { [$0] } ?? []))
    }

    /// `android emulator create --list-profiles` — List the device profiles usable with
    /// ``emulatorCreate(profile:)``.
    public func emulatorListProfiles() -> Self {
        operation(["emulator", "create", "--list-profiles"])
    }

    /// **Mutating**: `android emulator start [--cold] [--headless] <device>` — Boot a virtual
    /// device. Returns once the emulator is ready.
    ///
    /// - Parameters:
    ///   - device: The virtual device name.
    ///   - cold: Pass `--cold` to boot without loading a snapshot.
    ///   - headless: Pass `--headless` to run without a window.
    public func emulatorStart(device: String, cold: Bool = false, headless: Bool = false) -> Self {
        var args = ArgumentList(["emulator", "start"])
        args.flag("--cold", cold)
        args.flag("--headless", headless)
        args.append(device)
        return operation(args.arguments)
    }

    /// **Mutating**: `android emulator stop [device]` — Shut down a running virtual device.
    ///
    /// - Parameter device: The virtual device name. `nil` leaves the choice to the tool.
    public func emulatorStop(device: String? = nil) -> Self {
        operation(["emulator", "stop"] + (device.map { [$0] } ?? []))
    }

    /// `android emulator list [--long]` — List virtual devices.
    ///
    /// - Parameter long: Pass `--long` for a detailed table instead of one name per line.
    public func emulatorList(long: Bool = false) -> Self {
        operation(["emulator", "list"] + flag("--long", long))
    }

    /// **Mutating**: `android emulator remove [--force] <device>` — Delete a virtual device.
    ///
    /// - Parameters:
    ///   - device: The virtual device name.
    ///   - force: Pass `--force` to remove its `.ini` file even when the `.avd` directory is gone.
    public func emulatorRemove(device: String, force: Bool = false) -> Self {
        operation(["emulator", "remove"] + flag("--force", force) + [device])
    }
}
