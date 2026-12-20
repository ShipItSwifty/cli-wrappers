import Foundation
internal import WrapperSupport

// MARK: - Profiler commands
//
// Each capture runs in a profiling session. `session` names a session (`--session`) so another
// process can query or end it with the `profilerSession…` operations; `device` takes a device
// serial or an AVD name.

extension AndroidCLI {

    /// `android profiler heapdump capture [options]` — Capture a JVM heap dump of a running process.
    ///
    /// An `.hprof` dump needs API 29 or later and a debuggable app; a Perfetto dump needs API 31 or
    /// later and a profileable or debuggable app.
    ///
    /// - Parameters:
    ///   - process: The process to capture, by name or id.
    ///   - type: Pass `--type` with the kind of dump. `nil` keeps the tool's default, `hprof`, which
    ///     a future release may change.
    ///   - output: Pass `--output` with the file or directory to save the dump to.
    ///   - session: Pass `--session` to name the capture's session.
    ///   - timeout: Pass `--timeout` with the longest time, in seconds, to wait for the device to
    ///     write the dump.
    ///   - device: Pass `--device` with a device serial or AVD name.
    public func profilerHeapdumpCapture(
        process: AndroidCLIProfiledProcess,
        type: AndroidCLIHeapDumpType? = nil,
        output: String? = nil,
        session: String? = nil,
        timeout: Int? = nil,
        device: String? = nil
    ) -> Self {
        var args = ArgumentList(["profiler", "heapdump", "capture"])
        args.append(contentsOf: process.arguments)
        if let type {
            args.append(contentsOf: type.arguments)
        }
        args.equalsOption("--output", output)
        args.equalsOption("--session", session)
        args.equalsOption("--timeout", timeout)
        args.equalsOption("--device", device)
        return operation(args.arguments)
    }

    /// `android profiler session list [--all]` — List active profiling sessions.
    ///
    /// - Parameter all: Pass `--all` to include terminated and failed sessions.
    public func profilerSessionList(all: Bool = false) -> Self {
        operation(["profiler", "session", "list"] + flag("--all", all))
    }

    /// `android profiler session status [--device=<target>] [--session=<id>]` — Report a profiling
    /// session's status.
    public func profilerSessionStatus(device: String? = nil, session: String? = nil) -> Self {
        operation(sessionArguments(command: "status", device: device, session: session))
    }

    /// **Mutating**: `android profiler session terminate [--device=<target>] [--session=<id>]` — End
    /// a profiling session and restore the device.
    public func profilerSessionTerminate(device: String? = nil, session: String? = nil) -> Self {
        operation(sessionArguments(command: "terminate", device: device, session: session))
    }

    /// **Mutating**: `android profiler systemtrace prepare [options]` — Start a profiling session and
    /// put the device and app into profiling state without recording, so the app can be brought to
    /// the screen of interest before ``profilerSystemtraceStart(package:activity:launch:preset:enable:disable:duration:wait:keepSession:output:device:session:)``.
    ///
    /// - Parameters:
    ///   - package: Pass `--package` with the app to profile.
    ///   - activity: Pass `--activity` with the activity `launch` starts. The tool launches the
    ///     launcher activity without it.
    ///   - launch: Pass `--launch` to launch the app once the device is prepared.
    ///   - preset: Pass `--preset` with the trace options to start from.
    ///   - enable: Trace options to record on top of the preset, one `--enable` each.
    ///   - disable: Trace options not to record, one `--disable` each. An individual option wins
    ///     over its group.
    ///   - device: Pass `--device` with a device serial or AVD name.
    ///   - session: Pass `--session` with the session id.
    public func profilerSystemtracePrepare(
        package: String? = nil,
        activity: String? = nil,
        launch: Bool = false,
        preset: AndroidCLITracePreset? = nil,
        enable: [AndroidCLITraceOption] = [],
        disable: [AndroidCLITraceOption] = [],
        device: String? = nil,
        session: String? = nil
    ) -> Self {
        var args = ArgumentList(["profiler", "systemtrace", "prepare"])
        args.append(
            contentsOf: traceSetupArguments(
                package: package, activity: activity, launch: launch, preset: preset, enable: enable, disable: disable))
        args.equalsOption("--device", device)
        args.equalsOption("--session", session)
        return operation(args.arguments)
    }

