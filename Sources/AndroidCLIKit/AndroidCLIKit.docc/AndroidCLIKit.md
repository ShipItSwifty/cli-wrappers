# ``AndroidCLIKit``

Typed argv builders for Google's `android` command-line tool, plus decoders for its output.

## Overview

``AndroidCLI`` complements Gradle and `adb`: it creates projects from templates, installs and runs
APKs, dumps the on-screen layout, captures screenshots, manages emulators and SDK packages, and
drives Android Studio. The global options ``AndroidCLI/sdk(_:)`` and ``AndroidCLI/verbose(_:)``
render before the command and persist when another operation is selected.

``AndroidCLI`` takes the `android` executable as `executablePath`. The bare name (the default) is
looked up as `cmdline-tools/latest/bin/android` under `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the
shell context's environment and otherwise left to `PATH`; any other value is used unchanged. Pass `searchesAndroidSDK: false` to skip that lookup, so a bare name is left to `PATH` even when the SDK holds the file.

``AndroidCLIOutputParser`` decodes structured output: ``AndroidCLIOutputParser/layoutWindows(from:)``
turns `android layout` JSON into ``AndroidLayoutWindow`` values, whose ``AndroidLayoutElement`` trees
``AndroidLayoutWindow/flattenedElements`` lists depth first.

```swift
let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")

let launch = try await cli.runApp(.apks(["app-debug.apk"]), device: "emulator-5554", activity: ".MainActivity").run()
let layout = try await cli.layout(device: "emulator-5554").run()
let windows = try AndroidCLIOutputParser.layoutWindows(from: layout.stdout)
let elements = windows.flatMap(\.flattenedElements)
```

`android input` finds the element to act on with an ``AndroidCLISelector``. Build one from its
factories rather than a raw string: the tool cuts a plain value at the first comma, and the factories
rewrite such a value as a regular expression that matches the same text.

Operations that change the machine, a project, or a device are marked **Mutating**.

## Topics

### Command family

- ``AndroidCLI``

### Values

- ``AndroidComponentType``
- ``AndroidCLIInfoField``
- ``AndroidCLIShell``

### Building, analyzing, and deploying

- ``AndroidCLIBuildReference``
- ``AndroidCLIBuildSystem``
- ``AndroidCLIDeploySource``
- ``AndroidCLIAnalysisCategory``
- ``AndroidCLIAnalyzeFormat``
- ``AndroidCLIPreviewArtifacts``
- ``AndroidCLIOutputFormat``

### Devices and screens

- ``AndroidCLIVideoCodec``
- ``AndroidCLIScreenAnnotation``
- ``AndroidCLIAnnotationDistance``
- ``AndroidCLIAnnotationFeatures``

### UI input

- ``AndroidCLISelector``
- ``AndroidCLIInputMatch``
- ``AndroidCLIInputDirection``
- ``AndroidCLIInputKey``

### Profiling

- ``AndroidCLIProfiledProcess``
- ``AndroidCLIHeapDumpType``
- ``AndroidCLITracePreset``
- ``AndroidCLITraceOption``

### Signals

- ``AndroidCLISignalsFilter``
- ``AndroidCLISignalsTimeframe``
- ``AndroidCLIIssueType``
- ``AndroidCLICrashSort``
- ``AndroidCLICrashDimension``
- ``AndroidCLICrashSection``
- ``AndroidCLIHeapKind``
- ``AndroidCLIHeapSort``
- ``AndroidCLIHeapSection``

### Decoding output

- ``AndroidCLIOutputParser``
- ``AndroidLayoutWindow``
- ``AndroidLayoutElement``
