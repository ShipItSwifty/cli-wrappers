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

let calls = XCTrace(context: shell)
    .show("build/profile.trace", track: "Time Profiler", detail: .calltree("Profile"), format: .json)
```

A recording is long-running: it ends when its time limit passes, the launched process exits, or
`xctrace` receives SIGINT. Start it with `spawn()` or bound it with a timeout. The time limit and
window are Swift `Duration` values, rendered in whole milliseconds (`10000ms`), the unit both
`--time-limit` and `--window` accept. A sub-millisecond remainder rounds up, so a positive duration
never renders the `0ms` that `xctrace` rejects for both.

``XCTrace/quiet(_:)`` persists across operations, but `xctrace list` and `xctrace version` reject
`--quiet`, so ``XCTrace/list(_:)`` and ``XCTrace/version()`` never render it.
``XCTrace/symbolicate(_:output:dsym:)`` without an `output` rewrites the trace in place, so it is
**Mutating** then.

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