    /// **Mutating**: `android profiler systemtrace start [options]` — Start recording a system trace,
    /// in the active session or in a new one.
    ///
    /// `package`, `activity`, `preset`, `enable`, and `disable` set up a new session, so the tool
    /// rejects them after
    /// ``profilerSystemtracePrepare(package:activity:launch:preset:enable:disable:device:session:)``.
    ///
    /// - Parameters:
    ///   - package: Pass `--package` with the app to trace. Without it the trace is system-wide.
    ///   - activity: Pass `--activity` with the activity `launch` starts.
    ///   - launch: Pass `--launch` to launch the app once the trace buffer settles.
    ///   - preset: Pass `--preset` with the trace options to start from.
    ///   - enable: Trace options to record on top of the preset, one `--enable` each.
    ///   - disable: Trace options not to record, one `--disable` each.
    ///   - duration: Pass `--duration` with the recording length in seconds; the trace then stops
    ///     on its own.
    ///   - wait: Pass `--wait` to block until the recording ends.
    ///   - keepSession: Pass `--keep-session` to keep the session after the recording ends. The
    ///     tool requires `duration` or `wait` with it.
    ///   - output: Pass `--output` with the file or directory to save the trace to. The tool
    ///     defaults to the current directory.
    ///   - device: Pass `--device` with a device serial or AVD name.
    ///   - session: Pass `--session` with the session id.
    public func profilerSystemtraceStart(
        package: String? = nil,
        activity: String? = nil,
        launch: Bool = false,
        preset: AndroidCLITracePreset? = nil,
        enable: [AndroidCLITraceOption] = [],
        disable: [AndroidCLITraceOption] = [],
        duration: Int? = nil,
        wait: Bool = false,
        keepSession: Bool = false,
        output: String? = nil,
        device: String? = nil,
        session: String? = nil
    ) -> Self {
        var args = ArgumentList(["profiler", "systemtrace", "start"])
        args.append(
            contentsOf: traceSetupArguments(
                package: package, activity: activity, launch: launch, preset: preset, enable: enable, disable: disable))
        args.equalsOption("--duration", duration)
        args.flag("--wait", wait)
        args.flag("--keep-session", keepSession)
        args.equalsOption("--output", output)
        args.equalsOption("--device", device)
        args.equalsOption("--session", session)
        return operation(args.arguments)
    }

    /// **Mutating**: `android profiler systemtrace stop [--keep-session] [--device=<target>] [--session=<id>]`
    /// — Stop the recording and pull the trace.
    ///
    /// - Parameters:
    ///   - keepSession: Pass `--keep-session` to keep the session for another recording.
    ///   - device: Pass `--device` with a device serial or AVD name.
    ///   - session: Pass `--session` with the session id.
    public func profilerSystemtraceStop(keepSession: Bool = false, device: String? = nil, session: String? = nil) -> Self {
        var args = ArgumentList(["profiler", "systemtrace", "stop"])
        args.flag("--keep-session", keepSession)
        args.equalsOption("--device", device)
        args.equalsOption("--session", session)
        return operation(args.arguments)
    }

    private func sessionArguments(command: String, device: String?, session: String?) -> [String] {
        var args = ArgumentList(["profiler", "session", command])
        args.equalsOption("--device", device)
        args.equalsOption("--session", session)
        return args.arguments
    }

