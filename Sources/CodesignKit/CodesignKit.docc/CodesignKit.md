# ``CodesignKit``

Typed argv builders for macOS `codesign`: sign, verify, and inspect bundles and binaries.

## Overview

``Codesign`` builds one `codesign` operation. Every operation ends `codesign`'s options with
`--`, so a path that starts with a dash stays a path, and selecting an operation replaces the
previous one together with its ``Codesign/trailingArguments(_:)``.

```swift
let sign = try await Codesign(context: shell)
    .sign("Build/ExampleApp.app", identity: "-", force: true, options: [.runtime], timestamp: false)
    .run()
let verify = try await Codesign(context: shell)
    .verify("Build/ExampleApp.app", deep: true, strict: true)
    .run()
```

``Codesign/sign(_:identity:force:entitlements:options:timestamp:keychain:deep:preserveMetadata:)``
leaves `--timestamp` to codesign's own default unless `timestamp` is set, and embeds the hardened
runtime only when ``CodesignOptionFlag/runtime`` is passed. Signing and removing a signature are
marked **Mutating**.

## Topics

### Command family

- ``Codesign``

### Signing options

- ``CodesignOptionFlag``
- ``CodesignPreservedMetadata``

### Inspection

- ``CodesignEntitlementsFormat``
