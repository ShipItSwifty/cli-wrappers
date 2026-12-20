# ``ApkAnalyzerKit``

Typed argv builders for the Android SDK's `apkanalyzer`, which inspects a built APK: sizes, files,
manifest values, DEX contents, and resources.

## Overview

``ApkAnalyzer`` builds one `apkanalyzer` operation. ``ApkManifestQuery`` names the value
``ApkAnalyzer/manifest(_:query:)`` prints. The global ``ApkAnalyzer/humanReadable(_:)`` option
persists across operations; selecting an operation replaces the previous one together with its
``ApkAnalyzer/trailingArguments(_:)``, which go before the APK. When an APK's path starts with `-`,
`--` goes before the APKs.

`apkanalyzer` is a Java program: it needs a JDK, found through `JAVA_HOME` or `PATH` in the shell
context's environment.

```swift
let output = try await ApkAnalyzer(context: shell)
    .manifest("app/build/outputs/apk/release/app-release.apk", query: .versionName)
    .run()
```

## Topics

### Command family

- ``ApkAnalyzer``
- ``ApkManifestQuery``
