# ``AndroidCLIKit``

Typed argv builders for Google's `android` command-line tool, plus decoders for its output.

## Overview

``AndroidCLI`` complements Gradle and `adb`: it creates projects from templates, installs and runs
APKs, dumps the on-screen layout, captures screenshots, manages emulators and SDK packages, and
drives Android Studio. The global options ``AndroidCLI/sdk(_:)`` and ``AndroidCLI/verbose(_:)``
render before the command and persist when another operation is selected.

``AndroidCLI`` takes the `android` executable as `executablePath`. The bare name (the default) is
looked up as `cmdline-tools/latest/bin/android` under `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the
shell context's environment and otherwise left to `PATH`; any other value is used unchanged.

``AndroidCLIOutputParser`` decodes structured output: ``AndroidCLIOutputParser/layoutElements(from:)``
turns `android layout` JSON into ``AndroidLayoutElement`` values.

```swift
let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")

let launch = try await cli.runApp(.apks(["app-debug.apk"]), device: "emulator-5554", activity: ".MainActivity").run()
let layout = try await cli.layout(device: "emulator-5554").run()
let elements = try AndroidCLIOutputParser.layoutElements(from: layout.stdout)
```

Operations that change the machine, a project, or a device are marked **Mutating**.

## Topics

### Command family

- ``AndroidCLI``

### Values

- ``AndroidComponentType``
- ``AndroidCLIInfoField``

### Decoding output

- ``AndroidCLIOutputParser``
- ``AndroidLayoutElement``
