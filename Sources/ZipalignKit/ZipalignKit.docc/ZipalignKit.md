# ``ZipalignKit``

Typed argv builders for the Android SDK's `zipalign`, which aligns the uncompressed entries of a ZIP
archive such as an APK, or checks that they are aligned.

## Overview

``Zipalign`` builds one `zipalign` operation. ``ZipalignPageAlignment`` and ``ZipalignPageSize``
select page alignment for uncompressed `.so` files. `zipalign` reads options only before its first
operand, so an operation renders its own flags, then ``Zipalign/verbose(_:)``'s `-v`, then
``Zipalign/trailingArguments(_:)``, and the alignment and files last. When a file's path starts with
`-`, `--` goes before the alignment; `zipalign` accepts it from build-tools 33.0.0.

`zipalign` ships in `build-tools/<version>/`.

```swift
let aligned = try await Zipalign(context: shell, buildToolsVersion: "37.0.0")
    .align("app-unaligned.apk", output: "app-aligned.apk", alignment: 4, pageAlignment: .sharedLibraries(.kb16))
    .run()
```

``Zipalign/align(_:output:alignment:pageAlignment:overwrite:zopfli:)`` writes a new archive, so it
is marked **Mutating**.

## Topics

### Command family

- ``Zipalign``

### Page alignment

- ``ZipalignPageAlignment``
- ``ZipalignPageSize``
