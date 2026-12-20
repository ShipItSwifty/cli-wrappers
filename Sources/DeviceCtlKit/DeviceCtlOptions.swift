import Foundation
internal import WrapperSupport

// MARK: - Table output

/// The `--columns`, `--hide-default-columns`, and `--hide-headers` options of commands that print a table.
public struct DeviceCtlColumnOptions: Sendable, Equatable, Hashable {
    /// Extra data columns, one `--columns` each; `"*"` selects every column. A value is a column
    /// title or a JSON field path.
    public var columns: [String]
    /// Prints only the ``columns`` (`--hide-default-columns`).
    public var hideDefaultColumns: Bool
    /// Omits the column headers (`--hide-headers`).
    public var hideHeaders: Bool

    /// Creates table options; the defaults add nothing to the argv.
    public init(columns: [String] = [], hideDefaultColumns: Bool = false, hideHeaders: Bool = false) {
        self.columns = columns
        self.hideDefaultColumns = hideDefaultColumns
        self.hideHeaders = hideHeaders
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attachEach("--columns", columns)
        values.flag("--hide-default-columns", hideDefaultColumns)
        values.flag("--hide-headers", hideHeaders)
        return values.arguments
    }
}

/// The filtering and column options shared by commands that list rows (`list devices`,
/// `device info apps`, `device info processes`, `device info files`, `device pairings list`,
/// `device profile list`).
public struct DeviceCtlFilterOptions: Sendable, Equatable, Hashable {
    /// A case-insensitive substring matched across every column (`--search`).
    public var search: String?
    /// An NSPredicate over column titles or JSON field paths (`--filter`).
    public var filter: String?
    /// A column title to sort by (`--sort-by`).
    public var sortBy: String?
    /// Extra columns and header options.
    public var columns: DeviceCtlColumnOptions

    /// Creates filter options; the defaults add nothing to the argv.
    public init(
        search: String? = nil,
        filter: String? = nil,
        sortBy: String? = nil,
        columns: DeviceCtlColumnOptions = DeviceCtlColumnOptions()
    ) {
        self.search = search
        self.filter = filter
        self.sortBy = sortBy
        self.columns = columns
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--search", search)
        values.attach("--filter", filter)
        values.attach("--sort-by", sortBy)
        values.append(contentsOf: columns.arguments)
        return values.arguments
    }
}

// MARK: - Files

/// A file service domain: where `device copy` and `device info files` read and write on the device.
public struct DeviceCtlFileDomain: Sendable, Equatable, Hashable {
    /// The `--domain-type` values devicectl accepts.
    public enum Kind: String, Sendable, Equatable, Hashable, CaseIterable {
        /// A private scratch directory named by the domain identifier.
        case temporary
        /// An app's data container, named by its bundle identifier.
        case appDataContainer
        /// An app group's container, named by the group identifier.
        case appGroupDataContainer
        /// The system crash logs.
        case systemCrashLogs
    }

    /// The domain type (`--domain-type`).
    public var kind: Kind
    /// Context for the domain (`--domain-identifier`): the bundle id of an app data container, an
    /// app group identifier, or a client-chosen string that names a private temporary directory.
    public var identifier: String?

    /// Creates a domain the factories below do not cover.
    public init(_ kind: Kind, identifier: String? = nil) {
        self.kind = kind
        self.identifier = identifier
    }

    /// A private scratch directory named by `identifier`.
    public static func temporary(_ identifier: String) -> Self { .init(.temporary, identifier: identifier) }
    /// An app's data container.
    public static func appData(bundleID: String) -> Self { .init(.appDataContainer, identifier: bundleID) }
    /// An app group's container.
    public static func appGroup(_ identifier: String) -> Self { .init(.appGroupDataContainer, identifier: identifier) }
    /// The system crash logs.
    public static var crashLogs: Self { .init(.systemCrashLogs) }

    /// The arguments this domain renders.
    public var arguments: [String] {
        var values = ArgumentList(["--domain-type=\(kind.rawValue)"])
        values.attach("--domain-identifier", identifier)
        return values.arguments
    }
}

/// The options `device copy to` and `device copy from` share beyond their source and domain.
public struct DeviceCtlCopyOptions: Sendable, Equatable, Hashable {
    /// The user to target; only relevant for some domains (`--user`).
    public var user: String?
    /// Remove files from the destination directory that are not in the source. Directories only
    /// (`--remove-existing-content true|false`); devicectl defaults to `false`.
    public var removeExistingContent: Bool?

