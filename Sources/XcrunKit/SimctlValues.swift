import Foundation
internal import WrapperSupport

// MARK: - Inventory

/// What `simctl list` limits its output to.
public enum SimctlListTarget: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `devices`.
    case devices
    /// `devicetypes`.
    case deviceTypes = "devicetypes"
    /// `runtimes`.
    case runtimes
    /// `pairs`: watch and phone pairs.
    case pairs
}

/// Where `simctl list`, `runtime list`, and `runtime match list` write their JSON instead of
/// standard output.
///
/// simctl only honors these flags together with `-j` / `--json`, so an operation given a
/// destination passes that flag too. Standard output is then left empty.
public enum SimctlJSONDestination: Sendable, Equatable, Hashable {
    /// `--json-fd=<fd>`: a file descriptor open in the simctl process.
    case fileDescriptor(Int)
    /// `--json-output=<path>`: a file, created or overwritten.
    case file(path: String)

    /// The flag this value renders.
    public var arguments: [String] {
        switch self {
        case .fileDescriptor(let descriptor): ["--json-fd=\(descriptor)"]
        case .file(let path): ["--json-output=\(path)"]
        }
    }
}

// MARK: - Processes

/// The architecture `simctl boot`, `launch`, and `spawn` run a universal binary as (`--arch`).
public enum SimctlArchitecture: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `arm64`.
    case arm64
    /// `x86_64`.
    case x64 = "x86_64"
}

/// Where `simctl launch` sends the launched app's standard output and standard error.
public enum SimctlLaunchOutput: Sendable, Equatable, Hashable {
    /// `--console`: blocks and prints the app's output to the command's own until the app exits.
    /// simctl passes the signals it receives through to the app.
    case console
    /// `--console-pty`: like ``console``, through a pseudo-terminal.
    case consolePTY
    /// `--stdout=<path>` and `--stderr=<path>`: redirects the app's streams to files. A `nil` path
    /// leaves that stream alone.
    case files(stdout: String? = nil, stderr: String? = nil)

    /// The flags this value renders.
    public var arguments: [String] {
        switch self {
        case .console:
            return ["--console"]
        case .consolePTY:
            return ["--console-pty"]
        case .files(let stdout, let stderr):
            var args = ArgumentList()
            args.equalsOption("--stdout", stdout)
            args.equalsOption("--stderr", stderr)
            return args.arguments
        }
    }
}

// MARK: - Privacy

/// What `simctl privacy` does to a permission, and for which app.
///
/// simctl requires a bundle identifier for `grant` and `revoke`, so those actions carry one;
/// `reset` takes one only to limit the reset to a single app.
public enum SimctlPrivacyAction: Sendable, Equatable, Hashable {
    /// `grant <service> <bundle id>`: grant access without prompting.
    case grant(bundleID: String)
    /// `revoke <service> <bundle id>`: deny all use of the service.
    case revoke(bundleID: String)
    /// `reset <service> [bundle id]`: prompt again on next use, for one app or, when `bundleID`
    /// is `nil`, for every app.
    case reset(bundleID: String? = nil)

    /// The action name simctl expects: `grant`, `revoke`, or `reset`.
    public var name: String {
        switch self {
        case .grant: "grant"
        case .revoke: "revoke"
        case .reset: "reset"
        }
    }

    /// The bundle identifier the action applies to, or `nil` for a reset of every app.
    public var bundleID: String? {
        switch self {
        case .grant(let bundleID), .revoke(let bundleID): bundleID
        case .reset(let bundleID): bundleID
        }
    }
}

/// A service `simctl privacy` controls access to.
///
/// The set grows with Xcode releases, so this is an open type: use ``init(_:)`` for a service the
/// static members do not list.
public struct SimctlPrivacyService: Sendable, Equatable, Hashable {
    /// The service name passed to `simctl privacy`.
    public let rawValue: String

