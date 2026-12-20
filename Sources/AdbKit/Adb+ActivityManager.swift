import Foundation
internal import WrapperSupport

// `adb shell am …`: activities, services, broadcasts, instrumentation, process control, and the
// app-scoped activity manager settings. Every argument is quoted for the device shell.
//
// Not modelled (platform and system-server debugging; select them with `shell(_:)`): compact,
// freeze, unfreeze, trace-ipc, set-watch-heap, clear-watch-heap, clear-start-info,
// start-info-detailed-monitoring, clear-exit-info, bug-report, fgs-notification-rate-limit,
// set-deterministic-uid-idle, monitor, watch-uids, hang, restart, idle-maintenance, screen-compat,
// unlock-user, is-user-stopped, get-started-user-state, track-associations, untrack-associations,
// get-uid-state, attach-agent, supports-multiwindow, supports-split-screen-multi-window,
// suppress-resize-config-changes, display, stack, task, update-appinfo, write, memory-factor,
// service-restart-backoff, get-isolated-pids, set-stop-user-on-switch, set-bg-abusive-uids,
// list-displays-for-starting-users, set-foreground-service-delegate,
// set-ignore-delivery-group-policy, clear-ignore-delivery-group-policy, capabilities.
extension Adb {
    // MARK: - Activities

    /// **Mutating**: `adb shell am start [-W] [-S] [--user <id>] [<option>...] <intent>` — Start an
    /// activity.
    ///
    /// ```swift
    /// // Launch a component with extras and wait for it to draw
    /// let launch = adb.amStartActivity(AdbIntent(component: "com.example.app/.MainActivity", extras: [.bool("debug", true)]), wait: true)
    ///
    /// // Open a URL or deep link
    /// let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
    /// ```
    ///
    /// - Parameters:
    ///   - intent: The component, action, data, categories, flags, and extras to start.
    ///   - wait: Pass `-W` to block until the launch completes.
    ///   - forceStop: Pass `-S` to force-stop the target app before launching.
    ///   - user: Pass `--user <id>` to launch for a specific user id, or `current`.
    ///   - inVsync: Use `am start-in-vsync`, which aligns the launch with vsync, instead of `am start`.
    ///   - options: The other `am start` options (debugging, profiling, display, repeat), in the
    ///     order given.
    public func amStartActivity(
        _ intent: AdbIntent,
        wait: Bool = false,
        forceStop: Bool = false,
        user: String? = nil,
        inVsync: Bool = false,
        options: [AdbActivityStartOption] = []
    ) -> Self {
        var args = ArgumentList(["am", inVsync ? "start-in-vsync" : "start"])
        args.flag("-W", wait)
        args.flag("-S", forceStop)
        args.option("--user", user)
        args.append(contentsOf: options.flatMap(\.arguments))
        args.append(contentsOf: intent.arguments)
        return shellOperation(args.arguments)
    }

    /// `adb shell am to-uri|to-intent-uri|to-app-uri <intent>` — Print an intent as a URI.
    ///
    /// - Parameters:
    ///   - intent: The intent to convert.
    ///   - format: The URI form to print.
    public func amIntentToURI(_ intent: AdbIntent, format: AdbIntentURIFormat = .uri) -> Self {
        shellOperation(["am", format.rawValue] + intent.arguments)
    }

    // MARK: - Services and broadcasts