    /// Creates copy options; the defaults add nothing to the argv.
    public init(user: String? = nil, removeExistingContent: Bool? = nil) {
        self.user = user
        self.removeExistingContent = removeExistingContent
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--user", user)
        values.attachTrueFalse("--remove-existing-content", removeExistingContent)
        return values.arguments
    }
}

// MARK: - Apps

/// The filters of `device info apps`. `nil` leaves devicectl's default.
public struct DeviceCtlAppListOptions: Sendable, Equatable, Hashable {
    /// App Clips (`--include-app-clips` / `--no-include-app-clips`); devicectl excludes them by default.
    public var includeAppClips: Bool?
    /// Apps that can be removed (`--include-removable-apps` / `--no-include-removable-apps`);
    /// devicectl includes them by default.
    public var includeRemovableApps: Bool?
    /// Apps that are not developer apps (`--include-default-apps` / `--no-include-default-apps`);
    /// devicectl excludes them by default.
    public var includeDefaultApps: Bool?
    /// Only apps whose data container is accessible (`--require-container-access`).
    public var requireContainerAccess: Bool
    /// The app groups of each container-accessible app (`--include-app-group-identifiers`).
    public var includeAppGroupIdentifiers: Bool
    /// The container paths of each container-accessible app (`--include-container-paths`).
    public var includeContainerPaths: Bool
    /// Every app (`--include-all-apps`); devicectl ignores the other filters when set.
    public var includeAllApps: Bool

    /// Creates app list options; the defaults add nothing to the argv.
    public init(
        includeAppClips: Bool? = nil,
        includeRemovableApps: Bool? = nil,
        includeDefaultApps: Bool? = nil,
        requireContainerAccess: Bool = false,
        includeAppGroupIdentifiers: Bool = false,
        includeContainerPaths: Bool = false,
        includeAllApps: Bool = false
    ) {
        self.includeAppClips = includeAppClips
        self.includeRemovableApps = includeRemovableApps
        self.includeDefaultApps = includeDefaultApps
        self.requireContainerAccess = requireContainerAccess
        self.includeAppGroupIdentifiers = includeAppGroupIdentifiers
        self.includeContainerPaths = includeContainerPaths
        self.includeAllApps = includeAllApps
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.toggle("include-app-clips", includeAppClips)
        values.toggle("include-removable-apps", includeRemovableApps)
        values.toggle("include-default-apps", includeDefaultApps)
        values.flag("--require-container-access", requireContainerAccess)
        values.flag("--include-app-group-identifiers", includeAppGroupIdentifiers)
        values.flag("--include-container-paths", includeContainerPaths)
        values.flag("--include-all-apps", includeAllApps)
        return values.arguments
    }
}

/// The launch options beyond those ``DeviceCtl/launch(device:bundleID:terminateExisting:console:startStopped:environment:payloadURL:options:arguments:)``
/// takes directly. `nil` and `false` leave devicectl's default.
public struct DeviceCtlLaunchOptions: Sendable, Equatable, Hashable {
    /// The user id or name to run as (`--user`).
    public var user: String?
    /// The initial working directory of the process (`--working-directory`).
    public var workingDirectory: String?
    /// The architecture slice to prefer (`--arch`).
    public var architecture: String?
    /// Whether to bring the app to the foreground (`--activate` / `--no-activate`); devicectl
    /// activates it by default. Not supported on every platform.
    public var activate: Bool?
    /// A display's unique id from `device info displays` (`--display`).
    public var display: String?
    /// The `launchServicesIdentifier` returned by `device install app`, base64-encoded
    /// (`--launch-persistent-identifier`).
    public var launchPersistentIdentifier: String?
    /// Tells the OS the app launches with ASan, TSan, or MT-ASan enabled. devicectl rejects more
    /// than one of them, so this holds at most one.
    public var sanitizer: DeviceCtlSanitizer?
    /// Tells the OS the app launches with UBSan enabled (`--ubsan-enabled`); combines with ``sanitizer``.
    public var ubsanEnabled: Bool
    /// Launches the app as if for a background content fetch (`--background-content-fetching-enabled`).
    /// The app must declare the `fetch` background mode; combine with `activate: false` to keep it
    /// in the background.
    public var backgroundContentFetchingEnabled: Bool

