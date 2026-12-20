import Foundation
internal import WrapperSupport

// `device profile` and `device pairings`.
extension DeviceCtl {
    // MARK: - Profiles

    /// `device profile install --device=<device> [<options>] -- <paths>`: installs provisioning
    /// (`.mobileprovision`) or configuration (`.mobileconfig`) profiles in one batch. Each is
    /// validated first.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - paths: The profiles on the host.
    ///   - type: Forces the type (`--type`); devicectl detects it from the file extension otherwise.
    ///   - replaceExisting: Replace a profile with the same identifier (`--replace-existing` /
    ///     `--no-replace-existing`); `nil` leaves devicectl's default, which replaces.
    public func installProfiles(
        device: String,
        paths: [String],
        type: DeviceCtlProfileType? = nil,
        replaceExisting: Bool? = nil
    ) -> Self {
        var values = ArgumentList()
        values.attach("--type", type?.rawValue)
        values.toggle("replace-existing", replaceExisting)
        return deviceOperation(["device", "profile", "install"], device: device, values.arguments, positionals: paths)
    }

    /// `device profile list`.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - type: Lists only profiles of this type (`--type`).
    ///   - filter: Row filtering and column options.
    public func listProfiles(
        device: String,
        type: DeviceCtlProfileType? = nil,
        filter: DeviceCtlFilterOptions = DeviceCtlFilterOptions()
    ) -> Self {
        var values = ArgumentList()
        values.attach("--type", type?.rawValue)
        values.append(contentsOf: filter.arguments)
        return deviceOperation(["device", "profile", "list"], device: device, values.arguments)
    }

    /// `device profile remove --device=<device> [<options>] -- <identifiers>`.
    ///
    /// **Mutating**.
    ///
    /// - Parameters:
    ///   - device: The device's identifier, ECID, serial number, UDID, name, or DNS name.
    ///   - identifiers: Provisioning profile UUIDs or configuration profile payload identifiers.
    ///   - type: devicectl infers it from the identifier format when `nil` (`--type`).
    ///   - forceRemoval: Succeed even when the profile is not on the device (`--force-removal`).
    public func removeProfiles(
        device: String,
        identifiers: [String],
        type: DeviceCtlProfileType? = nil,
        forceRemoval: Bool = false
    ) -> Self {
        var values = ArgumentList()
        values.attach("--type", type?.rawValue)
        values.flag("--force-removal", forceRemoval)
        return deviceOperation(["device", "profile", "remove"], device: device, values.arguments, positionals: identifiers)
    }

    /// `device profile validate [--type=<type>] -- <paths>`: checks profiles without installing
    /// them. Local; needs no device.
    public func validateProfiles(_ paths: [String], type: DeviceCtlProfileType? = nil) -> Self {
        var values = ArgumentList(["device", "profile", "validate"])
        values.attach("--type", type?.rawValue)
        return select(values.arguments, positionals: paths)
    }

    // MARK: - Pairings

    /// `device pairings list`: the devices paired with `device`.
    public func listPairings(device: String, filter: DeviceCtlFilterOptions = DeviceCtlFilterOptions()) -> Self {
        deviceOperation(["device", "pairings", "list"], device: device, filter.arguments)
    }

    /// `device pairings pair --phone=<phone> --watch=<watch>…`: pairs a phone with one or more watches.
    ///
    /// **Mutating**.
    public func pairWatches(phone: String, watches: [String]) -> Self {
        var values = ArgumentList(["device", "pairings", "pair", "--phone=\(phone)"])
        values.attachEach("--watch", watches)
        return select(values.arguments)
    }

    /// `device pairings set-active --phone=<phone> --watch=<watch>`: makes an existing phone and
    /// watch pairing the active one.
    ///
    /// **Mutating**.
    public func setActivePairing(phone: String, watch: String) -> Self {
        select(["device", "pairings", "set-active", "--phone=\(phone)", "--watch=\(watch)"])
    }

    /// `device pairings unpair --phone=<phone> --watch=<watch>…`: unpairs a phone from one or more watches.
    ///
    /// **Mutating**.
    public func unpairWatches(phone: String, watches: [String]) -> Self {
        var values = ArgumentList(["device", "pairings", "unpair", "--phone=\(phone)"])
        values.attachEach("--watch", watches)
        return select(values.arguments)
    }
}
