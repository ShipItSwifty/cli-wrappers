# ``FlutterKit``

Typed argv builders for the `flutter` CLI.

## Overview

``Flutter`` models dependency resolution, analysis, builds, tests, device and emulator listings,
installing, running, and `flutter drive`. Each build artifact is a ``FlutterBuildTarget`` case
whose payload holds only the flags that artifact accepts, so an option that does not apply to a
target does not compile.

Pass `prefix:` to run Flutter through a version manager: `Flutter(prefix: ["fvm"])` runs
`fvm flutter …`.

```swift
let flutter = Flutter(context: shell, prefix: ["fvm"])

let dependencies = try await flutter.pubGet(enforceLockfile: true).run()
let ipa = try await flutter.build(
    .ipa(mode: .release, flavor: "production", dartDefines: ["API_HOST": "api.example.test"], export: .method(.adHoc))
).run()
let tests = try await flutter.test(machine: true, coverage: true).run()
```

`machine: true` prints newline-delimited JSON events instead of the human-readable report.
``Flutter/runApp(device:mode:flavor:target:dartDefines:dartDefineFromFiles:pub:useApplicationBinary:route:dartEntrypointArgs:hot:build:startPaused:traceStartup:pidFile:trackWidgetCreation:deviceUser:deviceTimeout:deviceConnection:machine:)`` stays attached to the app, so
spawn it instead of awaiting `run()`.

## Topics

### Command family

- ``Flutter``

### Builds

- ``FlutterBuildTarget``
- ``FlutterBuildMode``
- ``FlutterIPAExport``
- ``FlutterExportMethod``
