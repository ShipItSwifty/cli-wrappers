# ``XCStringsToolKit``

Typed argv builders for `xcrun xcstringstool`, which works with string catalogs (`.xcstrings`).

## Overview

``XCStringsTool`` prints a catalog's keys, compiles it into `.strings` and `.stringsdict` files,
syncs catalogs with the `.stringsdata` files a build produces, extracts strings from source files,
generates code symbols, and installs localized content from one directory into another.

`XCStringsTool(context:launcher:)` runs `xcrun xcstringstool` by default. Pass
`launcher: .direct(path:)` with the path `xcrun --find xcstringstool` reports to skip the `xcrun`
lookup on every call.

`xcstringstool` reads a separate value that starts with `-` as another flag, so every option with
a value renders as one `--name=value` argument, and the files an operation acts on follow a `--`.
List parameters repeat their flag once per value, and ``XCStringsExtractOption`` values render in
the order given:

```swift
let extract = XCStringsTool(context: shell)
    .extract(["Sources/ExampleApp/View.swift"], outputDirectory: "build/strings", options: [.swiftUI, .table("Main")])
// extract.command().arguments == ["xcstringstool", "extract", "--SwiftUI", "--table=Main",
//     "--output-directory=build/strings", "--", "Sources/ExampleApp/View.swift"]
```

``XCStringsTool/sync(_:stringsdata:skipMarkingStringsStale:)`` rewrites catalogs in place, so it is
marked **Mutating**.

``XCStringsTool/compileOutputPaths(_:)`` reads the newline-separated paths that `compile --dry-run`
prints.

## Topics

### Command family

- ``XCStringsTool``

### Values

- ``XCStringsCompileFormat``
- ``XCStringsSerializationFormat``
- ``XCStringsSymbolLanguage``
- ``XCStringsExtractOption``
- ``XCStringsExtractOutputFormat``