    /// Creates launch options; the defaults add nothing to the argv.
    public init(
        user: String? = nil,
        workingDirectory: String? = nil,
        architecture: String? = nil,
        activate: Bool? = nil,
        display: String? = nil,
        launchPersistentIdentifier: String? = nil,
        sanitizer: DeviceCtlSanitizer? = nil,
        ubsanEnabled: Bool = false,
        backgroundContentFetchingEnabled: Bool = false
    ) {
        self.user = user
        self.workingDirectory = workingDirectory
        self.architecture = architecture
        self.activate = activate
        self.display = display
        self.launchPersistentIdentifier = launchPersistentIdentifier
        self.sanitizer = sanitizer
        self.ubsanEnabled = ubsanEnabled
        self.backgroundContentFetchingEnabled = backgroundContentFetchingEnabled
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--user", user)
        values.attach("--working-directory", workingDirectory)
        values.attach("--arch", architecture)
        values.toggle("activate", activate)
        values.attach("--display", display)
        values.attach("--launch-persistent-identifier", launchPersistentIdentifier)
        values.append(contentsOf: sanitizer?.arguments ?? [])
        values.flag("--ubsan-enabled", ubsanEnabled)
        values.flag("--background-content-fetching-enabled", backgroundContentFetchingEnabled)
        return values.arguments
    }
}

/// A sanitizer an app launches with, for `device process launch`. devicectl accepts at most one of
/// these; UBSan combines with any of them through ``DeviceCtlLaunchOptions/ubsanEnabled``.
public enum DeviceCtlSanitizer: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Address Sanitizer (`--asan-enabled`).
    case asan
    /// Thread Sanitizer (`--tsan-enabled`).
    case tsan
    /// MT-ASan (`--mtasan-enabled`).
    case mtasan

    /// The flag this sanitizer renders.
    public var arguments: [String] {
        ["--\(rawValue)-enabled"]
    }
}

/// The options of `device process openURL`. `nil` and `false` leave devicectl's default.
public struct DeviceCtlOpenURLOptions: Sendable, Equatable, Hashable {
    /// Whether to bring the app to the foreground (`--activate` / `--no-activate`); devicectl
    /// activates it by default.
    public var activate: Bool?
    /// Terminates a running instance of the app first (`--terminate-existing`).
    public var terminateExisting: Bool
    /// A display's unique id from `device info displays` (`--display`).
    public var display: String?

    /// Creates openURL options; the defaults add nothing to the argv.
    public init(activate: Bool? = nil, terminateExisting: Bool = false, display: String? = nil) {
        self.activate = activate
        self.terminateExisting = terminateExisting
        self.display = display
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.toggle("activate", activate)
        values.flag("--terminate-existing", terminateExisting)
        values.attach("--display", display)
        return values.arguments
    }
}

/// The app `device info appIcon` renders the icon of.
public enum DeviceCtlAppReference: Sendable, Equatable, Hashable {
    /// An installed app's bundle identifier (`--app-bundle-id`).
    case bundleID(String)
    /// The app's path on the device (`--app-path`).
    case path(String)

    /// The arguments this reference renders.
    public var arguments: [String] {
        switch self {
        case .bundleID(let bundleID): ["--app-bundle-id=\(bundleID)"]
        case .path(let path): ["--app-path=\(path)"]
        }
    }
}

/// A signal for `device process signal --signal`: a Darwin signal name from `man signal`, or a
/// signal number.
///
/// devicectl accepts a name with its `SIG` prefix (`SIGKILL`) or a number (`9`), and rejects a name
/// without the prefix (`KILL`). The static members are the 31 signals `man signal` lists, and
/// ``all`` lists them in signal-number order. Use ``init(name:)`` to validate user input, which
/// returns the static member for a name with or without its `SIG` prefix in any case, or for a
/// number from 1 to 31. ``init(number:)`` passes a number through unchanged, and ``init(_:)`` passes
/// another name through unchanged.
///
/// ```swift
/// let signal = DeviceCtlSignal(name: "term") ?? .sigkill
/// ```
public struct DeviceCtlSignal: Sendable, Equatable, Hashable {
    /// The value passed to `--signal`, such as `SIGTERM` or `9`.
    public let rawValue: String

    /// Creates a signal from a name or number the static members do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a signal from its number, such as `9` for `SIGKILL`. The value renders the number,
    /// so it is not equal to the static member of the same signal; ``init(name:)`` returns the member.
    public init(number: Int32) {
        self.rawValue = String(number)
    }

    /// Returns the static member a user-supplied signal names, or `nil` when it names none.
    ///
    /// Accepts a name in any case, with or without its `SIG` prefix (`SIGTERM`, `sigterm`, `TERM`,
    /// `term`), or a decimal number from 1 to 31 (`15`). The result renders the `SIG` name devicectl
    /// accepts. Leading or trailing whitespace, a sign, and other names return `nil`.
    ///
    /// - Parameter name: The signal name or number to look up.
    public init?(name: String) {
        if !name.isEmpty, name.utf8.allSatisfy({ $0 >= UInt8(ascii: "0") && $0 <= UInt8(ascii: "9") }) {
            guard let number = Int(name), Self.all.indices.contains(number - 1) else { return nil }
            self = Self.all[number - 1]
            return
        }
        let uppercased = name.uppercased()
        let prefixed = uppercased.hasPrefix("SIG") ? uppercased : "SIG" + uppercased
        guard let signal = Self.all.first(where: { $0.rawValue == prefixed }) else { return nil }
        self = signal
    }

