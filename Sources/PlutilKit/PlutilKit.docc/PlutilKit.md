# ``PlutilKit``

Typed argv builders for macOS `plutil`: property list validation, conversion, extraction, and
edits.

## Overview

``Plutil`` builds one `plutil` operation. Every modelled operation ends `plutil`'s options with
`--`, so a file name that starts with a dash stays a file name. Values to insert or replace are
typed with ``PlutilValue``, which picks the matching `-bool`, `-integer`, `-string`, or other type
flag.

```swift
let version = try await Plutil(context: shell)
    .extractRaw("CFBundleShortVersionString", expectedType: .string, path: "Info.plist")
    .run()
let edit = try await Plutil(context: shell)
    .replace(.bool(true), at: "UIFileSharingEnabled", path: "Info.plist")
    .run()
```

Conversion, insertion, replacement, and removal rewrite the file in place unless the conversion
writes elsewhere (``PlutilConversionOutput``), so they are marked **Mutating**.

## Topics

### Command family

- ``Plutil``

### Conversion and extraction

- ``PlutilConversionFormat``
- ``PlutilConversionOutput``
- ``PlutilExtractionFormat``
- ``PlutilValueType``

### Edits

- ``PlutilValue``
- ``PlutilEmptyCollection``
