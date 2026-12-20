import Foundation
internal import WrapperSupport

// `device pasteboard` and `device notification`.
extension DeviceCtl {
    // MARK: - Pasteboard

    /// `device pasteboard copy`: puts data on the device pasteboard. Without `files`, devicectl reads
    /// UTF-8 text from stdin and writes it under the plain-text types.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - type: One UTI for non-text data (`--type`); each file becomes its own pasteboard item.
    ///   - files: Host files to read instead of stdin, one `--file` each.
    ///   - devicePasteboard: The device pasteboard's name (`--device-pasteboard`); devicectl
    ///     defaults to `general`.
    public func pasteboardCopy(device: String, type: String? = nil, files: [String] = [], devicePasteboard: String? = nil) -> Self {
        var values = ArgumentList()
        values.attach("--type", type)
        values.attachEach("--file", files)
        values.attach("--device-pasteboard", devicePasteboard)
        return deviceOperation(["device", "pasteboard", "copy"], device: device, values.arguments)
    }

    /// `device pasteboard paste`: writes the pasteboard contents to stdout, so ``jsonOutput(_:)`` must
    /// be a file path rather than `-`.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - type: The UTI to extract (`--type`); without it devicectl looks for text.
    ///   - item: The zero-based pasteboard item (`--item`); devicectl defaults to the first.
    ///   - devicePasteboard: The device pasteboard's name (`--device-pasteboard`); devicectl
    ///     defaults to `general`.
    public func pasteboardPaste(device: String, type: String? = nil, item: Int? = nil, devicePasteboard: String? = nil) -> Self {
        var values = ArgumentList()
        values.attach("--type", type)
        values.attach("--item", item)
        values.attach("--device-pasteboard", devicePasteboard)
        return deviceOperation(["device", "pasteboard", "paste"], device: device, values.arguments)
    }

    /// `device pasteboard info`: every item and flavor with its type and size, transferring no data.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - devicePasteboard: The device pasteboard's name (`--device-pasteboard`); devicectl
    ///     defaults to `general`.
    public func pasteboardInfo(device: String, devicePasteboard: String? = nil) -> Self {
        var values = ArgumentList()
        values.attach("--device-pasteboard", devicePasteboard)
        return deviceOperation(["device", "pasteboard", "info"], device: device, values.arguments)
    }

    /// `device pasteboard monitor`: reports pasteboard changes until the session times out.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - sessionTimeout: Seconds to monitor (`--session-timeout`); devicectl defaults to 300 and
    ///     requires it to be under ``deviceTimeout(seconds:)``.
    ///   - devicePasteboard: The device pasteboard's name (`--device-pasteboard`); devicectl
    ///     defaults to `general`.
    public func pasteboardMonitor(device: String, sessionTimeout: Int? = nil, devicePasteboard: String? = nil) -> Self {
        var values = ArgumentList()
        values.attach("--session-timeout", sessionTimeout)
        values.attach("--device-pasteboard", devicePasteboard)
        return deviceOperation(["device", "pasteboard", "monitor"], device: device, values.arguments)
    }

    /// `device pasteboard transfer to`: copies the host pasteboard to the device.
    ///
    /// **Mutating**.
    public func pasteboardTransferToDevice(device: String, options: DeviceCtlPasteboardTransfer = DeviceCtlPasteboardTransfer()) -> Self {
        deviceOperation(["device", "pasteboard", "transfer", "to"], device: device, options.arguments)
    }

    /// `device pasteboard transfer from`: copies the device pasteboard to the host. With a policy that
    /// produces promises, the process stays alive to fulfil them until the host pasteboard changes.
    ///
    /// **Mutating** (the host pasteboard).
    public func pasteboardTransferFromDevice(device: String, options: DeviceCtlPasteboardTransfer = DeviceCtlPasteboardTransfer()) -> Self {
        deviceOperation(["device", "pasteboard", "transfer", "from"], device: device, options.arguments)
    }

    /// `device pasteboard sync-with-host`: keeps both pasteboards in sync until the session times out.
    ///
    /// **Mutating**.
    public func pasteboardSyncWithHost(device: String, options: DeviceCtlPasteboardSync = DeviceCtlPasteboardSync()) -> Self {
        deviceOperation(["device", "pasteboard", "sync-with-host"], device: device, options.arguments)
    }

    // MARK: - Darwin notifications

    /// `device notification post`: posts Darwin notifications, one `--name` each.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - names: The notification names to post, one `--name` each.
    public func postNotifications(device: String, names: [String]) -> Self {
        var values = ArgumentList()
        values.attachEach("--name", names)
        return deviceOperation(["device", "notification", "post"], device: device, values.arguments)
    }

    /// `device notification observe`: waits for Darwin notifications, one `--name` each, until the
    /// session times out.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - names: The notification names to observe, one `--name` each.
    ///   - sessionTimeout: Seconds to wait (`--session-timeout`); devicectl defaults to 300
    ///     and requires it to be under ``deviceTimeout(seconds:)``.
    public func observeNotifications(device: String, names: [String], sessionTimeout: Int? = nil) -> Self {
        var values = ArgumentList()
        values.attachEach("--name", names)
        values.attach("--session-timeout", sessionTimeout)
        return deviceOperation(["device", "notification", "observe"], device: device, values.arguments)
    }
}
