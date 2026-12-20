# ``ReactNativeKit``

Typed argv builders for the React Native community CLI (`react-native`) and the Expo CLI (`expo`).

## Overview

``ReactNative`` and ``Expo`` start their CLI through a ``JSPackageRunner``: `npx` by default, or
`yarn`, `pnpm exec`, `bunx`, the CLI's own executable with ``JSPackageRunner/direct(path:)``, or any
other runner with ``JSPackageRunner/custom(executable:arguments:)``. Running
`node_modules/.bin/expo` directly skips the package runner's startup on every call.

Commands that create a project, such as ``ReactNative/initProject(_:version:template:pm:directory:title:skipInstall:installPods:skipSPM:packageName:skipGitInit:replaceDirectory:yarnConfigOptions:)``,
run before any project exists. Use a runner that downloads a package by name
(``JSPackageRunner/npxPackage(_:executable:)``, ``JSPackageRunner/yarnDlx(_:executable:)``,
``JSPackageRunner/pnpmDlx(_:executable:)``, ``JSPackageRunner/bunxPackage(_:executable:)``).

```swift
let expo = Expo(context: shell, runner: .direct(path: "node_modules/.bin/expo"))
let prebuild = try await expo.prebuild(platform: .ios, clean: true).run()

let reactNative = ReactNative(context: shell, runner: .yarn)
let runIOS = try await reactNative.runIOS(device: .simulator("iPhone 16"), mode: .release).run()

let community = ReactNative(
    context: shell,
    runner: .pnpmDlx("@react-native-community/cli@latest", executable: "rnc-cli")
)
let create = try await community.initProject("ExampleApp", pm: .yarn).run()
```

The CLIs' own `run-ios`, `run-android`, and `start` subcommands are `runIOS`, `runAndroid`, and
`start`, because `run()` executes the built command. Metro (`start`) never exits on its own: spawn
it and tear it down when you are done.

Expo has no `--non-interactive` flag. It prompts only when stdout is a terminal and `CI` is unset;
set `CI=1` when inheriting a terminal. `CI=1` also turns off file watching and Fast Refresh in
`expo start`, so whether to set it there depends on the caller's workflow.

## Topics

### React Native CLI

- ``ReactNative``
- ``ReactNativePlatform``
- ``ReactNativeIOSDevice``
- ``ReactNativeCleanGroup``
- ``ReactNativePackageManager``
- ``ReactNativeSPMAction``
- ``ReactNativeSPMDownloadPolicy``
- ``ReactNativeCodegenPlatform``
- ``ReactNativeCodegenSource``

### Expo CLI

- ``Expo``
- ``ExpoPrebuildPlatform``
- ``ExpoExportPlatform``
- ``ExpoConfigType``
- ``ExpoPackageManager``
- ``ExpoDevServerHost``
- ``ExpoStartApp``
- ``ExpoSourceMapMode``
- ``ExpoInstallMode``
- ``ExpoPassword``

### Shared

- ``JSPackageRunner``
- ``NativeBuildMode``
