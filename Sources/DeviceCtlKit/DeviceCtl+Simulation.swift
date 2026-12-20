import Foundation
internal import WrapperSupport

// `device simulate`: locations, status bar overrides, biometric events, and shakes.
extension DeviceCtl {
    // MARK: - Location

    /// `device simulate location coordinate --device=<device> --latitude=<latitude> --longitude=<longitude>`.
    /// The simulation lasts until cleared.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - latitude: Decimal degrees; negative in the southern hemisphere.
    ///   - longitude: Decimal degrees; negative west of Greenwich.
    public func simulateLocation(device: String, latitude: Double, longitude: Double) -> Self {
        var values = ArgumentList()
        values.attach("--latitude", latitude)
        values.attach("--longitude", longitude)
        return deviceOperation(["device", "simulate", "location", "coordinate"], device: device, values.arguments)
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
    public func simulateLocationRoute(device: String, _ route: DeviceCtlLocationRoute) -> Self {
        deviceOperation(["device", "simulate", "location", "route"], device: device, route.arguments)
    }

    /// `device simulate location scenario --device=<device> -- <scenario>`.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - scenario: A scenario name from ``listLocationScenarios(device:)``, or the path of a
    ///     scenario file inside the simulator runtime.
    public func simulateLocationScenario(device: String, scenario: String) -> Self {
        deviceOperation(["device", "simulate", "location", "scenario"], device: device, positionals: [scenario])
    }

    // MARK: - Status bar

    /// `device simulate statusBar override`. Overrides are cosmetic.
    ///
    /// **Mutating**.
    public func overrideStatusBar(device: String, _ override: DeviceCtlStatusBarOverride) -> Self {
        deviceOperation(["device", "simulate", "statusBar", "override"], device: device, override.arguments)
    }

    /// `device simulate statusBar preset --device=<device> -- <preset>`.
    ///
    /// **Mutating**.
    public func applyStatusBarPreset(device: String, _ preset: DeviceCtlStatusBarPreset) -> Self {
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
    /// supported biometric type. Biometrics must be enrolled; see ``biometrics(device:_:)``.
    ///
    /// **Mutating**.
    public func simulateBiometrics(device: String, _ outcome: DeviceCtlBiometricOutcome) -> Self {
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