    /// `SIGHUP`: terminal line hangup.
    public static let sighup = Self("SIGHUP")
    /// `SIGINT`: interrupt program.
    public static let sigint = Self("SIGINT")
    /// `SIGQUIT`: quit program.
    public static let sigquit = Self("SIGQUIT")
    /// `SIGILL`: illegal instruction.
    public static let sigill = Self("SIGILL")
    /// `SIGTRAP`: trace trap.
    public static let sigtrap = Self("SIGTRAP")
    /// `SIGABRT`: abort program.
    public static let sigabrt = Self("SIGABRT")
    /// `SIGEMT`: emulate instruction executed.
    public static let sigemt = Self("SIGEMT")
    /// `SIGFPE`: floating-point exception.
    public static let sigfpe = Self("SIGFPE")
    /// `SIGKILL`: kill program; cannot be caught or ignored.
    public static let sigkill = Self("SIGKILL")
    /// `SIGBUS`: bus error.
    public static let sigbus = Self("SIGBUS")
    /// `SIGSEGV`: segmentation violation.
    public static let sigsegv = Self("SIGSEGV")
    /// `SIGSYS`: non-existent system call invoked.
    public static let sigsys = Self("SIGSYS")
    /// `SIGPIPE`: write on a pipe with no reader.
    public static let sigpipe = Self("SIGPIPE")
    /// `SIGALRM`: real-time timer expired.
    public static let sigalrm = Self("SIGALRM")
    /// `SIGTERM`: software termination signal.
    public static let sigterm = Self("SIGTERM")
    /// `SIGURG`: urgent condition present on socket.
    public static let sigurg = Self("SIGURG")
    /// `SIGSTOP`: stop; cannot be caught or ignored.
    public static let sigstop = Self("SIGSTOP")
    /// `SIGTSTP`: stop signal generated from keyboard.
    public static let sigtstp = Self("SIGTSTP")
    /// `SIGCONT`: continue after stop.
    public static let sigcont = Self("SIGCONT")
    /// `SIGCHLD`: child status has changed.
    public static let sigchld = Self("SIGCHLD")
    /// `SIGTTIN`: background read attempted from control terminal.
    public static let sigttin = Self("SIGTTIN")
    /// `SIGTTOU`: background write attempted to control terminal.
    public static let sigttou = Self("SIGTTOU")
    /// `SIGIO`: I/O is possible on a descriptor.
    public static let sigio = Self("SIGIO")
    /// `SIGXCPU`: CPU time limit exceeded.
    public static let sigxcpu = Self("SIGXCPU")
    /// `SIGXFSZ`: file size limit exceeded.
    public static let sigxfsz = Self("SIGXFSZ")
    /// `SIGVTALRM`: virtual time alarm.
    public static let sigvtalrm = Self("SIGVTALRM")
    /// `SIGPROF`: profiling timer alarm.
    public static let sigprof = Self("SIGPROF")
    /// `SIGWINCH`: window size change.
    public static let sigwinch = Self("SIGWINCH")
    /// `SIGINFO`: status request from keyboard.
    public static let siginfo = Self("SIGINFO")
    /// `SIGUSR1`: user defined signal 1.
    public static let sigusr1 = Self("SIGUSR1")
    /// `SIGUSR2`: user defined signal 2.
    public static let sigusr2 = Self("SIGUSR2")

    /// The 31 signals `man signal` lists, in signal-number order: `all[n - 1]` is signal `n`.
    public static let all: [DeviceCtlSignal] = [
        .sighup, .sigint, .sigquit, .sigill, .sigtrap, .sigabrt, .sigemt, .sigfpe, .sigkill, .sigbus, .sigsegv,
        .sigsys, .sigpipe, .sigalrm, .sigterm, .sigurg, .sigstop, .sigtstp, .sigcont, .sigchld, .sigttin, .sigttou,
        .sigio, .sigxcpu, .sigxfsz, .sigvtalrm, .sigprof, .sigwinch, .siginfo, .sigusr1, .sigusr2,
    ]
}

// MARK: - Capture

/// A video codec for `device capture screenrecording --codec`.
public enum DeviceCtlCaptureCodec: String, Sendable, Equatable, Hashable, CaseIterable {
    /// H.264, devicectl's default.
    case h264
    /// HEVC (H.265).
    case hevc
}

