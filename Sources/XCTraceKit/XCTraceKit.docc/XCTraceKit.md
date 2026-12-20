# ``XCTraceKit``

Typed argv builders for `xcrun xctrace`, the command-line interface to Instruments.

## Overview

``XCTrace`` records a trace, imports other formats into one, symbolicates it, and reads it back:
the table of contents, a track's call tree, summary, list, or object graph, a hang report, or an XML
export.

`XCTrace(context:launcher:)` runs `xcrun xctrace` by default. Pass `launcher: .direct(path:)` with
the path `xcrun --find xctrace` reports to skip the `xcrun` lookup on every call.

```swift
let record = XCTrace(context: shell)
    .record(
        .launch(executable: "build/ExampleApp.app", environment: ["MODE": "profile"]),
        template: "Time Profiler",
        output: "build/profile.trace",
        timeLimit: .seconds(10)
    )
// record.command().arguments == ["xctrace", "record", "--template", "Time Profiler",
//     "--output", "build/profile.trace", "--time-limit", "10s", "--env", "MODE=profile",
//     "--launch", "--", "build/ExampleApp.app"]

let calls = XCTrace(context: shell)
    .show("build/profile.trace", track: "Time Profiler", detail: .calltree("Profile"), format: .json)
```

A recording is long-running: it ends when its time limit passes, the launched process exits, or
`xctrace` receives SIGINT. Start it with `spawn()` or bound it with a timeout.

Every operation that reads a trace passes it as `--input`. The recording target renders last,
because everything after `--launch --` belongs to the launched process. Options of `show` that apply
to the detail named before them (`--focus`, `--function`, `--resolve`, `--source`) go in
``XCTrace/trailingArguments(_:)`` in the order the tool should read them.

The wrapper does not decode `xctrace` output.

## Topics

### Command family

- ``XCTrace``

### Recording

- ``XCTraceRecordTarget``
- ``XCTraceDuration``

### Reading traces

- ``XCTraceExportQuery``
- ``XCTraceDetail``
- ``XCTraceTimeRange``
- ``XCTraceSort``
- ``XCTraceListSubject``
- ``XCTraceLimit``
- ``XCTraceTriageStyle``
- ``XCTraceTextFormat``
- ``XCTraceShowFormat``