    /// Creates a service from the name `simctl privacy` expects.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `all`: every service.
    public static let all = Self("all")
    /// `calendar`.
    public static let calendar = Self("calendar")
    /// `contacts-limited`: basic contact info.
    public static let contactsLimited = Self("contacts-limited")
    /// `contacts`: full contact details.
    public static let contacts = Self("contacts")
    /// `location`: location services while the app is in use.
    public static let location = Self("location")
    /// `location-always`: location services at all times.
    public static let locationAlways = Self("location-always")
    /// `photos-add`: adding photos to the photo library.
    public static let photosAdd = Self("photos-add")
    /// `photos`: full access to the photo library.
    public static let photos = Self("photos")
    /// `media-library`.
    public static let mediaLibrary = Self("media-library")
    /// `microphone`.
    public static let microphone = Self("microphone")
    /// `motion`: motion and fitness data.
    public static let motion = Self("motion")
    /// `reminders`.
    public static let reminders = Self("reminders")
    /// `siri`.
    public static let siri = Self("siri")
}

// MARK: - Location

/// A latitude and longitude, rendered as the `<lat>,<lon>` pair `simctl location` expects.
public struct SimctlCoordinate: Sendable, Equatable, Hashable {
    /// Degrees of latitude.
    public var latitude: Double
    /// Degrees of longitude.
    public var longitude: Double

    /// Creates a coordinate.
    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    /// The `<lat>,<lon>` argument, in fixed notation with `.` as the decimal separator.
    public var argument: String {
        "\(fixedNotation(latitude)),\(fixedNotation(longitude))"
    }
}

/// How often `simctl location start` issues updates along a route.
public enum SimctlLocationPacing: Sendable, Equatable, Hashable {
    /// `--distance=<meters>`: an update after every `meters` travelled.
    case distance(meters: Double)
    /// `--interval=<seconds>`: an update every `seconds`.
    case interval(seconds: Double)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .distance(let meters): ["--distance=\(fixedNotation(meters))"]
        case .interval(let seconds): ["--interval=\(fixedNotation(seconds))"]
        }
    }
}

/// An action of `simctl location`. ``Simctl/custom(_:)`` selects one this type does not model.
public enum SimctlLocationAction: Sendable, Equatable, Hashable {
    /// `list`: the available simulation scenarios.
    case list
    /// `clear`: stops any running scenario and clears the simulated location.
    case clear
    /// `set <lat>,<lon>`: a fixed location.
    case set(SimctlCoordinate)
    /// `run <scenario>`: a scenario named by `list`.
    case run(scenario: String)
    /// `start [--speed=<m/s>] [--distance=<m> | --interval=<s>] <lat>,<lon> <lat>,<lon>…`: moves along
    /// waypoints, interpolating between them. simctl needs at least two waypoints, uses 20 m/s when
    /// `speed` is `nil`, and updates every second when `pacing` is `nil`.
    case start(waypoints: [SimctlCoordinate], speed: Double? = nil, pacing: SimctlLocationPacing? = nil)
    /// `start [--speed=<m/s>] [--distance=<m> | --interval=<s>] -`: like ``start(waypoints:speed:pacing:)``,
    /// reading the waypoints from standard input, one `<lat>,<lon>` per line.
    case startFromStdin(speed: Double? = nil, pacing: SimctlLocationPacing? = nil)

    /// The arguments after `simctl location <device>`.
    public var arguments: [String] {
        switch self {
        case .list:
            return ["list"]
        case .clear:
            return ["clear"]
        case .set(let coordinate):
            return ["set", coordinate.argument]
        case .run(let scenario):
            return ["run", scenario]
        case .start(let waypoints, let speed, let pacing):
            var args = ArgumentList(["start"])
            args.equalsOption("--speed", speed.map(fixedNotation))
            args.append(contentsOf: pacing?.arguments ?? [])
            args.append(contentsOf: waypoints.map(\.argument))
            return args.arguments
        case .startFromStdin(let speed, let pacing):
            var args = ArgumentList(["start"])
            args.equalsOption("--speed", speed.map(fixedNotation))
            args.append(contentsOf: pacing?.arguments ?? [])
            args.append("-")
            return args.arguments
        }
    }
}

