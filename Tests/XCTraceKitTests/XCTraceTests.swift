import SwiftyShell
import Testing
import XcrunKit

@testable import XCTraceKit

@Suite("XCTrace")
struct XCTraceTests {
    private static func xctrace() -> XCTrace {
        XCTrace(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun xctrace",
        arguments: [
            ({ @Sendable in $0.record(.allProcesses) }, ["record", "--all-processes"]),
            ({ @Sendable in $0.record(.attach("4215")) }, ["record", "--attach", "4215"]),
            (
                { @Sendable in
                    $0.record(
                        .attach("ExampleApp"),
                        template: "Time Profiler",
                        output: "profile.trace",
                        device: "00008110-000000000000001E",
                        instruments: ["Hangs", "Points of Interest"],
                        timeLimit: .seconds(5),
                        window: .milliseconds(500),
                        runName: "Run 2",
                        appendRun: true,
                        packages: ["A.instrdst", "B.instrdst"],
                        noPrompt: true,
                        notifyTracingStarted: "com.example.tracing-started",
                        recordingOptions: "options.json"
                    )
                },
                [
                    "record", "--template", "Time Profiler", "--output", "profile.trace", "--device", "00008110-000000000000001E",
                    "--instrument", "Hangs", "--instrument", "Points of Interest", "--time-limit", "5000ms", "--window", "500ms",
                    "--run-name",
                    "Run 2", "--append-run", "--package", "A.instrdst", "--package", "B.instrdst", "--no-prompt",
                    "--notify-tracing-started", "com.example.tracing-started", "--recording-options", "options.json", "--attach",
                    "ExampleApp",
                ]
            ),
            ({ @Sendable in $0.showRecordingOptions() }, ["record", "--show-recording-options"]),
            (
                { @Sendable in
                    $0.showRecordingOptions(template: "Time Profiler", instruments: ["Processor Trace"], packages: ["A.instrdst"])
                },
                [
                    "record", "--show-recording-options", "--template", "Time Profiler", "--instrument", "Processor Trace", "--package",
                    "A.instrdst",
                ]
            ),
            ({ @Sendable in $0.importFile("system.logarchive") }, ["import", "--input", "system.logarchive"]),
            (
                { @Sendable in
                    $0.importFile(
                        "trace001.ktrace",
                        output: "system.trace",
                        template: "System Trace",
                        instruments: ["os_signpost"],
                        runName: "Initial Import",
                        packages: ["A.instrdst"],
                        appendRun: true
                    )
                },
                [
                    "import", "--input", "trace001.ktrace", "--output", "system.trace", "--template", "System Trace", "--instrument",
                    "os_signpost", "--run-name", "Initial Import", "--package", "A.instrdst", "--append-run",
                ]
            ),
            ({ @Sendable in $0.export("input.trace", query: .toc) }, ["export", "--input", "input.trace", "--toc"]),
            (
                { @Sendable in $0.export("input.trace", query: .xpath("/trace-toc/run[@number=\"1\"]"), output: "out.xml") },
                ["export", "--input", "input.trace", "--xpath", "/trace-toc/run[@number=\"1\"]", "--output", "out.xml"]
            ),
            (
                { @Sendable in
                    $0.export("trace.atrc", query: .har, template: "Network", instruments: ["HTTP Traffic"], packages: ["A.instrdst"])
                },
                [
                    "export", "--input", "trace.atrc", "--har", "--template", "Network", "--instrument", "HTTP Traffic", "--package",
                    "A.instrdst",
                ]
            ),
            ({ @Sendable in $0.symbolicate("input.trace") }, ["symbolicate", "--input", "input.trace"]),
            (
                { @Sendable in $0.symbolicate("input.trace", output: "symbolicated.trace", dsym: "ExampleApp.dSYM") },
                ["symbolicate", "--input", "input.trace", "--output", "symbolicated.trace", "--dsym", "ExampleApp.dSYM"]
            ),
            ({ @Sendable in $0.triage("hangs.atrc") }, ["triage", "--input", "hangs.atrc"]),
            (
                { @Sendable in $0.triage("recording.trace", process: "79311", run: "2", style: .hangs, limit: .count(5), format: .markdown)
                },
                [
                    "triage", "--input", "recording.trace", "--process", "79311", "--run", "2", "--style", "hangs", "--limit", "5",
                    "--format", "markdown",
                ]
            ),
            (
                { @Sendable in $0.triage("recording.trace", limit: .unlimited) },
                ["triage", "--input", "recording.trace", "--limit", "none"]
            ),
            (
                { @Sendable in $0.show("recording.trace", track: "Time Profiler", detail: .calltree("Profile")) },
                ["show", "--input", "recording.trace", "--track", "Time Profiler", "--calltree", "Profile"]
            ),
            (
                { @Sendable in
                    $0.show(
                        "recording.trace",
                        track: "ExampleApp/Main Thread",
                        detail: .list("Run Loop Busy Intervals", includeBacktraces: true),
                        run: "1",
                        timeRange: .duration(start: "1s", length: "500ms"),
                        format: .json,
                        sort: XCTraceSort("Duration", ascending: true),
                        hideIDs: true,
                        includeSourceInfo: true
                    )
                },
                [
                    "show", "--input", "recording.trace", "--track", "ExampleApp/Main Thread", "--list", "Run Loop Busy Intervals",
                    "--include-backtraces", "--run", "1", "--time-start", "1s", "--duration", "500ms", "--format", "json", "--sort",
                    "Duration", "--ascending", "--hide-ids", "--include-source-info",
                ]
            ),
            ({ @Sendable in $0.toc("recording.trace") }, ["toc", "--input", "recording.trace"]),
            (
                { @Sendable in $0.toc("recording.trace", run: "2", format: .markdown) },
                ["toc", "--input", "recording.trace", "--run", "2", "--format", "markdown"]
            ),
            ({ @Sendable in $0.list(.devices) }, ["list", "devices"]),
            ({ @Sendable in $0.list(.templates()) }, ["list", "templates"]),
            ({ @Sendable in $0.list(.templates(verbose: true)) }, ["list", "templates", "--verbose"]),
            ({ @Sendable in $0.list(.instruments(verbose: true)) }, ["list", "instruments", "--verbose"]),
            ({ @Sendable in $0.list(.runs(input: "recording.trace")) }, ["list", "runs", "--input", "recording.trace"]),
            (
                { @Sendable in $0.list(.runs(input: "recording.trace", verbose: true)) },
                ["list", "runs", "--input", "recording.trace", "--verbose"]
            ),
            (
                { @Sendable in $0.list(.tracks(input: "recording.trace", type: "Process/Thread")) },
                ["list", "tracks", "--input", "recording.trace", "--type", "Process/Thread"]
            ),
            ({ @Sendable in $0.version() }, ["version"]),
        ] as [(@Sendable (XCTrace) -> XCTrace, [String])]
    )
    func operations(build: @Sendable (XCTrace) -> XCTrace, expected: [String]) {
        let command = build(Self.xctrace()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["xctrace"] + expected)
    }

    @Test("A direct launcher runs xctrace's own executable")
    func directLauncher() {
        let command = XCTrace(context: ShellContext(environment: [:]), launcher: .direct(path: "/opt/xctrace")).version().command()
        #expect(command.executableName == "/opt/xctrace")
        #expect(command.arguments == ["version"])
    }

    @Test(
        "Each show detail renders its own flags",
        arguments: [
            (XCTraceDetail.calltree("Profile"), ["--calltree", "Profile"]),
            (XCTraceDetail.calltree("Profile", topFunctions: true), ["--calltree", "Profile", "--top-functions"]),
            (XCTraceDetail.summary("Summary: All Updates"), ["--summary", "Summary: All Updates"]),
            (XCTraceDetail.list("Updates"), ["--list", "Updates"]),
            (XCTraceDetail.list("Updates", includeBacktraces: true), ["--list", "Updates", "--include-backtraces"]),
            (XCTraceDetail.objectGraph("Task Forest"), ["--object-graph", "Task Forest"]),
            (
                XCTraceDetail.objectGraph("Task Forest", seeds: ["1201", "1202"], depth: .count(3)),
                ["--object-graph", "Task Forest", "--seed", "1201,1202", "--depth", "3"]
            ),
            (
                XCTraceDetail.objectGraph("Task Forest", seeds: ["all"], depth: .unlimited),
                ["--object-graph", "Task Forest", "--seed", "all", "--depth", "none"]
            ),
        ]
    )
    func details(detail: XCTraceDetail, expected: [String]) {
        #expect(detail.arguments == expected)
        #expect(
            Self.xctrace().show("t.trace", track: "T", detail: detail).command().arguments == [
                "xctrace", "show", "--input", "t.trace", "--track", "T",
            ] + expected)
    }

