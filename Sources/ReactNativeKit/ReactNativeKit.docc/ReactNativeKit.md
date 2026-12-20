# ``ReactNativeKit``

Typed argv builders for the React Native community CLI (`react-native`) and the Expo CLI (`expo`).

## Overview

``ReactNative`` and ``Expo`` start their CLI through a ``JSPackageRunner``: `npx` by default, or
`yarn`, `pnpm exec`, `bunx`, the CLI's own executable with ``JSPackageRunner/direct(path:)``, or any
other runner with ``JSPackageRunner/custom(executable:arguments:)``. Running
`node_modules/.bin/expo` directly skips the package runner's startup on every call.

```swift
let expo = Expo(context: shell, runner: .direct(path: "node_modules/.bin/expo"))
let prebuild = try await expo.prebuild(platform: .ios, clean: true).run()

let reactNative = ReactNative(context: shell, runner: .yarn)
let runIOS = try await reactNative.runIOS(device: .simulator("iPhone 16"), mode: .release).run()
```

The CLIs' own `run-ios`, `run-android`, and `start` subcommands are `runIOS`, `runAndroid`, and
`start`, because `run()` executes the built command. Metro (`start`) never exits on its own: spawn
it and tear it down when you are done.

## Topics

### React Native CLI

- ``ReactNative``
- ``ReactNativePlatform``
- ``ReactNativeIOSDevice``

### Expo CLI

- ``Expo``
- ``ExpoPrebuildPlatform``
- ``ExpoExportPlatform``
- ``ExpoConfigType``

### Shared

- ``JSPackageRunner``
- ``NativeBuildMode``
