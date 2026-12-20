# ``BundletoolKit``

Typed argv builders for `bundletool`, which turns Android App Bundles into installable APK sets.

## Overview

`bundletool` ships as a JAR or as a native launcher. ``Bundletool`` resolves which one to run once,
at initialization: `jarPath`, then `BUNDLETOOL_JAR` from the shell context's environment, runs
`java -jar <jar>`; with neither, `executablePath` runs.

```swift
let bundletool = Bundletool(context: shell, jarPath: "tools/bundletool.jar")
let signing = BundletoolSigning(keystorePath: "release.jks", keyAlias: "upload", keystorePassword: .file("keystore-password.txt"))

let apks = try await bundletool.buildApks(
    bundle: "app-release.aab", output: "app.apks", mode: .universal, signing: signing, overwrite: true
).run()
let install = try await bundletool.installApks(apks: "app.apks", device: "emulator-5554").run()
```

A ``BundletoolPassword/plain(_:)`` password is visible to other local users in the process list.
Prefer ``BundletoolPassword/file(_:)``, or leave the password out to be prompted.

## Topics

### Command family

- ``Bundletool``

### Building APK sets

- ``BundletoolBuildMode``
- ``BundletoolDeviceMatching``
- ``BundletoolOptimizationDimension``
- ``BundletoolOutputFormat``
- ``BundletoolSigning``
- ``BundletoolPassword``
- ``BundletoolKeyRotation``
- ``BundletoolStamp``
- ``BundletoolRuntimeEnabledSDKs``
- ``BundletoolMetadataFile``

### SDK bundles

- ``BundletoolSDKInput``
- ``BundletoolSDKDumpTarget``

### Installing and inspecting

- ``BundletoolMultiApksSource``
- ``BundletoolTargetedDevice``
- ``BundletoolDumpTarget``
- ``BundletoolSizeDimension``

### Code transparency

- ``BundletoolTransparencyMode``
- ``BundletoolDexMergingChoice``
- ``BundletoolTransparencyCheck``
