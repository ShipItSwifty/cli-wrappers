# ``EmulatorKit``

Typed argv builders for the Android SDK's `emulator`, which boots Android Virtual Devices.

## Overview

``Emulator`` takes the `emulator` executable as `executablePath`. The bare name `emulator` (the
default) is looked up as `emulator/emulator` under `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the
shell context's environment, because the SDK does not put that directory on `PATH`; any other
value is used unchanged. Pass `searchesAndroidSDK: false` to skip that lookup, so a bare name is left to `PATH` even when the SDK holds the file.

``Emulator/start(avd:noWindow:noAudio:noBootAnim:gpu:snapshot:wipeData:readOnly:port:qemuArguments:)`` boots an
AVD and never exits on its own, so spawn it instead of awaiting `run()`. Every start option
defaults to the emulator's own default and renders nothing at that default.

```swift
let emulator = try await Emulator(context: shell)
    .start(avd: "Pixel_8", noWindow: true, gpu: .swiftshader, snapshot: .disabled, port: 5560)
    .spawn()
let log = await emulator.teardownAndWait()
```

Pinning `port` fixes the device's serial to `emulator-<port>`, which `adb -s` then selects.
Creating the AVD is `AVDManagerKit`'s job.

## Topics

### Command family

- ``Emulator``

### Start options

- ``EmulatorOption``
- ``EmulatorSnapshot``
- ``EmulatorGPU``
- ``EmulatorAccel``
- ``EmulatorCamera``
- ``EmulatorScreenMode``
- ``EmulatorDisplayModality``
- ``EmulatorNetworkSpeed``
- ``EmulatorNetworkDelay``
- ``EmulatorSELinuxMode``
- ``EmulatorCrashReportMode``
- ``EmulatorSystemUIRenderer``
- ``EmulatorVulkanValidation``
- ``EmulatorOnionRotation``
- ``EmulatorWaterfallMode``

### Help

- ``EmulatorHelpTopic``
