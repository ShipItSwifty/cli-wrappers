import Foundation
internal import WrapperSupport

// Commands that describe or manage the host's view of devices: `list`, `manage`, and `diagnose`.
extension DeviceCtl {
    // MARK: - list

    /// `list devices`. Xcode 27 also lists simulators; each row's `reality` says which it is.
    public func listDevices(filter: DeviceCtlFilterOptions = DeviceCtlFilterOptions()) -> Self {
        select(["list", "devices"] + filter.arguments)
    }

    /// `list audioDevices`: the host's audio inputs and outputs, for ``audio(device:outputDevice:inputDevice:volume:)``.
    public func listAudioDevices() -> Self {
        select(["list", "audioDevices"])
    }

    /// `list plugins`: the plugins devicectl and CoreDeviceService loaded.
    public func listPlugins() -> Self {
        select(["list", "plugins"])
    }

    /// `list preferredDDI`: the developer disk image CoreDevice would use for `platform` (devicectl's
    /// examples are `iOS` and `watchOS`), or for every platform when `nil`.
    public func listPreferredDDI(platform: String? = nil) -> Self {
        var values = ArgumentList(["list", "preferredDDI"])
        values.attach("--platform", platform)
        return select(values.arguments)
    }

    // MARK: - manage

    /// `manage ddis clean`.
    ///
    /// **Mutating**: removes every developer disk image in `/Library/Developer/DeveloperDiskImages`.
    public func manageDDIsClean() -> Self {
        select(["manage", "ddis", "clean"])
    }

    /// `manage ddis update`.
    ///
    /// **Mutating**: changes the developer disk images installed on the host.
    ///
    /// - Parameters:
    ///   - sourceDirectories: Absolute paths of directories of DDIs to install, one `--source-dir` each.
    ///   - clean: Empty `/Library/Developer/DeveloperDiskImages` first (`--clean` / `--no-clean`).
    ///   - includeCoreDevice: Consider `/Library/Developer/CoreDevice/CandidateDDIs`
    ///     (`--include-coredevice` / `--no-include-coredevice`).
    ///   - includeXcode: Consider the selected Xcode's DDIs (`--include-xcode` / `--no-include-xcode`).
    public func manageDDIsUpdate(
        sourceDirectories: [String] = [],
        clean: Bool? = nil,
        includeCoreDevice: Bool? = nil,
        includeXcode: Bool? = nil
    ) -> Self {
        var values = ArgumentList(["manage", "ddis", "update"])
        values.attachEach("--source-dir", sourceDirectories)
        values.toggle("clean", clean)
        values.toggle("include-coredevice", includeCoreDevice)
        values.toggle("include-xcode", includeXcode)
        return select(values.arguments)
    }

    /// `manage loggingProfile register`.
    ///
    /// **Mutating**: registers a logging profile on the host that the user then activates in System Settings.
    public func registerLoggingProfile() -> Self {
        select(["manage", "loggingProfile", "register"])
    }

    /// `manage pair`: pairs the host with a device CoreDevice discovered.
    ///
    /// **Mutating**: may prompt on the device.
    public func pairDevice(device: String, columns: DeviceCtlColumnOptions = DeviceCtlColumnOptions()) -> Self {
        deviceOperation(["manage", "pair"], device: device, columns.arguments)
    }

    /// `manage unpair`: unpairs a manually paired device.
    ///
    /// **Mutating**.
    public func unpairDevice(device: String, columns: DeviceCtlColumnOptions = DeviceCtlColumnOptions()) -> Self {
        deviceOperation(["manage", "unpair"], device: device, columns.arguments)
    }

    // MARK: - diagnose

    /// `diagnose`: gathers host and device diagnostics into a ZIP archive. devicectl rejects
    /// `--json-output -` here.
    ///
    /// - Parameters:
    ///   - devices: The devices to gather from, one `--devices` each, by identifier, ECID, UDID, or
    ///     name. devicectl uses every known device when the list is empty.
    ///   - finder: Reveal the archive in Finder (`--finder` / `--no-finder`); pass `false` for headless runs.
    ///   - keepTempDirectory: Keep the working directory after archiving (`--keep-temp-dir`).
    ///   - archiveDestination: Where to write the ZIP (`--archive-destination`); devicectl defaults to
    ///     `devicectl_diagnose_<timestamp>.zip` in the user's temporary directory.
    ///   - archive: Pass `false` to leave the collected files uncompressed (`--archive` / `--no-archive`).
    ///   - includeHostSysdiagnose: Include the slower host sysdiagnose (`--include-host-sysdiagnose` /
    ///     `--no-include-host-sysdiagnose`).
    public func diagnose(
        devices: [String] = [],
        finder: Bool? = nil,
        keepTempDirectory: Bool = false,
        archiveDestination: String? = nil,
        archive: Bool? = nil,
        includeHostSysdiagnose: Bool? = nil
    ) -> Self {
        var values = ArgumentList(["diagnose"])
        values.attachEach("--devices", devices)
        values.toggle("finder", finder)
        values.flag("--keep-temp-dir", keepTempDirectory)
        values.attach("--archive-destination", archiveDestination)
        values.toggle("archive", archive)
        values.toggle("include-host-sysdiagnose", includeHostSysdiagnose)
        return select(values.arguments)
    }
}