    /// **Mutating**: `adb shell am start-service|start-foreground-service [--user <id>] <intent>` —
    /// Start a service.
    ///
    /// - Parameters:
    ///   - intent: The service intent.
    ///   - foreground: Use `start-foreground-service` instead of `start-service`.
    ///   - user: Pass `--user <id>` to run as a specific user id, or `current`.
    public func amStartService(_ intent: AdbIntent, foreground: Bool = false, user: String? = nil) -> Self {
        var args = ArgumentList(["am", foreground ? "start-foreground-service" : "start-service"])
        args.option("--user", user)
        args.append(contentsOf: intent.arguments)
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell am stop-service [--user <id>] <intent>` — Stop a service.
    public func amStopService(_ intent: AdbIntent, user: String? = nil) -> Self {
        var args = ArgumentList(["am", "stop-service"])
        args.option("--user", user)
        args.append(contentsOf: intent.arguments)
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell am broadcast [--user <id>] [--receiver-permission <permission>] [--allow-background-activity-starts] [--async] <intent>`
    /// — Send a broadcast.
    ///
    /// - Parameters:
    ///   - intent: The broadcast intent.
    ///   - user: Pass `--user` with a user id, `all`, or `current`; `nil` sends to all users.
    ///   - receiverPermission: Pass `--receiver-permission` so only receivers holding it get the
    ///     broadcast.
    ///   - allowBackgroundActivityStarts: Pass `--allow-background-activity-starts` so receivers may
    ///     start activities from the background.
    ///   - async: Pass `--async` to return without waiting for the receivers.
    public func amBroadcast(
        _ intent: AdbIntent,
        user: String? = nil,
        receiverPermission: String? = nil,
        allowBackgroundActivityStarts: Bool = false,
        async: Bool = false
    ) -> Self {
        var args = ArgumentList(["am", "broadcast"])
        args.option("--user", user)
        args.option("--receiver-permission", receiverPermission)
        args.flag("--allow-background-activity-starts", allowBackgroundActivityStarts)
        args.flag("--async", async)
        args.append(contentsOf: intent.arguments)
        return shellOperation(args.arguments)
    }

    // MARK: - Instrumentation

    /// **Mutating**: `adb shell am instrument [-w] [-r] [--user <id>] [-e <key> <value>]... [<option>...] <runner>`
    /// — Run instrumentation tests.
    ///
    /// - Parameters:
    ///   - runner: The `package/runner` instrumentation component.
    ///   - wait: Pass `-w` to wait for the run to finish. Test runners need it: without it `am`
    ///     returns as soon as the instrumentation starts.
    ///   - raw: Pass `-r` for raw, machine-readable output.
    ///   - user: Pass `--user <id>` to run as a specific user id, or `current`.
    ///   - arguments: Instrumentation arguments passed as `-e key value`, sorted by key.
    ///   - options: The other `am instrument` options, in the order given.
    public func amInstrument(
        runner: String,
        wait: Bool = false,
        raw: Bool = false,
        user: String? = nil,
        arguments: [String: String] = [:],
        options: [AdbInstrumentOption] = []
    ) -> Self {
        var args = ArgumentList(["am", "instrument"])
        args.flag("-w", wait)
        args.flag("-r", raw)
        args.option("--user", user)
        for (key, value) in sortedByKey(arguments) {
            args.append(contentsOf: ["-e", key, value])
        }
        args.append(contentsOf: options.flatMap(\.arguments))
        args.append(runner)
        return shellOperation(args.arguments)
    }

    // MARK: - Process control

    /// **Mutating**: `adb shell am force-stop [--user <id>] <package>` — Completely stop the app,
    /// cancelling its alarms and jobs.
    ///
    /// - Parameters:
    ///   - package: The app to stop.
    ///   - user: Pass `--user` with a user id, `all`, or `current`.
    public func amForceStop(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "force-stop"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell am stop-app [--user <id>] <package>` — Stop the app and its
    /// services, keeping its alarms and jobs.
    ///
    /// - Parameters:
    ///   - package: The app to stop.
    ///   - user: Pass `--user` with a user id, `all`, or `current`.
    public func amStopApp(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "stop-app"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell am kill [--user <id>] <package>` — Kill the app's background
    /// processes.
    ///
    /// - Parameters:
    ///   - package: The app whose background processes to kill.
    ///   - user: Pass `--user` with a user id, `all`, or `current`.
    public func amKill(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "kill"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell am kill-all` — Kill every process that is safe to kill.
    public func amKillAll() -> Self {
        shellOperation(["am", "kill-all"])
    }

    /// **Mutating**: `adb shell am crash [--user <id>] <process>` — Induce a VM crash.
    ///
    /// - Parameters:
    ///   - process: A package name or pid.
    ///   - user: Pass `--user <id>`.
    public func amCrash(process: String, user: String? = nil) -> Self {
        shellOperation(["am", "crash"] + option("--user", user) + [process])
    }

    /// `adb shell am package-importance <package>` — Print the app's current importance.
    public func amPackageImportance(package: String) -> Self {
        shellOperation(["am", "package-importance", package])
    }

    /// **Mutating**: `adb shell am send-trim-memory [--user <id>] <process> <level>` — Send a
    /// memory trim event.
    ///
    /// - Parameters:
    ///   - process: A process name or pid.
    ///   - level: The trim level.
    ///   - user: Pass `--user <id>`.
    public func amSendTrimMemory(process: String, level: AdbTrimMemoryLevel, user: String? = nil) -> Self {
        shellOperation(["am", "send-trim-memory"] + option("--user", user) + [process, level.rawValue])
    }

    // MARK: - Debugging and profiling

    /// **Mutating**: `adb shell am set-debug-app [-w] [--persistent] <package>` — Mark the app for
    /// debugging.
    ///
    /// - Parameters:
    ///   - package: The app to debug.
    ///   - waitForDebugger: Pass `-w` to wait for a debugger when the app starts.
    ///   - persistent: Pass `--persistent` to keep the setting across launches.
    public func amSetDebugApp(package: String, waitForDebugger: Bool = false, persistent: Bool = false) -> Self {
        shellOperation(["am", "set-debug-app"] + flag("-w", waitForDebugger) + flag("--persistent", persistent) + [package])
    }

    /// **Mutating**: `adb shell am clear-debug-app` — Clear the app set with
    /// ``amSetDebugApp(package:waitForDebugger:persistent:)``.
    public func amClearDebugApp() -> Self {
        shellOperation(["am", "clear-debug-app"])
    }

    /// **Mutating**: `adb shell am dumpheap [--user <id>] [-n] [-g] [-b <format>] <process> <path>` —
    /// Dump a process's heap to a file on the device.
    ///
    /// - Parameters:
    ///   - process: A process name or pid.
    ///   - path: The file on the device to write.
    ///   - native: Pass `-n` to dump the native heap instead of the managed heap.
    ///   - forceGC: Pass `-g` to force a garbage collection first.
    ///   - bitmapFormat: Pass `-b` to dump bitmap contents in this format.
    ///   - user: Pass `--user <id>` for the user whose process `process` names, or `current`.
    public func amDumpHeap(
        process: String,
        path: String,
        native: Bool = false,
        forceGC: Bool = false,
        bitmapFormat: AdbHeapBitmapFormat? = nil,
        user: String? = nil
    ) -> Self {
        var args = ArgumentList(["am", "dumpheap"])
        args.option("--user", user)
        args.flag("-n", native)
        args.flag("-g", forceGC)
        args.option("-b", bitmapFormat?.rawValue)
        args.append(contentsOf: [process, path])
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell am profile start [--user <id>] [--clock-type <type>] [--profiler-output-version <version>] [--sampling <interval>] [--streaming] <process> <path>`
    /// — Start the profiler on a process.
    ///
    /// - Parameters:
    ///   - process: A process name or pid.
    ///   - path: The file on the device to write.
    ///   - user: Pass `--user <id>` for the user whose process `process` names, or `current`.
    ///   - clockType: Pass `--clock-type`.
    ///   - outputVersion: Pass `--profiler-output-version`.
    ///   - samplingInterval: Pass `--sampling` with the interval between samples, in microseconds.
    ///   - streaming: Pass `--streaming` to stream the output to `path`.
    public func amProfileStart(
        process: String,
        path: String,
        user: String? = nil,
        clockType: AdbProfilerClockType? = nil,
        outputVersion: Int? = nil,
        samplingInterval: Int? = nil,
        streaming: Bool = false
    ) -> Self {
        var args = ArgumentList(["am", "profile", "start"])
        args.option("--user", user)
        args.option("--clock-type", clockType?.rawValue)
        args.option("--profiler-output-version", outputVersion)
        args.option("--sampling", samplingInterval)
        args.flag("--streaming", streaming)
        args.append(contentsOf: [process, path])
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell am profile stop [--user <id>] <process>` — Stop the profiler.
    public func amProfileStop(process: String, user: String? = nil) -> Self {
        shellOperation(["am", "profile", "stop"] + option("--user", user) + [process])
    }

    /// `adb shell am get-config [--days <n>] [--device] [--proto] [--display <id>]` — Print the
    /// device configuration.
    ///
    /// - Parameters:
    ///   - days: Pass `--days` to also print the configurations seen in the last `days` days.
    ///   - deviceConfiguration: Pass `--device` to also print global device configuration.
    ///   - proto: Pass `--proto` for protobuf output (without the `--days` history).
    ///   - display: Pass `--display` for a display other than the default.
    public func amGetConfig(
        days: Int? = nil,
        deviceConfiguration: Bool = false,
        proto: Bool = false,
        display: Int? = nil
    ) -> Self {
        var args = ArgumentList(["am", "get-config"])
        args.option("--days", days)
        args.flag("--device", deviceConfiguration)
        args.flag("--proto", proto)
        args.option("--display", display)
        return shellOperation(args.arguments)
    }

    // MARK: - App standby and background restrictions

    /// **Mutating**: `adb shell am set-inactive [--user <id>] <package> true|false` — Set whether the
    /// app is inactive (idle) for App Standby testing.
    public func amSetInactive(package: String, inactive: Bool, user: String? = nil) -> Self {
        shellOperation(["am", "set-inactive"] + option("--user", user) + [package, inactive ? "true" : "false"])
    }

    /// `adb shell am get-inactive [--user <id>] <package>` — Print whether the app is inactive.
    public func amGetInactive(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "get-inactive"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell am set-standby-bucket [--user <id>] <package> <bucket>` — Put the app
    /// in an App Standby bucket.
    public func amSetStandbyBucket(package: String, bucket: AdbStandbyBucket, user: String? = nil) -> Self {
        shellOperation(["am", "set-standby-bucket"] + option("--user", user) + [package, bucket.rawValue])
    }

    /// `adb shell am get-standby-bucket [--user <id>] <package>` — Print the app's standby bucket.
    public func amGetStandbyBucket(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "get-standby-bucket"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell am make-uid-idle [--user <id>] <package>` — Make the app's uid idle
    /// now if it is in the background and waiting to become idle.
    ///
    /// - Parameters:
    ///   - package: The app whose uid to make idle.
    ///   - user: Pass `--user` with a user id, `all`, or `current`.
    public func amMakeUIDIdle(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "make-uid-idle"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell am set-bg-restriction-level [--user <id>] <package> <level>` — Set the
    /// app's background restriction level.
    public func amSetBackgroundRestrictionLevel(
        package: String,
        level: AdbBackgroundRestrictionLevel,
        user: String? = nil
    ) -> Self {
        shellOperation(["am", "set-bg-restriction-level"] + option("--user", user) + [package, level.rawValue])
    }

    /// `adb shell am get-bg-restriction-level [--user <id>] <package>` — Print the app's background
    /// restriction level.
    public func amGetBackgroundRestrictionLevel(package: String, user: String? = nil) -> Self {
        shellOperation(["am", "get-bg-restriction-level"] + option("--user", user) + [package])
    }

    // MARK: - App compatibility changes

    /// **Mutating**: `adb shell am compat enable [--no-kill] <change> <package>` — Enable a
    /// compatibility change for the app.
    ///
    /// - Parameters:
    ///   - change: The change id or name.
    ///   - package: The app.
    ///   - noKill: Pass `--no-kill` so the app is not killed to apply the change.
    public func amCompatEnable(change: String, package: String, noKill: Bool = false) -> Self {
        shellOperation(["am", "compat", "enable"] + flag("--no-kill", noKill) + [change, package])
    }

    /// **Mutating**: `adb shell am compat disable [--no-kill] <change> <package>` — Disable a
    /// compatibility change for the app.
    ///
    /// - Parameters:
    ///   - change: The change id or name.
    ///   - package: The app.
    ///   - noKill: Pass `--no-kill` so the app is not killed to apply the change.
    public func amCompatDisable(change: String, package: String, noKill: Bool = false) -> Self {
        shellOperation(["am", "compat", "disable"] + flag("--no-kill", noKill) + [change, package])
    }

    /// **Mutating**: `adb shell am compat reset <change> <package>` — Remove the app's override of a
    /// compatibility change. Kills the app.
    public func amCompatReset(change: String, package: String) -> Self {
        shellOperation(["am", "compat", "reset", change, package])
    }

    /// **Mutating**: `adb shell am compat enable-all <targetSdkVersion> <package>` — Enable every
    /// change gated by `targetSDK` for the app.
    public func amCompatEnableAll(targetSDK: Int, package: String) -> Self {
        shellOperation(["am", "compat", "enable-all", String(targetSDK), package])
    }

    /// **Mutating**: `adb shell am compat disable-all <targetSdkVersion> <package>` — Disable every
    /// change gated by `targetSDK` for the app.
    public func amCompatDisableAll(targetSDK: Int, package: String) -> Self {
        shellOperation(["am", "compat", "disable-all", String(targetSDK), package])
    }

    /// **Mutating**: `adb shell am compat reset-all [--no-kill] <package>` — Remove every
    /// compatibility change override for the app.
    ///
    /// - Parameters:
    ///   - package: The app.
    ///   - noKill: Pass `--no-kill` so the app is not killed to apply the reset.
    public func amCompatResetAll(package: String, noKill: Bool = false) -> Self {
        shellOperation(["am", "compat", "reset-all"] + flag("--no-kill", noKill) + [package])
    }

    // MARK: - Users

    /// `adb shell am get-current-user` — Print the id of the foreground user.
    public func amGetCurrentUser() -> Self {
        shellOperation(["am", "get-current-user"])
    }

    /// **Mutating**: `adb shell am switch-user <id>` — Bring a user to the foreground, starting it if
    /// needed.
    public func amSwitchUser(_ userID: Int) -> Self {
        shellOperation(["am", "switch-user", String(userID)])
    }

    /// **Mutating**: `adb shell am start-user [-w] [--display <id>] <id>` — Start a user in the
    /// background.
    ///
    /// - Parameters:
    ///   - userID: The user to start.
    ///   - wait: Pass `-w` to wait until the user is started and unlocked.
    ///   - display: Pass `--display` to start the user visible on that display (devices with
    ///     passenger displays only).
    public func amStartUser(_ userID: Int, wait: Bool = false, display: Int? = nil) -> Self {
        shellOperation(["am", "start-user"] + flag("-w", wait) + option("--display", display) + [String(userID)])
    }

    /// **Mutating**: `adb shell am stop-user [-w] [-f] <id>` — Stop a user.
    ///
    /// - Parameters:
    ///   - userID: The user to stop.
    ///   - wait: Pass `-w` to wait until the user is stopped.
    ///   - force: Pass `-f` to stop it even if it has an unstoppable parent.
    public func amStopUser(_ userID: Int, wait: Bool = false, force: Bool = false) -> Self {
        shellOperation(["am", "stop-user"] + flag("-w", wait) + flag("-f", force) + [String(userID)])
    }
}
