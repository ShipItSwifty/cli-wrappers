import Foundation
internal import WrapperSupport

// `device settings`, `device orientation`, `device appResize`, and device-level actions.
extension DeviceCtl {
    // MARK: - Settings

    /// `device settings appearance`: interface style, look and feel, text size, and the accessibility
    /// display options. Fields left `nil` are not changed.
    ///
    /// ```swift
    /// let darkMode = DeviceCtl(context: shell).appearance(device: udid, DeviceCtlAppearanceSettings(mode: .dark))
    /// ```
    ///
    /// **Mutating**.
    public func appearance(device: String, _ settings: DeviceCtlAppearanceSettings) -> Self {
        deviceOperation(["device", "settings", "appearance"], device: device, settings.arguments)
    }

    /// `device settings audio`: the audio devices and volume. Parameters left `nil` are not changed.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - outputDevice: `systemDefault`, or an identifier from ``listAudioDevices()`` (`--output-device`).
    ///   - inputDevice: `systemDefault`, or an identifier from ``listAudioDevices()`` (`--input-device`).
    ///   - volume: 0 to 100 (`--volume`).
    public func audio(device: String, outputDevice: String? = nil, inputDevice: String? = nil, volume: Int? = nil) -> Self {
        var values = ArgumentList()
        values.attach("--output-device", outputDevice)
        values.attach("--input-device", inputDevice)
        values.attach("--volume", volume)
        return deviceOperation(["device", "settings", "audio"], device: device, values.arguments)
    }

    /// `device settings biometrics`. ``DeviceCtlBiometricsAction/query`` only reports enrolment.
    ///
    /// **Mutating** unless `action` is ``DeviceCtlBiometricsAction/query``.
    public func biometrics(device: String, _ action: DeviceCtlBiometricsAction = .query) -> Self {
        deviceOperation(["device", "settings", "biometrics"], device: device, action.arguments)
    }

    /// `device settings standby --show|--hide`: shows or hides StandBy.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - action: Whether to show or hide StandBy.
    ///   - duration: Seconds to hold StandBy before dismissing it (`--duration`). Without it
    ///     the command returns at once, and StandBy persists only on devices that sustain it without
    ///     a client.
    public func standby(device: String, _ action: DeviceCtlStandbyAction, duration: Double? = nil) -> Self {
        var values = ArgumentList(["--\(action.rawValue)"])
        values.attach("--duration", duration)
        return deviceOperation(["device", "settings", "standby"], device: device, values.arguments)
    }

    /// `device settings voiceover --enable|--disable`: enables or disables VoiceOver.
    ///
    /// **Mutating**.
    public func voiceOver(device: String, enabled: Bool) -> Self {
        deviceOperation(["device", "settings", "voiceover"], device: device, [enabled ? "--enable" : "--disable"])
    }

    /// `device settings reset`: restores factory settings.
    ///
    /// **Mutating and destructive**: erases all user content and files on the device.
    public func resetDevice(device: String) -> Self {
        deviceOperation(["device", "settings", "reset"], device: device)
    }

    // MARK: - Orientation

    /// `device orientation get`.
    public func orientation(device: String) -> Self {
        deviceOperation(["device", "orientation", "get"], device: device)
    }

    /// `device orientation set --device=<device> -- <orientation>`.
    ///
    /// **Mutating**.
    public func setOrientation(device: String, _ orientation: DeviceCtlOrientation) -> Self {
        deviceOperation(["device", "orientation", "set"], device: device, positionals: [orientation.rawValue])
    }

    /// `device orientation rotate --device=<device> -- <direction>`: rotates relative to the current
    /// orientation.
    ///
    /// **Mutating**.
    public func rotate(device: String, _ direction: DeviceCtlRotationDirection) -> Self {
        deviceOperation(["device", "orientation", "rotate"], device: device, positionals: [direction.rawValue])
    }

    // MARK: - Resizable app sessions

    /// `device appResize observe`: prints resizability state changes until interrupted.
    public func observeAppResize(device: String) -> Self {
        deviceOperation(["device", "appResize", "observe"], device: device)
    }

    /// `device appResize set`: adjusts the active resizable session.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - preferredSize: `<width>x<height>`, e.g. `800x600` (`--preferred-size`).
    ///   - cornerRadius: devicectl defaults to 0 (`--corner-radius`).
    public func setAppResize(device: String, preferredSize: String, cornerRadius: Double? = nil) -> Self {
        var values = ArgumentList(["--preferred-size=\(preferredSize)"])
        values.attach("--corner-radius", cornerRadius)
        return deviceOperation(["device", "appResize", "set"], device: device, values.arguments)
    }

    /// `device appResize start`: moves the frontmost apps to a resizable display. The session lasts
    /// until the process is interrupted.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - preferredSize: `<width>x<height>`, e.g. `800x600` (`--preferred-size`).
    ///   - cornerRadius: devicectl defaults to 0 (`--corner-radius`).
    public func startAppResize(device: String, preferredSize: String? = nil, cornerRadius: Double? = nil) -> Self {
        var values = ArgumentList()
        values.attach("--preferred-size", preferredSize)
        values.attach("--corner-radius", cornerRadius)
        return deviceOperation(["device", "appResize", "start"], device: device, values.arguments)
    }

    // MARK: - Device actions

    /// `device reboot`.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - style: devicectl defaults to a full reboot (`--style`).
    ///   - waitForDevice: Wait for the device to return; only for physically connected devices
    ///     (`--wait-for-device`).
    public func reboot(device: String, style: DeviceCtlRebootStyle? = nil, waitForDevice: Bool = false) -> Self {
        var values = ArgumentList()
        values.attach("--style", style?.rawValue)
        values.flag("--wait-for-device", waitForDevice)
        return deviceOperation(["device", "reboot"], device: device, values.arguments)
    }

    /// `device rename --device=<device> --name=<name>`.
    ///
    /// **Mutating**.
    public func rename(device: String, name: String) -> Self {
        deviceOperation(["device", "rename"], device: device, ["--name=\(name)"])
    }

    /// `device sysdiagnose`: gathers a sysdiagnose. devicectl rejects `--json-output -` here.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - destination: A host directory (`--destination`); devicectl defaults to a unique temporary directory.
    ///   - gatherFullLogs: Ask for full logs, which makes the archive much larger (`--gather-full-logs`).
    ///   - dryRunOnly: Ask sysdiagnose not to collect anything, for testing (`--dry-run-only`).
    public func sysdiagnose(device: String, destination: String? = nil, gatherFullLogs: Bool = false, dryRunOnly: Bool = false) -> Self {
        var values = ArgumentList()
        values.attach("--destination", destination)
        values.flag("--gather-full-logs", gatherFullLogs)
        values.flag("--dry-run-only", dryRunOnly)
        return deviceOperation(["device", "sysdiagnose"], device: device, values.arguments)
    }
}