// MARK: - App containers

/// The container `simctl get_app_container` prints the path of.
public enum SimctlAppContainer: Sendable, Equatable, Hashable {
    /// `app`: the `.app` bundle (simctl's default).
    case app
    /// `data`: the application's data container.
    case data
    /// `groups`: every App Group container.
    case groups
    /// One App Group container, by its group identifier.
    case group(String)

    /// The argument this value renders.
    public var argument: String {
        switch self {
        case .app: "app"
        case .data: "data"
        case .groups: "groups"
        case .group(let identifier): identifier
        }
    }
}

// MARK: - Status bar

/// A data network for `simctl status_bar override --dataNetwork`.
public enum SimctlStatusBarDataNetwork: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `hide`.
    case hide
    /// `wifi`.
    case wifi
    /// `3g`.
    case threeG = "3g"
    /// `4g`.
    case fourG = "4g"
    /// `lte`.
    case lte
    /// `lte-a`.
    case lteA = "lte-a"
    /// `lte+`.
    case ltePlus = "lte+"
    /// `5g`.
    case fiveG = "5g"
    /// `5g+`.
    case fiveGPlus = "5g+"
    /// `5g-uwb`.
    case fiveGUWB = "5g-uwb"
    /// `5g-uc`.
    case fiveGUC = "5g-uc"
}

/// A Wi-Fi mode for `simctl status_bar override --wifiMode`.
public enum SimctlStatusBarWiFiMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `searching`.
    case searching
    /// `failed`.
    case failed
    /// `active`.
    case active
}

/// A cellular mode for `simctl status_bar override --cellularMode`.
public enum SimctlStatusBarCellularMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `notSupported`.
    case notSupported
    /// `searching`.
    case searching
    /// `failed`.
    case failed
    /// `active`.
    case active
}

/// A battery state for `simctl status_bar override --batteryState`.
public enum SimctlStatusBarBatteryState: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `charging`.
    case charging
    /// `charged`.
    case charged
    /// `discharging`.
    case discharging
}

/// The values `simctl status_bar override` can set. Each `nil` field is left alone; simctl requires
/// at least one.
public struct SimctlStatusBarOverride: Sendable, Equatable, Hashable {
    /// `--time <string>`: a fixed time; a valid ISO date string also sets the date.
    public var time: String?
    /// `--dataNetwork <type>`.
    public var dataNetwork: SimctlStatusBarDataNetwork?
    /// `--wifiMode <mode>`.
    public var wifiMode: SimctlStatusBarWiFiMode?
    /// `--wifiBars <int>`, 0 to 3.
    public var wifiBars: Int?
    /// `--cellularMode <mode>`.
    public var cellularMode: SimctlStatusBarCellularMode?
    /// `--cellularBars <int>`, 0 to 4.
    public var cellularBars: Int?
    /// `--operatorName <string>`: the carrier name; an empty string clears it.
    public var operatorName: String?
    /// `--batteryState <state>`.
    public var batteryState: SimctlStatusBarBatteryState?
    /// `--batteryLevel <int>`, 0 to 100.
    public var batteryLevel: Int?

    /// Creates a set of status bar overrides.
    public init(
        time: String? = nil,
        dataNetwork: SimctlStatusBarDataNetwork? = nil,
        wifiMode: SimctlStatusBarWiFiMode? = nil,
        wifiBars: Int? = nil,
        cellularMode: SimctlStatusBarCellularMode? = nil,
        cellularBars: Int? = nil,
        operatorName: String? = nil,
        batteryState: SimctlStatusBarBatteryState? = nil,
        batteryLevel: Int? = nil
    ) {
        self.time = time
        self.dataNetwork = dataNetwork
        self.wifiMode = wifiMode
        self.wifiBars = wifiBars
        self.cellularMode = cellularMode
        self.cellularBars = cellularBars
        self.operatorName = operatorName
        self.batteryState = batteryState
        self.batteryLevel = batteryLevel
    }