/// How `device capture screenrecording --mask-policy` treats a device's bezel mask. A device that
/// cannot apply the policy records the full framebuffer and logs a warning.
public enum DeviceCtlMaskPolicy: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Records the full framebuffer, devicectl's default.
    case ignored
    /// Applies the mask as premultiplied alpha.
    case premultipliedAlpha
    /// Paints the masked area black.
    case black
}

// MARK: - Settings

/// The user interface style of `device settings appearance --mode`.
public enum DeviceCtlAppearance: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Light mode.
    case light
    /// Dark mode.
    case dark
}

/// The Liquid Glass look of `device settings appearance --look-and-feel`.
public enum DeviceCtlLookAndFeel: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Clear Liquid Glass.
    case clear
    /// Tinted Liquid Glass.
    case tinted
}

/// A text size for `device settings appearance --text-size`. The `accessibility…` sizes need
/// ``DeviceCtlAppearanceSettings/largerAccessibilitySizes``.
public enum DeviceCtlTextSize: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `extra-small`.
    case extraSmall = "extra-small"
    /// `small`.
    case small
    /// `medium`.
    case medium
    /// `large`, the system default.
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

/// A colour filter for `device settings appearance --color-filter-type`.
public enum DeviceCtlColorFilterType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Grayscale.
    case grayscale
    /// Red-green filter.
    case protanopia
    /// Green-red filter.
    case deuteranopia
    /// Blue-yellow filter.
    case tritanopia
}

/// Everything `device settings appearance` can change. Each `nil` field is left alone.
public struct DeviceCtlAppearanceSettings: Sendable, Equatable, Hashable {
    /// The interface style (`--mode`).
    public var mode: DeviceCtlAppearance?
    /// The Liquid Glass look (`--look-and-feel`).
    public var lookAndFeel: DeviceCtlLookAndFeel?
    /// The text size (`--text-size`).
    public var textSize: DeviceCtlTextSize?
    /// Larger Accessibility Sizes, required for the `accessibility…` text sizes
    /// (`--larger-accessibility-sizes on|off`).
    public var largerAccessibilitySizes: Bool?
    /// Increase Contrast (`--increase-contrast on|off`).
    public var increaseContrast: Bool?
    /// Reduce Motion (`--reduce-motion on|off`).
    public var reduceMotion: Bool?
    /// Reduce Transparency (`--reduce-transparency on|off`).
    public var reduceTransparency: Bool?
    /// Show Borders (`--show-borders on|off`).
    public var showBorders: Bool?
    /// From 0.0 (fully translucent) to 1.0 (fully opaque) (`--liquid-glass-opacity`).
    public var liquidGlassOpacity: Double?
    /// Color Filters (`--color-filter on|off`).
    public var colorFilter: Bool?
    /// The colour filter (`--color-filter-type`).
    public var colorFilterType: DeviceCtlColorFilterType?
    /// From 0.25 to 1.0; does not apply to grayscale (`--color-filter-intensity`).
    public var colorFilterIntensity: Double?

    /// Creates appearance settings; the defaults change nothing.
    public init(
        mode: DeviceCtlAppearance? = nil,
        lookAndFeel: DeviceCtlLookAndFeel? = nil,
        textSize: DeviceCtlTextSize? = nil,
        largerAccessibilitySizes: Bool? = nil,
        increaseContrast: Bool? = nil,
        reduceMotion: Bool? = nil,
        reduceTransparency: Bool? = nil,
        showBorders: Bool? = nil,
        liquidGlassOpacity: Double? = nil,
        colorFilter: Bool? = nil,
        colorFilterType: DeviceCtlColorFilterType? = nil,
        colorFilterIntensity: Double? = nil
    ) {
        self.mode = mode
        self.lookAndFeel = lookAndFeel
        self.textSize = textSize
        self.largerAccessibilitySizes = largerAccessibilitySizes
        self.increaseContrast = increaseContrast
        self.reduceMotion = reduceMotion
        self.reduceTransparency = reduceTransparency
        self.showBorders = showBorders
        self.liquidGlassOpacity = liquidGlassOpacity
        self.colorFilter = colorFilter
        self.colorFilterType = colorFilterType
        self.colorFilterIntensity = colorFilterIntensity
    }

