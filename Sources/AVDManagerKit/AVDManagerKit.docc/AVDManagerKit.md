# ``AVDManagerKit``

Typed argv builders for the Android SDK's `avdmanager`, which creates and lists Android Virtual
Devices.

## Overview

``AVDManager`` takes the `avdmanager` executable as `executablePath`. The bare name (the default)
is looked up as `cmdline-tools/latest/bin/avdmanager`, then `tools/bin/avdmanager`, under `ANDROID_HOME`
or `ANDROID_SDK_ROOT` from the shell context's environment and otherwise left to `PATH`; any other value
is used unchanged. Pass `searchesAndroidSDK: false` to skip that lookup, so a bare name is left to `PATH` even when the SDK holds the file.

The global options (``AVDManager/silent(_:)``, ``AVDManager/verbose(_:)``,
``AVDManager/clearCache(_:)``) render before the action and persist when another action is
selected.

```swift
let create = try await AVDManager(context: shell)
    .silent()
    .createAVD(name: "Pixel_8", package: "system-images;android-35;google_apis;arm64-v8a", device: "pixel_8", force: true)
    .run(stdin: .string("no\n"))
```

`avdmanager create avd` asks whether to create a custom hardware profile, so answer on stdin when
running without a terminal. Booting the AVD is `EmulatorKit`'s job.

## Topics

### Command family

- ``AVDManager``
