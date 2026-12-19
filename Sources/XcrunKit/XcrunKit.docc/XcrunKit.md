# ``XcrunKit``

Typed argv builders for `xcrun` and the tools it launches: `simctl`, `xcresulttool`, `xccov`, and `agvtool`.

## Overview

Every family here runs through `xcrun`, so each initializer takes an `executablePath` for the `xcrun`
binary. ``Simctl`` models simulator management, including app launch with arguments and environment.
``XCResultTool`` reads `.xcresult` bundles and ``Xccov`` reads their coverage.

```swift
let launch = Simctl(context: shell)
    .launch(
        "booted", bundleIdentifier: "com.example.app",
        arguments: ["-ui-test"], environment: ["MODE": "test"], terminateRunning: true
    )
```

Read a simulator's unified log with `log show`, bound the run with a timeout, and decode structured styles:

```swift
let result = try await Simctl(context: shell)
    .timeout(.seconds(30))
    .readLog("booted", options: .init(last: .minutes(5), style: .ndjson, predicate: "subsystem == \"com.example.app\""))
let entries = try result.entries()
```

``SimctlCommand/logStream(_:options:)`` builds `log stream`, which never ends on its own: run it with a
timeout, or spawn it and tear it down.

## Topics

### Simulators

- ``Simctl``
- ``SimctlCommand``
- ``SimctlListTarget``
- ``SimctlLaunchConsole``

### Simulator logs

- ``SimctlLogShowOptions``
- ``SimctlLogStreamOptions``
- ``SimctlLogStyle``
- ``SimctlLogDuration``
- ``SimctlLogLevel``
- ``SimctlLogEventType``
- ``SimctlLogResult``
- ``SimctlLogEntry``
- ``SimctlLogParseError``

### Result bundles and coverage

- ``XCResultTool``
- ``XCResultLogType``
- ``XCResultExportKind``
- ``Xccov``
- ``XccovScope``

### Versioning

- ``Agvtool``

### The `xcrun` front end

- ``Xcrun``
- ``XcrunOption``
