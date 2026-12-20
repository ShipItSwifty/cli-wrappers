import SwiftyShell
import Testing

@testable import AndroidCLIKit

private let app = "1:123456789012:android:0123456789abcdef"

@Suite("AndroidCLI profiler and signals")
struct AndroidCLIProfilerTests {
    private static func cli() -> AndroidCLI {
        AndroidCLI(context: ShellContext(environment: [:]), executablePath: "android")
    }

    @Test(
        "Every profiler operation emits its full argv",
        arguments: [
            (
                { @Sendable in $0.profilerHeapdumpCapture(process: .name("com.example.app")) },
                ["profiler", "heapdump", "capture", "--process=com.example.app"]
            ),
            (
                { @Sendable in
                    $0.profilerHeapdumpCapture(
                        process: .pid(1234), type: .hprof(gc: true), output: "dump.hprof", session: "my-dump", timeout: 60,
                        device: "emulator-5554")
                },
                [
                    "profiler", "heapdump", "capture", "--pid=1234", "--type=hprof", "--gc", "--output=dump.hprof", "--session=my-dump",
                    "--timeout=60", "--device=emulator-5554",
                ]
            ),
            (
                { @Sendable in $0.profilerHeapdumpCapture(process: .name("com.example.app:service"), type: .hprof()) },
                ["profiler", "heapdump", "capture", "--process=com.example.app:service", "--type=hprof"]
            ),
            (
                { @Sendable in $0.profilerHeapdumpCapture(process: .name("com.example.app"), type: .perfetto) },
                ["profiler", "heapdump", "capture", "--process=com.example.app", "--type=perfetto"]
            ),
            ({ @Sendable in $0.profilerSessionList() }, ["profiler", "session", "list"]),
            ({ @Sendable in $0.profilerSessionList(all: true) }, ["profiler", "session", "list", "--all"]),
            ({ @Sendable in $0.profilerSessionStatus() }, ["profiler", "session", "status"]),
            (
                { @Sendable in $0.profilerSessionStatus(device: "emulator-5554", session: "my-dump") },
                ["profiler", "session", "status", "--device=emulator-5554", "--session=my-dump"]
            ),
            ({ @Sendable in $0.profilerSessionTerminate() }, ["profiler", "session", "terminate"]),
            (
                { @Sendable in $0.profilerSessionTerminate(session: "my-dump") },
                ["profiler", "session", "terminate", "--session=my-dump"]
            ),
            ({ @Sendable in $0.profilerSystemtracePrepare() }, ["profiler", "systemtrace", "prepare"]),
            (
                { @Sendable in
                    $0.profilerSystemtracePrepare(
                        package: "com.example.app", activity: ".MainActivity", launch: true, preset: .graphics, enable: [.cpu],
                        disable: [.cpuSyscalls, .gpuCounters], device: "emulator-5554", session: "s1")
                },
                [
                    "profiler", "systemtrace", "prepare", "--package=com.example.app", "--activity=.MainActivity", "--launch",
                    "--preset=graphics", "--enable=cpu", "--disable=cpu.syscalls", "--disable=gpu.counters", "--device=emulator-5554",
                    "--session=s1",
                ]
            ),
            ({ @Sendable in $0.profilerSystemtraceStart() }, ["profiler", "systemtrace", "start"]),
            (
                { @Sendable in
                    $0.profilerSystemtraceStart(
                        package: "com.example.app", launch: true, preset: .default, enable: [.composeRecomposition], duration: 10,
                        wait: true, keepSession: true, output: "trace.perfetto-trace", device: "emulator-5554", session: "s1")
                },
                [
                    "profiler", "systemtrace", "start", "--package=com.example.app", "--launch", "--preset=default",
                    "--enable=compose.recomposition", "--duration=10", "--wait", "--keep-session", "--output=trace.perfetto-trace",
                    "--device=emulator-5554", "--session=s1",
                ]
            ),
            ({ @Sendable in $0.profilerSystemtraceStop() }, ["profiler", "systemtrace", "stop"]),
            (
                { @Sendable in $0.profilerSystemtraceStop(keepSession: true, device: "emulator-5554", session: "s1") },
                ["profiler", "systemtrace", "stop", "--keep-session", "--device=emulator-5554", "--session=s1"]
            ),
        ] as [(@Sendable (AndroidCLI) -> AndroidCLI, [String])]
    )
    func profilerOperations(build: @Sendable (AndroidCLI) -> AndroidCLI, expected: [String]) {
        let command = build(Self.cli()).command()
        #expect(command.executableName == "android")
        #expect(command.arguments == expected)
    }