    /// The flags after `status_bar <device> override`, in a fixed order.
    public var arguments: [String] {
        var args = ArgumentList()
        args.option("--time", time)
        args.option("--dataNetwork", dataNetwork?.rawValue)
        args.option("--wifiMode", wifiMode?.rawValue)
        args.option("--wifiBars", wifiBars)
        args.option("--cellularMode", cellularMode?.rawValue)
        args.option("--cellularBars", cellularBars)
        args.option("--operatorName", operatorName)
        args.option("--batteryState", batteryState?.rawValue)
        args.option("--batteryLevel", batteryLevel)
        return args.arguments
    }
}

/// An operation of `simctl status_bar`.
public enum SimctlStatusBarAction: Sendable, Equatable, Hashable {
    /// `list`: the existing overrides.
    case list
    /// `clear`: removes every override.
    case clear
    /// `override <flags>`: sets override values.
    case override(SimctlStatusBarOverride)

    /// The arguments after `simctl status_bar <device>`.
    public var arguments: [String] {
        switch self {
        case .list: ["list"]
        case .clear: ["clear"]
        case .override(let values): ["override"] + values.arguments
        }
    }
}

// MARK: - UI

/// An interface style for `simctl ui <device> appearance`.
public enum SimctlAppearance: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `light`.
    case light
    /// `dark`.
    case dark
}

/// A preferred content size category for `simctl ui <device> content_size`.
public enum SimctlContentSize: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `extra-small`.
    case extraSmall = "extra-small"
    /// `small`.
    case small
    /// `medium`.
    case medium
    /// `large`.
    case large
    /// `extra-large`.
    case extraLarge = "extra-large"
    /// `extra-extra-large`.
    case extraExtraLarge = "extra-extra-large"
    /// `extra-extra-extra-large`.
    case extraExtraExtraLarge = "extra-extra-extra-large"
    /// `accessibility-medium`.
    case accessibilityMedium = "accessibility-medium"
    /// `accessibility-large`.
    case accessibilityLarge = "accessibility-large"
    /// `accessibility-extra-large`.
    case accessibilityExtraLarge = "accessibility-extra-large"
    /// `accessibility-extra-extra-large`.
    case accessibilityExtraExtraLarge = "accessibility-extra-extra-large"
    /// `accessibility-extra-extra-extra-large`.
    case accessibilityExtraExtraExtraLarge = "accessibility-extra-extra-extra-large"
}

/// An option of `simctl ui`. A `nil` payload reads the current value instead of setting one.
public enum SimctlUIOption: Sendable, Equatable, Hashable {
    /// `appearance [light | dark]`.
    case appearance(SimctlAppearance? = nil)
    /// `increase_contrast [enabled | disabled]`.
    case increaseContrast(Bool? = nil)
    /// `content_size [<size>]`.
    case contentSize(SimctlContentSize? = nil)
    /// `content_size increment`: one category larger than the current one.
    case incrementContentSize
    /// `content_size decrement`: one category smaller than the current one.
    case decrementContentSize

    /// The arguments after `simctl ui <device>`.
    public var arguments: [String] {
        switch self {
        case .appearance(let style):
            return ["appearance"] + (style.map { [$0.rawValue] } ?? [])
        case .increaseContrast(let enabled):
            return ["increase_contrast"] + (enabled.map { [$0 ? "enabled" : "disabled"] } ?? [])
        case .contentSize(let size):
            return ["content_size"] + (size.map { [$0.rawValue] } ?? [])
        case .incrementContentSize:
            return ["content_size", "increment"]
        case .decrementContentSize:
            return ["content_size", "decrement"]
        }
    }
}

// MARK: - Keychain