    private func traceSetupArguments(
        package: String?,
        activity: String?,
        launch: Bool,
        preset: AndroidCLITracePreset?,
        enable: [AndroidCLITraceOption],
        disable: [AndroidCLITraceOption]
    ) -> [String] {
        var args = ArgumentList()
        args.equalsOption("--package", package)
        args.equalsOption("--activity", activity)
        args.flag("--launch", launch)
        args.equalsOption("--preset", preset?.rawValue)
        args.repeatedEquals("--enable", enable.map(\.rawValue))
        args.repeatedEquals("--disable", disable.map(\.rawValue))
        return args.arguments
    }
}

/// The process ``AndroidCLI/profilerHeapdumpCapture(process:type:output:session:timeout:device:)``
/// captures. The tool takes exactly one of `--process` and `--pid`.
public enum AndroidCLIProfiledProcess: Sendable, Equatable, Hashable {
    /// `--process=<name>`, e.g. `com.example.app` or `com.example.app:service`.
    case name(String)
    /// `--pid=<id>`.
    case pid(Int)

    /// The arguments this process renders.
    public var arguments: [String] {
        switch self {
        case .name(let name): ["--process=\(name)"]
        case .pid(let pid): ["--pid=\(pid)"]
        }
    }
}

/// The kind of heap dump ``AndroidCLI/profilerHeapdumpCapture(process:type:output:session:timeout:device:)``
/// records.
public enum AndroidCLIHeapDumpType: Sendable, Equatable, Hashable {
    /// `--type=hprof [--gc]`: an `.hprof` file with object values. `gc` passes `--gc` to collect
    /// garbage first.
    case hprof(gc: Bool = false)
    /// `--type=perfetto`: a smaller Perfetto trace with the objects and their references but not
    /// their values.
    case perfetto

    /// The arguments this type renders.
    public var arguments: [String] {
        switch self {
        case .hprof(let gc): ["--type=hprof"] + flag("--gc", gc)
        case .perfetto: ["--type=perfetto"]
        }
    }
}

/// A system trace preset (`--preset`): the trace options a recording starts from.
public enum AndroidCLITracePreset: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `default`: the tool's default.
    case `default`
    /// `graphics`.
    case graphics
}

/// A system trace option or option group for `--enable` and `--disable`.
public struct AndroidCLITraceOption: Sendable, Equatable, Hashable {
    /// The option as passed to the tool, e.g. `cpu.sched`.
    public let rawValue: String

    /// Creates an option the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `cpu`: every CPU option.
    public static let cpu = Self("cpu")
    /// `gpu`: every GPU option.
    public static let gpu = Self("gpu")
    /// `vulkan`: every Vulkan option.
    public static let vulkan = Self("vulkan")
    /// `compose`: every Jetpack Compose option.
    public static let compose = Self("compose")
    /// `cpu.freq`.
    public static let cpuFreq = Self("cpu.freq")
    /// `cpu.sched`.
    public static let cpuSched = Self("cpu.sched")
    /// `cpu.syscalls`.
    public static let cpuSyscalls = Self("cpu.syscalls")
    /// `cpu.slices`.
    public static let cpuSlices = Self("cpu.slices")
    /// `gpu.freq`.
    public static let gpuFreq = Self("gpu.freq")
    /// `gpu.memory`.
    public static let gpuMemory = Self("gpu.memory")
    /// `gpu.work-period`.
    public static let gpuWorkPeriod = Self("gpu.work-period")
    /// `gpu.frame-lifecycle`.
    public static let gpuFrameLifecycle = Self("gpu.frame-lifecycle")
    /// `gpu.counters`.
    public static let gpuCounters = Self("gpu.counters")
    /// `vulkan.cpu-timing`.
    public static let vulkanCPUTiming = Self("vulkan.cpu-timing")
    /// `vulkan.debug-names`.
    public static let vulkanDebugNames = Self("vulkan.debug-names")
    /// `vulkan.screenshots`.
    public static let vulkanScreenshots = Self("vulkan.screenshots")
    /// `compose.composition`.
    public static let composeComposition = Self("compose.composition")
    /// `compose.recomposition`.
    public static let composeRecomposition = Self("compose.recomposition")
}