    @Test(
        "Time ranges and sort orders render their flags",
        arguments: [
            (XCTraceTimeRange.span(start: "1s", end: nil).arguments, ["--time-start", "1s"]),
            (XCTraceTimeRange.span(start: "1s", end: "2s").arguments, ["--time-start", "1s", "--time-end", "2s"]),
            (XCTraceTimeRange.duration(start: "0s", length: "250ms").arguments, ["--time-start", "0s", "--duration", "250ms"]),
            (XCTraceSort("Weight").arguments, ["--sort", "Weight"]),
            (XCTraceSort("Weight", ascending: true).arguments, ["--sort", "Weight", "--ascending"]),
            (XCTraceSort("Weight", ascending: false).arguments, ["--sort", "Weight", "--descending"]),
        ]
    )
    func rangesAndSorts(arguments: [String], expected: [String]) {
        #expect(arguments == expected)
    }

    @Test("A launch target renders last, after --launch --, with its own dash arguments")
    func launchTarget() {
        let target = XCTraceRecordTarget.launch(
            executable: "/tmp/ExampleApp/tool",
            arguments: ["--verbose", "-x", "two words"],
            environment: ["ZED": "last", "ALPHA": "first value"],
            stdin: "-",
            stdout: "out.txt"
        )
        #expect(
            target.arguments == [
                "--env", "ALPHA=first value", "--env", "ZED=last", "--target-stdin", "-", "--target-stdout", "out.txt", "--launch", "--",
                "/tmp/ExampleApp/tool", "--verbose", "-x", "two words",
            ])
        let command = Self.xctrace().quiet().record(target, template: "Allocations").trailingArguments(["--new-flag"]).command()
        #expect(
            command.arguments == [
                "xctrace", "record", "--template", "Allocations", "--quiet", "--new-flag", "--env", "ALPHA=first value", "--env",
                "ZED=last", "--target-stdin", "-", "--target-stdout", "out.txt", "--launch", "--", "/tmp/ExampleApp/tool", "--verbose",
                "-x", "two words",
            ])
        #expect(XCTraceRecordTarget.launch(executable: "ExampleApp.app").arguments == ["--launch", "--", "ExampleApp.app"])
    }

    @Test("quiet persists across operations, in either call order, and skips list and version")
    func quietPersists() {
        let quiet = Self.xctrace().quiet()
        #expect(quiet.toc("t.trace").command().arguments == ["xctrace", "toc", "--input", "t.trace", "--quiet"])
        #expect(Self.xctrace().toc("t.trace").quiet().command().arguments == ["xctrace", "toc", "--input", "t.trace", "--quiet"])
        #expect(Self.xctrace().list(.devices).quiet().command().arguments == ["xctrace", "list", "devices"])
        #expect(quiet.list(.templates(verbose: true)).command().arguments == ["xctrace", "list", "templates", "--verbose"])
        #expect(quiet.list(.devices).toc("t.trace").command().arguments == ["xctrace", "toc", "--input", "t.trace", "--quiet"])
        #expect(quiet.version().command().arguments == ["xctrace", "version"])
        #expect(quiet.version().symbolicate("t.trace").command().arguments == ["xctrace", "symbolicate", "--input", "t.trace", "--quiet"])
    }

    @Test("quiet keeps the last value")
    func quietIsIdempotent() {
        #expect(Self.xctrace().quiet().quiet().toc("t.trace").command().arguments == ["xctrace", "toc", "--input", "t.trace", "--quiet"])
        #expect(Self.xctrace().quiet().quiet(false).toc("t.trace").command().arguments == ["xctrace", "toc", "--input", "t.trace"])
    }

    @Test("Selecting another operation drops the previous target, positionals, and trailing arguments")
    func operationReplacement() {
        let recording = Self.xctrace().record(.launch(executable: "tool", arguments: ["a"])).trailingArguments(["--x"])
        #expect(recording.toc("t.trace").command().arguments == ["xctrace", "toc", "--input", "t.trace"])
        #expect(recording.record(.allProcesses).command().arguments == ["xctrace", "record", "--all-processes"])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.xctrace().quiet().custom(["future", "x"]).command().arguments == ["xctrace", "future", "x", "--quiet"])
        #expect(Self.xctrace().custom([]).command().arguments == ["xctrace"])
        let show = Self.xctrace().show("t.trace", track: "SwiftUI", detail: .summary("Summary: All Updates"))
        let base = ["xctrace", "show", "--input", "t.trace", "--track", "SwiftUI", "--summary", "Summary: All Updates"]
        #expect(
            show.trailingArguments(["--focus", "12885208744:1", "--list", "Updates"]).command().arguments == base + [
                "--focus", "12885208744:1", "--list", "Updates",
            ])
        #expect(show.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == base + ["-b"])
        #expect(show.trailingArguments(["-a"]).trailingArguments([]).command().arguments == base)
    }

    @Test(
        "Durations render in whole milliseconds, rounded up, the unit --time-limit and --window both accept",
        arguments: [
            (Duration.milliseconds(500), "500ms"),
            (.seconds(5), "5000ms"),
            (.seconds(90), "90000ms"),
            (.seconds(7200), "7200000ms"),
            (.milliseconds(1500), "1500ms"),
            (.microseconds(2001), "3ms"),
            (.microseconds(2999), "3ms"),
            (.microseconds(3000), "3ms"),
            (.nanoseconds(1), "1ms"),
            (.microseconds(999), "1ms"),
            (.zero, "0ms"),
            (.microseconds(-1500), "-1ms"),
            (.seconds(Int64.max), "\(Int64.max)ms"),
            (.seconds(Int64.max / 1000) + .milliseconds(Int64.max % 1000) + .nanoseconds(1), "\(Int64.max)ms"),
            (.seconds(Int64.min), "\(Int64.min)ms"),
        ]
    )
    func durations(duration: Duration, expected: String) {
        #expect(
            Self.xctrace().record(.allProcesses, timeLimit: duration, window: duration).command().arguments == [
                "xctrace", "record", "--time-limit", expected, "--window", expected, "--all-processes",
            ])
    }

    @Test("Values with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(
            Self.xctrace().export("-My Trace.trace", query: .xpath("-x"), output: "My Out.xml").command().arguments == [
                "xctrace", "export", "--input", "-My Trace.trace", "--xpath", "-x", "--output", "My Out.xml",
            ])
        #expect(Self.xctrace().record(.attach("-My App")).command().arguments == ["xctrace", "record", "--attach", "-My App"])
    }

    @Test("Raw values match xctrace help")
    func rawValues() {
        #expect(XCTraceTriageStyle.allCases.map(\.rawValue) == ["hangs"])
        #expect(XCTraceTextFormat.allCases.map(\.rawValue) == ["text", "markdown"])
        #expect(XCTraceShowFormat.allCases.map(\.rawValue) == ["text", "markdown", "json"])
        #expect(XCTraceLimit.count(10).argumentValue == "10")
        #expect(XCTraceLimit.unlimited.argumentValue == "none")
        #expect(XCTraceExportQuery.toc.arguments == ["--toc"])
        #expect(XCTraceExportQuery.har.arguments == ["--har"])
    }
}