    /// The arguments these settings render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--mode", mode?.rawValue)
        values.attach("--look-and-feel", lookAndFeel?.rawValue)
        values.attach("--text-size", textSize?.rawValue)
        values.attachOnOff("--larger-accessibility-sizes", largerAccessibilitySizes)
        values.attachOnOff("--increase-contrast", increaseContrast)
        values.attachOnOff("--reduce-motion", reduceMotion)
        values.attachOnOff("--reduce-transparency", reduceTransparency)
        values.attachOnOff("--show-borders", showBorders)
        values.attach("--liquid-glass-opacity", liquidGlassOpacity)
        values.attachOnOff("--color-filter", colorFilter)
        values.attach("--color-filter-type", colorFilterType?.rawValue)
        values.attach("--color-filter-intensity", colorFilterIntensity)
        return values.arguments
    }
}

/// What `device settings biometrics` does. Query reports enrolment without changing it.
public enum DeviceCtlBiometricsAction: Sendable, Equatable, Hashable, CaseIterable {
    /// Reports the enrolment state of each supported biometric type; adds no flag.
    case query
    /// Enrols every supported biometric type (`--enable`).
    case enable
    /// Unenrols every supported biometric type (`--disable`).
    case disable

    /// The arguments this action renders.
    public var arguments: [String] {
        switch self {
        case .query: []
        case .enable: ["--enable"]
        case .disable: ["--disable"]
        }
    }
}

/// The result `device simulate biometrics` presents.
public enum DeviceCtlBiometricOutcome: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A successful match (`--success`).
    case success
    /// A failed match (`--failure`).
    case failure
}

/// What `device settings standby` does to StandBy.
public enum DeviceCtlStandbyAction: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Shows StandBy (`--show`).
    case show
    /// Hides StandBy (`--hide`).
    case hide
}

/// A device orientation for `device orientation set`.
public enum DeviceCtlOrientation: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Portrait.
    case portrait
    /// Portrait, upside down.
    case portraitUpsideDown
    /// Landscape left.
    case landscapeLeft
    /// Landscape right.
    case landscapeRight
    /// Face up.
    case faceUp
    /// Face down.
    case faceDown
}

/// A relative rotation for `device orientation rotate`.
public enum DeviceCtlRotationDirection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Rotates left.
    case left
    /// Rotates right.
    case right
}

/// The reboot style of `device reboot --style`.
public enum DeviceCtlRebootStyle: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A full reboot, devicectl's default.
    case full
    /// A userspace reboot.
    case userspace
}

// MARK: - Simulation

/// A location route for `device simulate location route`.
public enum DeviceCtlLocationRoute: Sendable, Equatable, Hashable {
    /// How often the simulated location updates (`--mode`).
    public enum Pacing: Sendable, Equatable, Hashable {
        /// After travelling this many meters (`--mode=distance --distance=<meters>`).
        case distance(meters: Double)
        /// After this many seconds (`--mode=interval --interval=<seconds>`).
        case interval(seconds: Double)
    }

    /// A latitude/longitude pair, rendered as `<latitude>,<longitude>`.
    public struct Waypoint: Sendable, Equatable, Hashable {
        /// Decimal degrees.
        public var latitude: Double
        /// Decimal degrees.
        public var longitude: Double

        /// Creates a waypoint.
        public init(latitude: Double, longitude: Double) {
            self.latitude = latitude
            self.longitude = longitude
        }

        /// The `<latitude>,<longitude>` value `--waypoints` takes.
        public var argument: String { "\(fixedNotation(latitude)),\(fixedNotation(longitude))" }
    }

    /// A JSON route file (`--route-file`); devicectl ignores every other route option.
    case file(String)
    /// Waypoints, pacing, and a speed in meters per second (`--speed`).
    case waypoints([Waypoint], pacing: Pacing, speed: Double?)

    /// The arguments this route renders.
    public var arguments: [String] {
        switch self {
        case .file(let path):
            return ["--route-file=\(path)"]
        case .waypoints(let waypoints, let pacing, let speed):
            var values = ArgumentList()
            switch pacing {
            case .distance(let meters):
                values.attach("--mode", "distance")
                values.attach("--distance", meters)
            case .interval(let seconds):
                values.attach("--mode", "interval")
                values.attach("--interval", seconds)
            }
            values.attach("--speed", speed)
            values.attachEach("--waypoints", waypoints.map(\.argument))
            return values.arguments
        }
    }
}

/// A data network for `device simulate statusBar override --data-network`.
public enum DeviceCtlStatusBarDataNetwork: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Hides the data network indicator.
    case hide
    /// Wi-Fi.
    case wifi
    /// Personal hotspot.
    case hotspot
    /// 1x.
    case oneX = "1x"
    /// GPRS.
    case gprs = "GPRS"
    /// EDGE.
    case edge = "Edge"
    /// UMTS.
    case umts = "UMTS"
    /// 4G.
    case fourG = "4G"
    /// LTE.
    case lte = "LTE"
    /// LTE-A.
    case lteA = "LTEA"
    /// LTE+.
    case ltePlus = "LTEPlus"
    /// 5G.
    case fiveG = "5G"
    /// 5G+.
    case fiveGPlus = "5GPlus"
    /// 5G UWB.
    case fiveGUWB = "5GUWB"
    /// 5G UC.
    case fiveGUC = "5GUC"
}

