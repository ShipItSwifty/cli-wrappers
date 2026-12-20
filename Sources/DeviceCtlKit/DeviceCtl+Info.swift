import Foundation
internal import WrapperSupport

// `device info`: read-only queries about one device.
extension DeviceCtl {
    /// `device info details`.
    public func details(device: String) -> Self {
        deviceOperation(["device", "info", "details"], device: device)
    }

    /// `device info apps`, optionally limited to one bundle identifier (`--bundle-id`).
    public func apps(
        device: String,
        bundleID: String? = nil,
        options: DeviceCtlAppListOptions = DeviceCtlAppListOptions(),
        filter: DeviceCtlFilterOptions = DeviceCtlFilterOptions()
    ) -> Self {
        var values = ArgumentList(options.arguments)
        values.attach("--bundle-id", bundleID)
        values.append(contentsOf: filter.arguments)
        return deviceOperation(["device", "info", "apps"], device: device, values.arguments)
    }

    /// `device info processes`.
    public func processes(device: String, filter: DeviceCtlFilterOptions = DeviceCtlFilterOptions()) -> Self {
        deviceOperation(["device", "info", "processes"], device: device, filter.arguments)
    }

    /// `device info displays`. Decode its `--json-output` with ``DeviceCtlDisplays``.
    ///
    /// With `stream` (`--stream`), devicectl prints the value on subscription and on every change
    /// until interrupted. The streamed output is human-readable text, not JSON, so
    /// ``DeviceCtlDisplays`` does not decode it.
    public func displays(device: String, stream: Bool = false) -> Self {
        var values = ArgumentList()
        values.flag("--stream", stream)
        return deviceOperation(["device", "info", "displays"], device: device, values.arguments)
    }

    /// `device info files`: lists files in a domain on the device.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - domain: The device file domain and its identifier.
    ///   - username: The user to target; only relevant for some domains (`--username`).
    ///   - subdirectory: A directory within the domain; devicectl lists its root without it.
    ///   - recurse: Descend into subdirectories (`--recurse` / `--no-recurse`); `nil` leaves
    ///     devicectl's default, which recurses.
    ///   - filter: Search, predicate, sort, and column options.
    public func files(
        device: String,
        domain: DeviceCtlFileDomain,
        username: String? = nil,
        subdirectory: String? = nil,
        recurse: Bool? = nil,
        filter: DeviceCtlFilterOptions = DeviceCtlFilterOptions()
    ) -> Self {
        var values = ArgumentList(domain.arguments)
        values.attach("--username", username)
        values.attach("--subdirectory", subdirectory)
        values.toggle("recurse", recurse)
        values.append(contentsOf: filter.arguments)
        return deviceOperation(["device", "info", "files"], device: device, values.arguments)
    }

    /// `device info appIcon`: asks the device to render an installed app's icon.
    ///
    /// The device returns only sizes it supports, so the result may differ from the request.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - app: The app, by bundle identifier or by its path on the device.
    ///   - allowPlaceholder: Permit placeholder icons, which need no I/O on the device
    ///     (`--allow-placeholder true|false`); devicectl does not allow them by default.
    ///   - width: The requested width (`--width`).
    ///   - height: The requested height (`--height`).
    ///   - scale: The requested scale (`--scale`); devicectl defaults to 1.
    ///   - destination: A host path to write the PNG to (`--destination`).
    public func appIcon(
        device: String,
        app: DeviceCtlAppReference,
        allowPlaceholder: Bool? = nil,
        width: Double? = nil,
        height: Double? = nil,
        scale: Double? = nil,
        destination: String? = nil
    ) -> Self {
        var values = ArgumentList(app.arguments)
        values.attachTrueFalse("--allow-placeholder", allowPlaceholder)
        values.attach("--width", width)
        values.attach("--height", height)
        values.attach("--scale", scale)
        values.attach("--destination", destination)
        return deviceOperation(["device", "info", "appIcon"], device: device, values.arguments)
    }

    /// `device info appResize`: the state of the active resizable app session. Fails without one.
    public func appResizeInfo(device: String) -> Self {
        deviceOperation(["device", "info", "appResize"], device: device)
    }

    /// `device info appearance`: the current interface style and accessibility display settings.
    public func appearanceInfo(device: String) -> Self {
        deviceOperation(["device", "info", "appearance"], device: device)
    }

    /// `device info audio`: the current output and input devices and volume.
    public func audioInfo(device: String) -> Self {
        deviceOperation(["device", "info", "audio"], device: device)
    }

    /// `device info authListing`: the identifiers needed to AuthList the device with TATSU.
    public func authListing(device: String) -> Self {
        deviceOperation(["device", "info", "authListing"], device: device)
    }

    /// `device info ddiServices`: the developer disk image services on the device.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - autoMountDDIs: Check and update the mounted DDI first (`--auto-mount-ddis` /
    ///     `--no-auto-mount-ddis`); `nil` leaves devicectl's default, which does. **Mutating** unless `false`.
    public func ddiServices(device: String, autoMountDDIs: Bool? = nil) -> Self {
        var values = ArgumentList()
        values.toggle("auto-mount-ddis", autoMountDDIs)
        return deviceOperation(["device", "info", "ddiServices"], device: device, values.arguments)
    }

    /// `device info lockState`: whether the device is locked. Does nothing for macOS.
    public func lockState(device: String) -> Self {
        deviceOperation(["device", "info", "lockState"], device: device)
    }

    /// `device info mountpoint`: the host path of the device's data folder, mounting the file system if needed.
    public func mountpoint(device: String) -> Self {
        deviceOperation(["device", "info", "mountpoint"], device: device)
    }

    /// `device info standby`: whether StandBy is showing.
    public func standbyInfo(device: String) -> Self {
        deviceOperation(["device", "info", "standby"], device: device)
    }

    /// `device info voiceover`: whether VoiceOver is enabled.
    public func voiceOverInfo(device: String) -> Self {
        deviceOperation(["device", "info", "voiceover"], device: device)
    }
}
