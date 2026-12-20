# ``XCSigningToolKit``

Typed argv builders for `xcrun xcsigningtool`, which signs apps and frameworks with cloud-managed
certificates.

## Overview

``XCSigningTool`` models `cloud-sign`, the tool's one subcommand. An App Store Connect API key to
authenticate with is an ``XCSigningToolAuthenticationKey``, which renders its key flags together.

`XCSigningTool(context:launcher:)` runs `xcrun xcsigningtool` by default; `launcher: .direct(path:)`
runs the `xcsigningtool` executable itself.

`xcsigningtool` rejects relative paths, so pass the code to sign, an entitlements file, and an
authentication key as absolute paths; the wrapper passes them unchanged. Every option renders as
one `--name=value` argument, because the tool reads a separate value that starts with `-` as
another flag.

```swift
let sign = XCSigningTool(context: shell)
    .cloudSign("/tmp/build/ExampleApp.app", certificateSerialNumber: "0123456789ABCDEF", team: "ABCDE12345")
// sign.command().arguments == ["xcsigningtool", "cloud-sign", "--path=/tmp/build/ExampleApp.app",
//     "--certificate-serial-number=0123456789ABCDEF", "--team=ABCDE12345"]
```

``XCSigningTool/cloudSign(_:certificateSerialNumber:team:entitlementsFilePath:authenticationKey:)``
re-signs the code in place and contacts Apple, so it is marked **Mutating**.

## Topics

### Command family

- ``XCSigningTool``

### Values

- ``XCSigningToolAuthenticationKey``