/// A Wi-Fi or cellular connection mode in a status bar override.
public enum DeviceCtlStatusBarConnectionMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Not supported.
    case notSupported
    /// Searching.
    case searching
    /// Failed.
    case failed
    /// Active; pair it with a signal strength.
    case active
}

/// A battery state in a status bar override.
public enum DeviceCtlStatusBarBatteryState: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Draining.
    case draining
    /// Charging.
    case charging
    /// Charged.
    case charged
}

/// The indicators `device simulate statusBar override` can set. Overrides are cosmetic, and each
/// `nil` field is left alone.
public struct DeviceCtlStatusBarOverride: Sendable, Equatable, Hashable {
    /// The time string to show, e.g. `9:41` (`--time`).
    public var time: String?
    /// The data network indicator (`--data-network`).
    public var dataNetwork: DeviceCtlStatusBarDataNetwork?
    /// The Wi-Fi mode (`--wifi-mode`).
    public var wifiMode: DeviceCtlStatusBarConnectionMode?
    /// Bars, 1 to 3; only valid with ``DeviceCtlStatusBarConnectionMode/active`` (`--wifi-strength`).
    public var wifiStrength: Int?
    /// The cellular mode (`--cellular-mode`).
    public var cellularMode: DeviceCtlStatusBarConnectionMode?
    /// Bars, 1 to 5; only valid with ``DeviceCtlStatusBarConnectionMode/active`` (`--cellular-strength`).
    public var cellularStrength: Int?
    /// The battery state (`--battery-state`).
    public var batteryState: DeviceCtlStatusBarBatteryState?
    /// Percentage, 0 to 100 (`--battery-level`).
    public var batteryLevel: Int?
    /// Shows the "Not Charging" indicator (`--battery-failing-to-charge`).
    public var batteryFailingToCharge: Bool

    /// Creates an override; the defaults change nothing.
    public init(
        time: String? = nil,
        dataNetwork: DeviceCtlStatusBarDataNetwork? = nil,
        wifiMode: DeviceCtlStatusBarConnectionMode? = nil,
        wifiStrength: Int? = nil,
        cellularMode: DeviceCtlStatusBarConnectionMode? = nil,
        cellularStrength: Int? = nil,
        batteryState: DeviceCtlStatusBarBatteryState? = nil,
        batteryLevel: Int? = nil,
        batteryFailingToCharge: Bool = false
    ) {
        self.time = time
        self.dataNetwork = dataNetwork
        self.wifiMode = wifiMode
        self.wifiStrength = wifiStrength
        self.cellularMode = cellularMode
        self.cellularStrength = cellularStrength
        self.batteryState = batteryState
        self.batteryLevel = batteryLevel
        self.batteryFailingToCharge = batteryFailingToCharge
    }

    /// The arguments this override renders.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--time", time)
        values.attach("--data-network", dataNetwork?.rawValue)
        values.attach("--wifi-mode", wifiMode?.rawValue)
        values.attach("--wifi-strength", wifiStrength)
        values.attach("--cellular-mode", cellularMode?.rawValue)
        values.attach("--cellular-strength", cellularStrength)
        values.attach("--battery-state", batteryState?.rawValue)
        values.attach("--battery-level", batteryLevel)
        values.flag("--battery-failing-to-charge", batteryFailingToCharge)
        return values.arguments
    }
}

/// A preset for `device simulate statusBar preset`.
public enum DeviceCtlStatusBarPreset: String, Sendable, Equatable, Hashable, CaseIterable {
    /// 9:41, full battery, strong signals: the classic Apple screenshot setup.
    case screenshot
    /// 5% battery draining with weak signals.
    case lowBattery = "low-battery"
    /// No cellular or Wi-Fi connectivity.
    case noService = "no-service"
    /// 50% battery charging with moderate signals.
    case charging
}

// MARK: - Pasteboard

/// How pasteboard data crosses between host and device.
public enum DeviceCtlPasteboardDataPolicy: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Preserve the source's promise/data state.
    case matchSource = "match-source"
    /// Fetch all data eagerly.
    case allResolved = "all-resolved"
    /// Promise every type and fulfil on demand.
    case allPromised = "all-promised"
    /// Resolve the primary type eagerly and promise the rest.
    case promiseSecondary = "promise-secondary"
    /// Resolve types under the byte threshold eagerly and promise the rest. devicectl's default.
    case thresholdData = "threshold-data"
}