    @Test(
        "Every signals operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.signalsContext() }, ["signals", "context"]),
            (
                { @Sendable in $0.signalsContext(firebaseProject: "example-project", format: .json) },
                ["signals", "context", "--firebase-project=example-project", "--format=json"]
            ),
            ({ @Sendable in $0.signalsCrashesList(firebaseApp: app) }, ["signals", "crashes", "--firebase-app=\(app)", "list"]),
            (
                { @Sendable in
                    $0.signalsCrashesList(
                        firebaseApp: app,
                        filter: AndroidCLISignalsFilter(apiLevel: "API 34", appVersion: "1.2.3 (1042)", devices: ["Pixel 8", "Samsung"]),
                        type: .nonFatal, sortBy: .users, minEventCount: 0, minUserCount: 5, limit: 10, timeframe: .last24Hours,
                        format: .json)
                },
                [
                    "signals", "crashes", "--firebase-app=\(app)", "list", "--api-level=API 34", "--app-version=1.2.3 (1042)",
                    "--device=Pixel 8", "--device=Samsung", "--type=non-fatal", "--sort-by=users", "--min-event-count=0",
                    "--min-user-count=5", "--limit=10", "--timeframe=24h", "--format=json",
                ]
            ),
            (
                { @Sendable in $0.signalsCrashesDescribe(issueID: "firebase/abc123", firebaseApp: app) },
                ["signals", "crashes", "--firebase-app=\(app)", "describe", "firebase/abc123"]
            ),
            (
                { @Sendable in
                    $0.signalsCrashesDescribe(
                        issueID: "firebase/abc123", firebaseApp: app, include: [.stack, .logs, .keys], sampleID: "s-1",
                        timeframe: .last90Days,
                        format: .text)
                },
                [
                    "signals", "crashes", "--firebase-app=\(app)", "describe", "--include=stack,logs,keys", "--sample-id=s-1",
                    "--timeframe=90d", "--format=text", "firebase/abc123",
                ]
            ),
            (
                { @Sendable in $0.signalsCrashesFacets(dimensions: [.appVersion], firebaseApp: app) },
                ["signals", "crashes", "--firebase-app=\(app)", "facets", "app-version"]
            ),
            (
                { @Sendable in
                    $0.signalsCrashesFacets(
                        dimensions: [.apiLevel, .device], firebaseApp: app, filter: AndroidCLISignalsFilter(appVersion: "1.2.3"),
                        type: .anr,
                        limit: 10, timeframe: .last7Days, format: .json)
                },
                [
                    "signals", "crashes", "--firebase-app=\(app)", "facets", "--app-version=1.2.3", "--type=anr", "--limit=10",
                    "--timeframe=7d", "--format=json", "api-level", "device",
                ]
            ),
            (
                { @Sendable in $0.signalsCrashesSamples(issueID: "firebase/abc123", firebaseApp: app) },
                ["signals", "crashes", "--firebase-app=\(app)", "samples", "firebase/abc123"]
            ),
            (
                { @Sendable in
                    $0.signalsCrashesSamples(
                        issueID: "firebase/abc123", firebaseApp: app, filter: AndroidCLISignalsFilter(apiLevel: "34"), limit: 3,
                        timeframe: .last30Days, format: .json)
                },
                [
                    "signals", "crashes", "--firebase-app=\(app)", "samples", "--api-level=34", "--limit=3", "--timeframe=30d",
                    "--format=json", "firebase/abc123",
                ]
            ),
            ({ @Sendable in $0.signalsHeapsList(firebaseApp: app) }, ["signals", "heaps", "--firebase-app=\(app)", "list"]),
            (
                { @Sendable in
                    $0.signalsHeapsList(
                        firebaseApp: app, filter: AndroidCLISignalsFilter(devices: ["Pixel 8"]), kind: .oom, sortBy: .size, limit: 20,
                        timeframe: .last60Days, format: .json)
                },
                [
                    "signals", "heaps", "--firebase-app=\(app)", "list", "--device=Pixel 8", "--kind=oom", "--sort-by=size", "--limit=20",
                    "--timeframe=60d", "--format=json",
                ]
            ),
            (
                { @Sendable in $0.signalsHeapsDescribe(heapID: "firebase/6aa1", firebaseApp: app, include: [.keys, .logs], format: .json) },
                ["signals", "heaps", "--firebase-app=\(app)", "describe", "--include=keys,logs", "--format=json", "firebase/6aa1"]
            ),
            (
                { @Sendable in $0.signalsHeapsDownload(heapIDs: ["firebase/6aa1", "firebase/7bb2"], firebaseApp: app, output: "/tmp/heaps")
                },
                ["signals", "heaps", "--firebase-app=\(app)", "download", "--output=/tmp/heaps", "firebase/6aa1", "firebase/7bb2"]
            ),
            (
                { @Sendable in
                    $0.signalsHeapsDownload(
                        heapIDs: ["firebase/6aa1"], firebaseApp: app, output: "/tmp/my heaps", force: true, format: .json)
                },
                [
                    "signals", "heaps", "--firebase-app=\(app)", "download", "--output=/tmp/my heaps", "--force", "--format=json",
                    "firebase/6aa1",
                ]
            ),
        ] as [(@Sendable (AndroidCLI) -> AndroidCLI, [String])]
    )
    func signalsOperations(build: @Sendable (AndroidCLI) -> AndroidCLI, expected: [String]) {
        let command = build(Self.cli()).command()
        #expect(command.executableName == "android")
        #expect(command.arguments == expected)
    }

    @Test("Value sets carry the tool's values")
    func values() {
        #expect(AndroidCLITracePreset.allCases.map(\.rawValue) == ["default", "graphics"])
        #expect(
            [
                AndroidCLITraceOption.cpu, .gpu, .vulkan, .compose, .cpuFreq, .cpuSched, .cpuSyscalls, .cpuSlices, .gpuFreq, .gpuMemory,
                .gpuWorkPeriod, .gpuFrameLifecycle, .gpuCounters, .vulkanCPUTiming, .vulkanDebugNames, .vulkanScreenshots,
                .composeComposition, .composeRecomposition,
            ].map(\.rawValue) == [
                "cpu", "gpu", "vulkan", "compose", "cpu.freq", "cpu.sched", "cpu.syscalls", "cpu.slices", "gpu.freq", "gpu.memory",
                "gpu.work-period", "gpu.frame-lifecycle", "gpu.counters", "vulkan.cpu-timing", "vulkan.debug-names",
                "vulkan.screenshots", "compose.composition", "compose.recomposition",
            ])
        #expect(AndroidCLISignalsTimeframe.allCases.map(\.rawValue) == ["24h", "7d", "30d", "60d", "90d"])
        #expect(AndroidCLIIssueType.allCases.map(\.rawValue) == ["crash", "anr", "non-fatal"])
        #expect(AndroidCLICrashSort.allCases.map(\.rawValue) == ["users", "events"])
        #expect(AndroidCLICrashDimension.allCases.map(\.rawValue) == ["app-version", "api-level", "device"])
        #expect(AndroidCLICrashSection.allCases.map(\.rawValue) == ["all", "stack", "distributions", "metadata", "logs", "keys"])
        #expect(AndroidCLIHeapSection.allCases.map(\.rawValue) == ["all", "keys", "logs"])
        #expect(AndroidCLIHeapKind.allCases.map(\.rawValue) == ["oom", "mlk", "all"])
        #expect(AndroidCLIHeapSort.allCases.map(\.rawValue) == ["time", "size"])
        #expect(AndroidCLISignalsFilter().arguments.isEmpty)
    }
}
