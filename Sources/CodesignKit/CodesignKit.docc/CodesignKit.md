# ``CodesignKit``

Typed argv builders for macOS `codesign`: sign, verify, and inspect bundles and binaries.

## Overview

``Codesign`` builds one `codesign` operation. Every operation ends `codesign`'s options with
`--`, so a path that starts with a dash stays a path, and selecting an operation replaces the
previous one together with its ``Codesign/trailingArguments(_:)``.

```swift
let sign = try await Codesign(context: shell)
    .sign("Build/ExampleApp.app", identity: "-", force: true, options: [.runtime], timestamp: .disabled)
    .run()
let verify = try await Codesign(context: shell)
    .verify("Build/ExampleApp.app", deep: true, strict: [.all])
    .run()
```

``Codesign/sign(_:identity:force:identifier:prefix:requirements:entitlements:options:runtimeVersion:timestamp:keychain:deep:preserveMetadata:detached:pageSize:bundleVersion:fileList:generateEntitlementDER:forceLibraryEntitlements:launchConstraintSelf:launchConstraintParent:launchConstraintResponsible:libraryConstraint:enforceConstraintValidity:outputDetachedCertificates:keepRootDetachedCertificates:stripDisallowedXattrs:singleThreadedSigning:dryRun:verbose:)``
leaves `--timestamp` to codesign's own default unless `timestamp` is set, and embeds the hardened
runtime only when ``CodesignOptionFlag/runtime`` is passed. Signing and removing a signature are
marked **Mutating**.

Every option defaults to codesign's own default and renders nothing then, so pass the verbosity
and representation a parser needs. `verbose:` is the last parameter of every operation that takes
it, and ``CodesignOutputDestination`` says where `--requirements` and `--file-list` write. One `--display` reads the signing details (on stderr) and the
entitlements together:

```swift
let details = try await Codesign(context: shell)
    .display("Build/ExampleApp.app", entitlements: .standardOutput(format: .xml), verbose: 4)
    .run()
```

## Topics

### Command family

- ``Codesign``

### Signing options

- ``CodesignOptionFlag``
- ``CodesignPreservedMetadata``
- ``CodesignTimestamp``
- ``CodesignRequirement``

### Verification

- ``CodesignStrictCheck``
- ``CodesignArchitecture``

### Inspection

- ``CodesignEntitlementsOutput``
- ``CodesignEntitlementsFormat``
- ``CodesignOutputDestination``
