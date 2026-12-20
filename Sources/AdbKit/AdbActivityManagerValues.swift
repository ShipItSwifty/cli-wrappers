import Foundation

/// A typed `am start` option for ``Adb/amStartActivity(_:wait:forceStop:user:inVsync:options:)`` and
/// its raw arguments.
public struct AdbActivityStartOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-D`: enable debugging.
    public static let debug = Self("-D")
    /// `--suspend`: with ``debug``, suspend the app's threads at startup.
    public static let suspend = Self("--suspend")
    /// `-N`: enable native debugging.
    public static let nativeDebug = Self("-N")
    /// `--start-profiler <path>`: start the profiler and send its results to `path`.
    public static func startProfiler(_ path: String) -> Self { Self("--start-profiler", path) }
    /// `-P <path>`: like ``startProfiler(_:)``, but profiling stops when the app goes idle.
    public static func profileUntilIdle(_ path: String) -> Self { Self("-P", path) }
    /// `--sampling <microseconds>`: sample profiling with this interval between samples.
    public static func sampling(_ microseconds: Int) -> Self { Self("--sampling", String(microseconds)) }
    /// `--clock-type <type>`: the clock profiling timestamps use.
    public static func clockType(_ type: AdbProfilerClockType) -> Self { Self("--clock-type", type.rawValue) }
    /// `--streaming`: stream the profiling output to the profiler file.
    public static let streaming = Self("--streaming")
    /// `--profiler-output-version <version>`: the profiling output format version.
    public static func profilerOutputVersion(_ version: Int) -> Self { Self("--profiler-output-version", String(version)) }
    /// `--attach-agent <agent>`: attach this agent before binding.
    public static func attachAgent(_ agent: String) -> Self { Self("--attach-agent", agent) }
    /// `--attach-agent-bind <agent>`: attach this agent during binding.
    public static func attachAgentBind(_ agent: String) -> Self { Self("--attach-agent-bind", agent) }
    /// `-R <count>`: repeat the launch `count` times, finishing the top activity before each.
    public static func repeatCount(_ count: Int) -> Self { Self("-R", String(count)) }
    /// `--track-allocation`: track object allocations.
    public static let trackAllocation = Self("--track-allocation")
    /// `--windowingMode <mode>`: the `WindowConfiguration` windowing mode to launch into.
    public static func windowingMode(_ mode: Int) -> Self { Self("--windowingMode", String(mode)) }
    /// `--activityType <type>`: the `WindowConfiguration` activity type to launch as.
    public static func activityType(_ type: Int) -> Self { Self("--activityType", String(type)) }
    /// `--display <id>`: the display to launch into.
    public static func display(_ id: Int) -> Self { Self("--display", String(id)) }
    /// `--splashscreen-icon`: show the splash screen icon on launch.
    public static let splashscreenIcon = Self("--splashscreen-icon")
}

/// A typed `am instrument` option for
/// ``Adb/amInstrument(runner:wait:raw:user:arguments:options:)`` and its raw arguments.
public struct AdbInstrumentOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-p <path>`: write profiling data to `path`.
    public static func profilingFile(_ path: String) -> Self { Self("-p", path) }
    /// `-m`: write the results to stdout as protobuf.
    public static let protobuf = Self("-m")
    /// `-f <path>`: write the results to `path` as protobuf.
    ///
    /// `am` also accepts `-f` without a path, but then reads the next word as the path when it
    /// does not start with `-`, which here would be the runner; this factory always passes one.
    public static func protobufFile(_ path: String) -> Self { Self("-f", path) }
    /// `--no-hidden-api-checks`: lift the restrictions on hidden APIs.
    public static let noHiddenAPIChecks = Self("--no-hidden-api-checks")
    /// `--no-test-api-access`: with hidden API checks on, deny access to test APIs.
    public static let noTestAPIAccess = Self("--no-test-api-access")
    /// `--no-isolated-storage`: mount full external storage instead of the isolated sandbox.
    public static let noIsolatedStorage = Self("--no-isolated-storage")
    /// `--no-window-animation`: turn off window animations while running.
    public static let noWindowAnimation = Self("--no-window-animation")
    /// `--abi <abi>`: launch the instrumented process with this ABI.
    public static func abi(_ abi: String) -> Self { Self("--abi", abi) }
}

/// The clock profiling timestamps use (`--clock-type`).
public enum AdbProfilerClockType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `wall`.
    case wall
    /// `thread-cpu`.
    case threadCPU = "thread-cpu"
    /// `dual`, `am`'s default.
    case dual
}

/// The format `am dumpheap -b` dumps bitmaps in.
public enum AdbHeapBitmapFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `png`.
    case png
    /// `jpg`.
    case jpg
    /// `webp`.
    case webp
}

/// The URI form ``Adb/amIntentToURI(_:format:)`` prints.
public enum AdbIntentURIFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `to-uri`: a plain URI.
    case uri = "to-uri"
    /// `to-intent-uri`: an `intent:` URI.
    case intent = "to-intent-uri"
    /// `to-app-uri`: an `android-app:` URI.
    case androidApp = "to-app-uri"
}

/// An app standby bucket for ``Adb/amSetStandbyBucket(package:bucket:user:)``.
public enum AdbStandbyBucket: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `active`.
    case active
    /// `working_set`.
    case workingSet = "working_set"
    /// `frequent`.
    case frequent
    /// `rare`.
    case rare
    /// `restricted`.
    case restricted
}

/// A background restriction level for ``Adb/amSetBackgroundRestrictionLevel(package:level:user:)``.
public enum AdbBackgroundRestrictionLevel: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `unrestricted`.
    case unrestricted
    /// `exempted`.
    case exempted
    /// `adaptive_bucket`.
    case adaptiveBucket = "adaptive_bucket"
    /// `restricted_bucket`.
    case restrictedBucket = "restricted_bucket"
    /// `background_restricted`.
    case backgroundRestricted = "background_restricted"
    /// `hibernation`.
    case hibernation
}

/// A memory trim level for ``Adb/amSendTrimMemory(process:level:user:)``.
public struct AdbTrimMemoryLevel: Sendable, Equatable, Hashable {
    /// The level name or number `am send-trim-memory` takes.
    public let rawValue: String

    /// Creates a level from a name the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a level from its raw `ComponentCallbacks2` value.
    public init(code: Int) {
        self.rawValue = String(code)
    }

    /// `HIDDEN`.
    public static let hidden = Self("HIDDEN")
    /// `RUNNING_MODERATE`.
    public static let runningModerate = Self("RUNNING_MODERATE")
    /// `BACKGROUND`.
    public static let background = Self("BACKGROUND")
    /// `RUNNING_LOW`.
    public static let runningLow = Self("RUNNING_LOW")
    /// `MODERATE`.
    public static let moderate = Self("MODERATE")
    /// `RUNNING_CRITICAL`.
    public static let runningCritical = Self("RUNNING_CRITICAL")
    /// `COMPLETE`.
    public static let complete = Self("COMPLETE")
}
