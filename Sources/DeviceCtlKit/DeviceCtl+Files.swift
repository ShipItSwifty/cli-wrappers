import Foundation
internal import WrapperSupport

// `device copy` and `device capture`: moving files and screen contents between host and device.
extension DeviceCtl {
    // MARK: - Copy

    /// `device copy to`: copies files or directories to the device, skipping unmodified files.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - sources: Host paths to transfer, one `--source` each. An empty list builds an argv
    ///     devicectl rejects.
    ///   - domain: The device file domain and its identifier.
    ///   - destination: The device location, relative to the domain (`--destination`).
    ///   - options: The target user and whether to remove existing content.
    public func copyToDevice(
        device: String,
        sources: [String],
        domain: DeviceCtlFileDomain,
        destination: String? = nil,
        options: DeviceCtlCopyOptions = DeviceCtlCopyOptions()
    ) -> Self {
        var values = ArgumentList()
        values.attachEach("--source", sources)
        values.append(contentsOf: domain.arguments)
        values.attach("--destination", destination)
        values.append(contentsOf: options.arguments)
        return deviceOperation(["device", "copy", "to"], device: device, values.arguments)
    }

    /// `device copy from`: copies a file or directory from the device.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - source: The device path, relative to the domain (`--source`).
    ///   - domain: The device file domain and its identifier.
    ///   - destination: The host location to copy to (`--destination`).
    ///   - options: The target user and whether to remove existing content.
    public func copyFromDevice(
        device: String,
        source: String,
        domain: DeviceCtlFileDomain,
        destination: String? = nil,
        options: DeviceCtlCopyOptions = DeviceCtlCopyOptions()
    ) -> Self {
        var values = ArgumentList(["--source=\(source)"])
        values.append(contentsOf: domain.arguments)
        values.attach("--destination", destination)
        values.append(contentsOf: options.arguments)
        return deviceOperation(["device", "copy", "from"], device: device, values.arguments)
    }

    // MARK: - Capture

    /// `device capture screenshot`: saves a PNG.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - destination: A `.png` path on the host.
    ///   - displayUniqueID: A display from ``displays(device:stream:)``; devicectl captures the
    ///     primary display without it.
    public func screenshot(device: String, destination: String, displayUniqueID: String? = nil) -> Self {
        var values = ArgumentList(["--destination=\(destination)"])
        values.attach("--display-unique-id", displayUniqueID)
        return deviceOperation(["device", "capture", "screenshot"], device: device, values.arguments)
    }

    /// `device capture screenrecording`: saves an MP4. Without `duration` it records until the process
    /// is interrupted, so spawn it and tear it down gracefully.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - destination: A `.mp4` path on the host.
    ///   - displayUniqueID: A display from ``displays(device:stream:)``. Only the primary display can
    ///     be recorded, which devicectl records without it.
    ///   - codec: devicectl defaults to H.264.
    ///   - maskPolicy: How to treat the device bezel; devicectl defaults to ignoring it.
    ///   - duration: Seconds to record before stopping on its own.
    ///   - wakeDisplay: Turn the display on and hold it on while recording (`--wake-display` /
    ///     `--no-wake-display`); `nil` leaves devicectl's default, which wakes it.
    public func screenRecord(
        device: String,
        destination: String,
        displayUniqueID: String? = nil,
        codec: DeviceCtlCaptureCodec? = nil,
        maskPolicy: DeviceCtlMaskPolicy? = nil,
        duration: Double? = nil,
        wakeDisplay: Bool? = nil
    ) -> Self {
        var values = ArgumentList(["--destination=\(destination)"])
        values.attach("--display-unique-id", displayUniqueID)
        values.attach("--codec", codec?.rawValue)
        values.attach("--mask-policy", maskPolicy?.rawValue)
        values.attach("--duration", duration)
        values.toggle("wake-display", wakeDisplay)
        return deviceOperation(["device", "capture", "screenrecording"], device: device, values.arguments)
    }
}
