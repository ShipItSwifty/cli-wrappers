import Foundation

/// A typed `pm list packages` option for ``Adb/pmListPackages(filter:options:)`` and its raw
/// arguments.
public struct AdbListPackagesOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-f`: show each package's APK file.
    public static let showFile = Self("-f")
    /// `-a`: every known package, excluding APEXes.
    public static let all = Self("-a")
    /// `-d`: only disabled packages.
    public static let disabledOnly = Self("-d")
    /// `-e`: only enabled packages.
    public static let enabledOnly = Self("-e")
    /// `-s`: only system packages.
    public static let systemOnly = Self("-s")
    /// `-3`: only third-party packages.
    public static let thirdPartyOnly = Self("-3")
    /// `-i`: show each package's installer.
    public static let showInstaller = Self("-i")
    /// `-U`: show each package's UID.
    public static let showUID = Self("-U")
    /// `-u`: include uninstalled packages.
    public static let includeUninstalled = Self("-u")
    /// `--show-versioncode`: show each package's version code.
    public static let showVersionCode = Self("--show-versioncode")
    /// `--apex-only`: only APEX packages.
    public static let apexOnly = Self("--apex-only")
    /// `--factory-only`: only system packages, excluding updates.
    public static let factoryOnly = Self("--factory-only")
    /// `--uid <uid>`: only packages with this UID.
    public static func uid(_ uid: Int) -> Self { Self("--uid", String(uid)) }
    /// `--user <id>`: only packages of this user.
    public static func user(_ user: String) -> Self { Self("--user", user) }
    /// `--match-libraries`: include packages that declare static shared and SDK libraries.
    public static let matchLibraries = Self("--match-libraries")
}

/// A typed `pm compile` option for ``Adb/pmCompile(package:options:)`` and its raw arguments.
public struct AdbCompileOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-r <reason>`: set the compiler filter and priority from a compilation reason.
    public static func reason(_ reason: AdbCompilationReason) -> Self { Self("-r", reason.rawValue) }
    /// `-m <filter>`: the target compiler filter.
    public static func compilerFilter(_ filter: AdbCompilerFilter) -> Self { Self("-m", filter.rawValue) }
    /// `-p <priority>`: the priority of the operation.
    public static func priority(_ priority: AdbCompilationPriority) -> Self { Self("-p", priority.rawValue) }
    /// `-f`: dexopt even when the filter is not better than the current artifacts'.
    public static let force = Self("-f")
    /// `--reset`: reset the dexopt state as if the package were newly installed.
    public static let reset = Self("--reset")
    /// `-v`: print detailed results.
    public static let verbose = Self("-v")
    /// `--force-merge-profile`: merge profiles even when the difference is not significant.
    public static let forceMergeProfile = Self("--force-merge-profile")
    /// `--primary-dex`: primary dex files only.
    public static let primaryDex = Self("--primary-dex")
    /// `--secondary-dex`: secondary dex files only.
    public static let secondaryDex = Self("--secondary-dex")
    /// `--include-dependencies`: include dependency packages; with ``primaryDex`` or
    /// ``secondaryDex``.
    public static let includeDependencies = Self("--include-dependencies")
    /// `--full`: every scope above.
    public static let full = Self("--full")
    /// `--split <name>`: only this split; an empty name means the base APK.
    public static func split(_ name: String) -> Self { Self("--split", name) }
}

/// A compiler filter for ``AdbCompileOption/compilerFilter(_:)``.
public struct AdbCompilerFilter: Sendable, Equatable, Hashable {
    /// The filter name `pm compile -m` takes.
    public let rawValue: String

    /// Creates a filter the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `speed`.
    public static let speed = Self("speed")
    /// `speed-profile`: compile what the profile lists, e.g. after installing a Baseline Profile.
    public static let speedProfile = Self("speed-profile")
    /// `verify`.
    public static let verify = Self("verify")
}

/// A compilation reason for ``AdbCompileOption/reason(_:)``.
public struct AdbCompilationReason: Sendable, Equatable, Hashable {
    /// The reason name `pm compile -r` takes.
    public let rawValue: String