/// The options of `device pasteboard transfer to` and `transfer from`. Each `nil` field leaves
/// devicectl's default.
public struct DeviceCtlPasteboardTransfer: Sendable, Equatable, Hashable {
    /// The transfer policy (`--data-policy`); devicectl defaults to ``DeviceCtlPasteboardDataPolicy/thresholdData``.
    public var dataPolicy: DeviceCtlPasteboardDataPolicy?
    /// The size under which `threshold-data` resolves a type eagerly (`--data-threshold-bytes`);
    /// devicectl defaults to 16384.
    public var dataThresholdBytes: Int?
    /// The device pasteboard's name (`--device-pasteboard`); devicectl defaults to `general`.
    public var devicePasteboard: String?
    /// The host pasteboard's name (`--host-pasteboard`); devicectl defaults to `general`.
    public var hostPasteboard: String?

    /// Creates transfer options; the defaults add nothing to the argv.
    public init(
        dataPolicy: DeviceCtlPasteboardDataPolicy? = nil,
        dataThresholdBytes: Int? = nil,
        devicePasteboard: String? = nil,
        hostPasteboard: String? = nil
    ) {
        self.dataPolicy = dataPolicy
        self.dataThresholdBytes = dataThresholdBytes
        self.devicePasteboard = devicePasteboard
        self.hostPasteboard = hostPasteboard
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--data-policy", dataPolicy?.rawValue)
        values.attach("--data-threshold-bytes", dataThresholdBytes)
        values.attach("--device-pasteboard", devicePasteboard)
        values.attach("--host-pasteboard", hostPasteboard)
        return values.arguments
    }
}

/// The options of `device pasteboard sync-with-host`. Each `nil` field leaves devicectl's default.
public struct DeviceCtlPasteboardSync: Sendable, Equatable, Hashable {
    /// Seconds to keep syncing (`--session-timeout`); devicectl defaults to 300 and requires it to be
    /// under the global timeout.
    public var sessionTimeout: Int?
    /// The device pasteboard's name (`--device-pasteboard`); devicectl defaults to `general`.
    public var devicePasteboard: String?
    /// The host pasteboard's name (`--host-pasteboard`); devicectl defaults to `general`.
    public var hostPasteboard: String?
    /// The policy for both directions (`--data-policy`), overridden by the two directional policies.
    public var dataPolicy: DeviceCtlPasteboardDataPolicy?
    /// The policy for device-to-host transfers (`--data-policy-from-device`).
    public var dataPolicyFromDevice: DeviceCtlPasteboardDataPolicy?
    /// The policy for host-to-device transfers (`--data-policy-to-device`).
    public var dataPolicyToDevice: DeviceCtlPasteboardDataPolicy?
    /// The size under which `threshold-data` resolves a type eagerly (`--data-threshold-bytes`).
    public var dataThresholdBytes: Int?

    /// Creates sync options; the defaults add nothing to the argv.
    public init(
        sessionTimeout: Int? = nil,
        devicePasteboard: String? = nil,
        hostPasteboard: String? = nil,
        dataPolicy: DeviceCtlPasteboardDataPolicy? = nil,
        dataPolicyFromDevice: DeviceCtlPasteboardDataPolicy? = nil,
        dataPolicyToDevice: DeviceCtlPasteboardDataPolicy? = nil,
        dataThresholdBytes: Int? = nil
    ) {
        self.sessionTimeout = sessionTimeout
        self.devicePasteboard = devicePasteboard
        self.hostPasteboard = hostPasteboard
        self.dataPolicy = dataPolicy
        self.dataPolicyFromDevice = dataPolicyFromDevice
        self.dataPolicyToDevice = dataPolicyToDevice
        self.dataThresholdBytes = dataThresholdBytes
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.attach("--session-timeout", sessionTimeout)
        values.attach("--device-pasteboard", devicePasteboard)
        values.attach("--host-pasteboard", hostPasteboard)
        values.attach("--data-policy", dataPolicy?.rawValue)
        values.attach("--data-policy-from-device", dataPolicyFromDevice?.rawValue)
        values.attach("--data-policy-to-device", dataPolicyToDevice?.rawValue)
        values.attach("--data-threshold-bytes", dataThresholdBytes)
        return values.arguments
    }
}

// MARK: - Profiles

/// A profile type for the `device profile` commands' `--type`.
public enum DeviceCtlProfileType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A `.mobileprovision` provisioning profile.
    case provisioning
    /// A `.mobileconfig` configuration profile.
    case configuration
}