/// An action of `simctl keychain`.
public enum SimctlKeychainAction: Sendable, Equatable, Hashable {
    /// `add-root-cert <path>`: adds a certificate to the trusted root store.
    case addRootCert(path: String)
    /// `add-cert <path>`: adds a certificate to the keychain.
    case addCert(path: String)
    /// `reset`: resets the keychain.
    case reset

    /// The arguments after `simctl keychain <device>`.
    public var arguments: [String] {
        switch self {
        case .addRootCert(let path): ["add-root-cert", path]
        case .addCert(let path): ["add-cert", path]
        case .reset: ["reset"]
        }
    }
}

// MARK: - Runtimes

/// Which runtimes `simctl runtime delete` removes.
public enum SimctlRuntimeDeleteTarget: Sendable, Equatable, Hashable {
    /// One runtime, by identifier.
    case identifier(String)
    /// `all`: every runtime image.
    case all
    /// `--notUsedSinceDays <days>`: images not used within the past `days` days.
    case notUsedSinceDays(Int)
    /// `--unusable`: images marked unusable.
    case unusable
    /// `--outdated`: runtimes that have a newer version with the same runtime identifier.
    case outdated

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .identifier(let identifier): [identifier]
        case .all: ["all"]
        case .notUsedSinceDays(let days): ["--notUsedSinceDays", String(days)]
        case .unusable: ["--unusable"]
        case .outdated: ["--outdated"]
        }
    }
}

/// An operation of `simctl runtime`. ``Simctl/custom(_:)`` selects one this type does not model.
public enum SimctlRuntimeOperation: Sendable, Equatable, Hashable {
    /// **Mutating**: `add <path> [--move] [--async]`: adds a runtime disk image. `move` removes the
    /// original file after a successful add; `async` prints the new image's UUID and returns without
    /// waiting.
    case add(path: String, move: Bool = false, async: Bool = false)
    /// **Mutating**: `delete <target> [--dry-run] [--keep-asset]`: deletes runtimes. `dryRun` only
    /// prints what would be deleted; `keepAsset` keeps the associated mobile asset.
    case delete(SimctlRuntimeDeleteTarget, dryRun: Bool = false, keepAsset: Bool = false)
    /// **Mutating**: `unmount <identifier>`: unmounts a runtime disk image without deleting it.
    case unmount(identifier: String)
    /// `verify [--strict] <identifier>`: re-checks what authenticates a runtime. `strict` also exits
    /// non-zero for "Not Applicable".
    case verify(identifier: String, strict: Bool = false)
    /// `list [-v] [-j] [--json-fd=<fd> | --json-output=<path>]`: the runtime disk images.
    /// `jsonOutput` writes the JSON there instead of stdout and passes `-j` as well.
    case list(verbose: Bool = false, json: Bool = false, jsonOutput: SimctlJSONDestination? = nil)
    /// **Mutating**: `scan-and-mount`: adds orphaned runtimes found in runtime storage.
    case scanAndMount
    /// `match list [-v] [-j] [--json-fd=<fd> | --json-output=<path>]`: the SDK build to runtime
    /// build mapping rules for the selected Xcode. `jsonOutput` writes the JSON there instead of
    /// stdout and passes `-j` as well.
    case matchList(verbose: Bool = false, json: Bool = false, jsonOutput: SimctlJSONDestination? = nil)
    /// **Mutating**: `match set <sdk> (<runtime build> | --default) [--sdkBuild <build>]`: overrides
    /// the SDK to runtime build mapping. A `nil` `runtimeBuild` passes `--default`, clearing the
    /// override.
    case matchSet(sdk: String, runtimeBuild: String?, sdkBuild: String? = nil)
    /// **Mutating**: `dyld_shared_cache update (<runtime> | --all) [--force]`. A `nil` `runtime`
    /// passes `--all`.
    case updateDyldSharedCache(runtime: String?, force: Bool = false)
    /// **Mutating**: `dyld_shared_cache remove (<runtime> | --all)`. A `nil` `runtime` passes `--all`.
    case removeDyldSharedCache(runtime: String?)