    /// Creates a reason the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `first-boot`.
    public static let firstBoot = Self("first-boot")
    /// `boot-after-ota`.
    public static let bootAfterOTA = Self("boot-after-ota")
    /// `boot-after-mainline-update`.
    public static let bootAfterMainlineUpdate = Self("boot-after-mainline-update")
    /// `install`.
    public static let install = Self("install")
    /// `bg-dexopt`.
    public static let backgroundDexopt = Self("bg-dexopt")
    /// `cmdline`.
    public static let commandLine = Self("cmdline")
}

/// A dexopt priority for ``AdbCompileOption/priority(_:)``.
public struct AdbCompilationPriority: Sendable, Equatable, Hashable {
    /// The priority name `pm compile -p` takes.
    public let rawValue: String

    /// Creates a priority the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `PRIORITY_BOOT`.
    public static let boot = Self("PRIORITY_BOOT")
    /// `PRIORITY_INTERACTIVE_FAST`.
    public static let interactiveFast = Self("PRIORITY_INTERACTIVE_FAST")
    /// `PRIORITY_INTERACTIVE`.
    public static let interactive = Self("PRIORITY_INTERACTIVE")
    /// `PRIORITY_BACKGROUND`.
    public static let background = Self("PRIORITY_BACKGROUND")
}

/// The enabled state ``Adb/pmSetEnabledState(_:package:user:)`` sets; each case is a `pm`
/// subcommand.
public enum AdbPackageEnabledState: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `enable`.
    case enable
    /// `disable`.
    case disable
    /// `disable-user`.
    case disableUser = "disable-user"
    /// `disable-until-used`.
    case disableUntilUsed = "disable-until-used"
    /// `default-state`.
    case defaultState = "default-state"
}

/// A permission flag for ``Adb/pmSetPermissionFlags(package:permission:flags:user:)``.
public enum AdbPermissionFlag: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `review-required`.
    case reviewRequired = "review-required"
    /// `revoked-compat`.
    case revokedCompat = "revoked-compat"
    /// `revoke-when-requested`.
    case revokeWhenRequested = "revoke-when-requested"
    /// `user-fixed`: the user chose "don't ask again".
    case userFixed = "user-fixed"
    /// `user-set`.
    case userSet = "user-set"
}

/// The kind of user ``Adb/pmCreateUser(name:userType:profileOf:ephemeral:forTesting:preCreateOnly:)``
/// creates.
public struct AdbUserType: Sendable, Equatable, Hashable {
    /// The arguments this user type renders.
    public let arguments: [String]

    /// `--user-type <type>`, e.g. `android.os.usertype.profile.CLONE`.
    public init(_ userType: String) {
        self.arguments = ["--user-type", userType]
    }

    private init(flag: String) {
        self.arguments = [flag]
    }

    /// `--managed`: a managed (work) profile.
    public static let managed = Self(flag: "--managed")
    /// `--restricted`: a restricted user.
    public static let restricted = Self(flag: "--restricted")
    /// `--guest`: a guest user.
    public static let guest = Self(flag: "--guest")
}

/// What ``Adb/pmRemoveUser(_:mode:)`` does when the user cannot be removed at once.
public enum AdbRemoveUserMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--set-ephemeral-if-in-use`: mark a running user ephemeral so it is removed when possible.
    case setEphemeralIfInUse = "--set-ephemeral-if-in-use"
    /// `--wait`: wait until the user is removed.
    case wait = "--wait"
}

/// A domain verification state for ``Adb/pmSetAppLinks(state:domains:package:)``.
public enum AdbAppLinkState: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `STATE_NO_RESPONSE`: reset as if no response was recorded.
    case noResponse = "STATE_NO_RESPONSE"
    /// `STATE_SUCCESS`: verified; the verification agent can override it.
    case success = "STATE_SUCCESS"
    /// `STATE_APPROVED`: always approved.
    case approved = "STATE_APPROVED"
    /// `STATE_DENIED`: always denied.
    case denied = "STATE_DENIED"
}
