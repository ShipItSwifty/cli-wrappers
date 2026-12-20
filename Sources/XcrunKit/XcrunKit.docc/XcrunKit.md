# ``XcrunKit``

Typed argv builders for `xcrun` and the tools it launches: `simctl`, `xcresulttool`, `xccov`, and `agvtool`.

## Overview

Each tool that ships inside Xcode takes an ``XcrunLauncher``: by default it runs as `xcrun <tool> …`,
and `.direct(path:)` runs the tool's own executable instead. ``Simctl`` models simulator
management, including app launch with arguments and environment. ``XCResultTool`` reads `.xcresult`
bundles and ``Xccov`` reads their coverage.

Options such as ``Simctl/deviceSet(_:)`` persist; selecting an operation replaces the previous one
with its arguments. A `device` is a device UDID, a device name, or `booted`.

```swift
let launch = Simctl(context: shell)
    .launch(
        device: "booted", bundleID: "com.example.app",
        arguments: ["-ui-test"], environment: ["MODE": "test"], terminateRunning: true
    )

let set = Simctl(context: shell, launcher: .direct(path: simctlPath))
    .deviceSet("/tmp/ExampleDevices")
    .list(.devices, json: true)
```

Read a simulator's unified log with `log show`, bound the run with a timeout, and decode structured styles:

```swift
let result = try await Simctl(context: shell)
    .timeout(.seconds(30))
    .readLog(
        device: "booted",
        options: SimctlLogShowOptions(last: .minutes(5), style: .ndjson, predicate: "subsystem == \"com.example.app\"")
    )
let entries = try result.entries()
```

``SimctlCommand/logStream(device:options:)`` builds `log stream`, which never ends on its own: run it
with a timeout, or spawn it and tear it down.

## Topics

### Launching Xcode tools

- ``XcrunLauncher``

### Simulators

- ``Simctl``
- ``SimctlCommand``
- ``SimctlListTarget``
- ``SimctlJSONDestination``
- ``SimctlArchitecture``
- ``SimctlLaunchOutput``
- ``SimctlAppContainer``

### Simulator state

- ``SimctlPrivacyAction``
- ``SimctlPrivacyService``
- ``SimctlLocationAction``
- ``SimctlCoordinate``
- ``SimctlLocationPacing``
- ``SimctlStatusBarAction``
- ``SimctlStatusBarOverride``
- ``SimctlStatusBarDataNetwork``
- ``SimctlStatusBarWiFiMode``
- ``SimctlStatusBarCellularMode``
- ``SimctlStatusBarBatteryState``
- ``SimctlUIOption``
- ``SimctlAppearance``
- ``SimctlContentSize``
- ``SimctlKeychainAction``

### Simulator IO and runtimes

- ``SimctlIOOperation``
- ``SimctlVideoCodec``
- ``SimctlMaskPolicy``
- ``SimctlScreenshotType``
- ``SimctlScreenConfigOperation``
- ``SimctlRuntimeOperation``
- ``SimctlRuntimeDeleteTarget``
- ``SimctlPersonalizationAction``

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
- ``XCResultObjectFormat``
- ``XCResultExport``
- ``XCResultComparisonCategory``
- ``XCResultSchemaCommand``
- ``Xccov``
- ``XccovSource``
- ``XccovReportScope``
- ``XccovArchiveScope``

### Versioning

- ``Agvtool``
- ``AgvtoolTerseness``
- ``AgvtoolSCM``

### The `xcrun` front end

- ``Xcrun``
- ``XcrunOption``