    /// The arguments after `simctl runtime`.
    public var arguments: [String] {
        var args = ArgumentList()
        switch self {
        case .add(let path, let move, let isAsync):
            args.append(contentsOf: ["add", path])
            args.flag("--move", move)
            args.flag("--async", isAsync)
        case .delete(let target, let dryRun, let keepAsset):
            args.append("delete")
            args.append(contentsOf: target.arguments)
            args.flag("--dry-run", dryRun)
            args.flag("--keep-asset", keepAsset)
        case .unmount(let identifier):
            args.append(contentsOf: ["unmount", identifier])
        case .verify(let identifier, let strict):
            args.append("verify")
            args.flag("--strict", strict)
            args.append(identifier)
        case .list(let verbose, let json, let jsonOutput):
            args.append("list")
            args.flag("-v", verbose)
            args.flag("-j", json || jsonOutput != nil)
            args.append(contentsOf: jsonOutput?.arguments ?? [])
        case .scanAndMount:
            args.append("scan-and-mount")
        case .matchList(let verbose, let json, let jsonOutput):
            args.append(contentsOf: ["match", "list"])
            args.flag("-v", verbose)
            args.flag("-j", json || jsonOutput != nil)
            args.append(contentsOf: jsonOutput?.arguments ?? [])
        case .matchSet(let sdk, let runtimeBuild, let sdkBuild):
            args.append(contentsOf: ["match", "set", sdk, runtimeBuild ?? "--default"])
            args.option("--sdkBuild", sdkBuild)
        case .updateDyldSharedCache(let runtime, let force):
            args.append(contentsOf: ["dyld_shared_cache", "update", runtime ?? "--all"])
            args.flag("--force", force)
        case .removeDyldSharedCache(let runtime):
            args.append(contentsOf: ["dyld_shared_cache", "remove", runtime ?? "--all"])
        }
        return args.arguments
    }
}

/// An action of `simctl personalization`, which manages the personalization manifests that let
/// simulator runtimes mount as cryptexes. Every action changes host-wide runtime state.
/// ``Simctl/custom(_:)`` selects one this type does not model.
public enum SimctlPersonalizationAction: Sendable, Equatable, Hashable {
    /// **Mutating**: `personalize <identifier>`: personalizes a runtime, generating a new
    /// personalization manifest.
    case personalize(identifier: String)
    /// **Mutating**: `remove-manifest <identifier>`: removes a runtime's personalization manifest.
    case removeManifest(identifier: String)
    /// **Mutating**: `remove-all-manifests`: removes every personalization manifest.
    case removeAllManifests
    /// **Mutating**: `remove-personalization <identifier>`: removes a runtime's personalization and
    /// remounts it.
    case removePersonalization(identifier: String)
    /// **Mutating**: `revoke-manifests`: revokes the personalization manifests, so every runtime
    /// cryptex mount must be personalized again.
    case revokeManifests
    /// **Mutating**: `scan-and-personalize`: finds runtimes whose personalization manifests need
    /// updating, updates them, and remounts the runtimes as cryptexes.
    case scanAndPersonalize

    /// The arguments after `simctl personalization`.
    public var arguments: [String] {
        switch self {
        case .personalize(let identifier): ["personalize", identifier]
        case .removeManifest(let identifier): ["remove-manifest", identifier]
        case .removeAllManifests: ["remove-all-manifests"]
        case .removePersonalization(let identifier): ["remove-personalization", identifier]
        case .revokeManifests: ["revoke-manifests"]
        case .scanAndPersonalize: ["scan-and-personalize"]
        }
    }
}

// MARK: - IO

/// A video codec for `simctl io recordVideo --codec`.
public enum SimctlVideoCodec: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `h264`.
    case h264
    /// `hevc` (simctl's default).
    case hevc
}

