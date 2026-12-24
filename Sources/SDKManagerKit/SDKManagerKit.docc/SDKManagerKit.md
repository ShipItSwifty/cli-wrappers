# ``SDKManagerKit``

Typed argv builders for the Android SDK's `sdkmanager`, which installs and updates SDK packages.

## Overview

``SDKManager`` takes the `sdkmanager` executable as `executablePath`. The bare name (the default)
is looked up as `cmdline-tools/latest/bin/sdkmanager`, then `tools/bin/sdkmanager`, under `ANDROID_HOME`
or `ANDROID_SDK_ROOT` from the shell context's environment and otherwise left to `PATH`; any other value
is used unchanged. Pass `searchesAndroidSDK: false` to skip that lookup, so a bare name is left to `PATH` even when the SDK holds the file.

``SDKManager/sdkRoot(_:)`` and ``SDKManager/channel(_:)`` persist when an operation is selected and
render before it, so the package list stays last. ``SDKManager/version()`` takes neither.

```swift
let install = try await SDKManager(context: shell)
    .sdkRoot("/opt/android-sdk")
    .channel(.stable)
    .install(["platform-tools", "emulator", "system-images;android-35;google_apis;arm64-v8a"])
    .run()
```

Installing, uninstalling, updating, and accepting licenses change the machine; the caller decides
when that is allowed.

Command-line Tools 24 replaced `sdkmanager` with a deprecated front end to the Android CLI. It takes
only the SDK root and the channel, and ignores the other options with a warning on stderr.
``SDKManager/licenses()`` prompts for every unaccepted license in earlier releases, so feed it `y`
lines on stdin there; from Command-line Tools 24 it exits 0 without prompting or accepting anything.
Use `AndroidCLI.sdkInstall` in `AndroidCLIKit` in new code.

## Topics

### Command family

- ``SDKManager``

### Options

- ``SDKManagerChannel``
- ``SDKManagerProxy``
- ``SDKManagerProxyType``
