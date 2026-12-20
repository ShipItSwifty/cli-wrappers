# ``AAPT2Kit``

Typed argv builders for the Android SDK's `aapt2`, limited to inspecting built APKs with `dump`
and printing the tool's version.

## Overview

``AAPT2`` builds one `aapt2` command. ``AAPT2DumpKind`` names what `dump` prints, with that
subcommand's options. Selecting an operation replaces the previous one together with its
``AAPT2/trailingArguments(_:)``, which go before the file. `aapt2` has no `--`: pass a path that
starts with `-` as `./-app.apk`.

`aapt2` ships in `build-tools/<version>/`. Its `compile`, `link`, `optimize`, `convert`, and
`daemon` commands are internals of the Android Gradle plugin; reach them with ``AAPT2/custom(_:)``.

```swift
let badging = try await AAPT2(context: shell, buildToolsVersion: "37.0.0")
    .dump(.badging(), path: "app-release.apk")
    .run()
```

## Topics

### Command family

- ``AAPT2``
- ``AAPT2DumpKind``