/// How `simctl io` treats the mask of a non-rectangular display.
public enum SimctlMaskPolicy: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ignored`: the unmasked framebuffer is saved.
    case ignored
    /// `alpha`: premultiplied alpha for screenshots; rendered black for recordings.
    case alpha
    /// `black`: the mask is rendered black.
    case black
}

/// An image format for `simctl io screenshot --type`.
public enum SimctlScreenshotType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `png` (simctl's default).
    case png
    /// `tiff`.
    case tiff
    /// `bmp`.
    case bmp
    /// `gif`.
    case gif
    /// `jpeg`.
    case jpeg
}

/// A subcommand of `simctl io <device> screenConfig`, which changes a screen of the device.
public enum SimctlScreenConfigOperation: Sendable, Equatable, Hashable {
    /// **Mutating**: `power on` or `power off`: sets the screen's power state.
    case power(Bool)
    /// **Mutating**: `geometry <width>x<height>[@<scale>]`: changes the screen's geometry. The size
    /// must be compatible with the screen's current mode; a `scale` selects a mode with that scale
    /// factor.
    case geometry(width: Int, height: Int, scale: Double? = nil)

    /// The arguments after `screenConfig [--display=<display>]`.
    public var arguments: [String] {
        switch self {
        case .power(let enabled):
            return ["power", enabled ? "on" : "off"]
        case .geometry(let width, let height, let scale):
            let size = "\(width)x\(height)"
            return ["geometry", scale.map { "\(size)@\(fixedNotation($0))" } ?? size]
        }
    }
}

/// An operation of `simctl io`. ``Simctl/custom(_:)`` selects one this type does not model.
///
/// `display` takes a screen ID, name, device name, UUID, or the `internal` / `external` alias;
/// `enumerate` lists them.
public enum SimctlIOOperation: Sendable, Equatable, Hashable {
    /// `enumerate [--poll]`: lists the IO ports and descriptor states.
    case enumerate(poll: Bool = false)
    /// `poll`: polls the IO ports for events. Runs until interrupted.
    case poll
    /// `recordVideo [--codec=<codec>] [--display=<display>] [--mask=<policy>] [--force] <path>`:
    /// records the display to a QuickTime movie until the process receives `SIGINT`. `force`
    /// overwrites an existing file.
    case recordVideo(
        path: String,
        codec: SimctlVideoCodec? = nil,
        display: String? = nil,
        mask: SimctlMaskPolicy? = nil,
        force: Bool = false
    )
    /// `screenshot [--type=<type>] [--display=<display>] [--mask=<policy>] <path>`: saves a
    /// screenshot; `-` writes it to stdout.
    case screenshot(path: String, type: SimctlScreenshotType? = nil, display: String? = nil, mask: SimctlMaskPolicy? = nil)
    /// **Mutating**: `screenConfig [--display=<display>] <operation>`: manages the device's screen
    /// configuration. simctl requires `display` when it cannot pick a single default display.
    case screenConfig(SimctlScreenConfigOperation, display: String? = nil)

    /// The arguments after `simctl io <device>`.
    public var arguments: [String] {
        switch self {
        case .enumerate(let poll):
            return ["enumerate"] + flag("--poll", poll)
        case .poll:
            return ["poll"]
        case .recordVideo(let path, let codec, let display, let mask, let force):
            var args = ArgumentList(["recordVideo"])
            args.equalsOption("--codec", codec?.rawValue)
            args.equalsOption("--display", display)
            args.equalsOption("--mask", mask?.rawValue)
            args.flag("--force", force)
            args.append(path)
            return args.arguments
        case .screenshot(let path, let type, let display, let mask):
            var args = ArgumentList(["screenshot"])
            args.equalsOption("--type", type?.rawValue)
            args.equalsOption("--display", display)
            args.equalsOption("--mask", mask?.rawValue)
            args.append(path)
            return args.arguments
        case .screenConfig(let operation, let display):
            var args = ArgumentList(["screenConfig"])
            args.equalsOption("--display", display)
            args.append(contentsOf: operation.arguments)
            return args.arguments
        }
    }
}
