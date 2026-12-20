import Foundation
internal import WrapperSupport

// `device simulate`: locations, status bar overrides, biometric events, and shakes.
extension DeviceCtl {
    // MARK: - Location

    /// `device simulate location coordinate`. The simulation lasts until cleared.
    ///
    /// The coordinates use the `--name=value` form: devicectl reads a separate `-122.03` as an
    /// unknown option, so every western or southern coordinate would be rejected otherwise.
    ///
    /// **Mutating**.
    public func simulateLocation(latitude: Double, longitude: Double, device: String) -> Self {
        deviceOperation(
            ["device", "simulate", "location", "coordinate"], device: device,
            ["--latitude=\(fixedNotation(latitude))", "--longitude=\(fixedNotation(longitude))"])
    }

    /// `device simulate location clear`.
    ///
    /// **Mutating**.
    public func clearSimulatedLocation(device: String) -> Self {
        deviceOperation(["device", "simulate", "location", "clear"], device: device)
    }

    /// `device simulate location list`: the device's pre-defined scenarios.
    public func listLocationScenarios(device: String) -> Self {
        deviceOperation(["device", "simulate", "location", "list"], device: device)
    }

    /// `device simulate location route`: moves the device along waypoints.
    ///
    /// **Mutating**.
    public func simulateLocationRoute(_ route: DeviceCtlLocationRoute, device: String) -> Self {
        deviceOperation(["device", "simulate", "location", "route"], device: device, route.arguments)
    }

    /// `device simulate location scenario --device <device> -- <nameOrFile>`.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - nameOrFile: A scenario from ``listLocationScenarios(device:)``, or the path of a
    ///     scenario file inside the simulator runtime.
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    public func simulateLocationScenario(_ nameOrFile: String, device: String) -> Self {
        deviceOperation(["device", "simulate", "location", "scenario"], device: device, positionals: [nameOrFile])
    }

    // MARK: - Status bar

    /// `device simulate statusBar override`. Overrides are cosmetic.
    ///
    /// **Mutating**.
    public func overrideStatusBar(_ override: DeviceCtlStatusBarOverride, device: String) -> Self {
        deviceOperation(["device", "simulate", "statusBar", "override"], device: device, override.arguments)
    }

    /// `device simulate statusBar preset --device <device> -- <preset>`.
    ///
    /// **Mutating**.
    public func applyStatusBarPreset(_ preset: DeviceCtlStatusBarPreset, device: String) -> Self {
        deviceOperation(["device", "simulate", "statusBar", "preset"], device: device, positionals: [preset.rawValue])
    }

    /// `device simulate statusBar clear`.
    ///
    /// **Mutating**.
    public func clearStatusBar(device: String) -> Self {
        deviceOperation(["device", "simulate", "statusBar", "clear"], device: device)
    }

    /// `device simulate statusBar show`: the overrides currently applied.
    public func showStatusBar(device: String) -> Self {
        deviceOperation(["device", "simulate", "statusBar", "show"], device: device)
    }

    // MARK: - Biometrics and motion

    /// `device simulate biometrics --success|--failure`: presents a match or a failure for every
    /// supported biometric type. Biometrics must be enrolled; see ``biometrics(_:device:)``.
    ///
    /// **Mutating**.
    public func simulateBiometrics(_ outcome: DeviceCtlBiometricOutcome, device: String) -> Self {
        deviceOperation(["device", "simulate", "biometrics"], device: device, ["--\(outcome.rawValue)"])
    }

    /// `device simulate shake`: apps on the device receive a shake motion event, as if the user
    /// shook it. Only booted iPhone and iPad simulators support it.
    ///
    /// **Mutating**.
    public func simulateShake(device: String) -> Self {
        deviceOperation(["device", "simulate", "shake"], device: device)
    }
}
