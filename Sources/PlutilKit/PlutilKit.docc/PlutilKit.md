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

Conversion, extraction, insertion, replacement, and removal write their result over the input
file unless ``PlutilOutput`` sends it elsewhere, so they are **Mutating** with
``PlutilOutput/replaceInput``. That includes `plutil -extract`, which is why
``Plutil/extract(_:as:expectedType:path:output:)`` takes a required `output`: pass
``PlutilOutput/standardOutput`` to read a value without touching the file.
``Plutil/extractRaw(_:expectedType:path:omitTrailingNewline:)`` always prints to standard output.

## Topics

### Command family

- ``Plutil``

### Conversion and extraction

- ``PlutilConversionFormat``
- ``PlutilOutput``
- ``PlutilExtractionFormat``
- ``PlutilValueType``

### Edits

- ``PlutilValue``
