# ``XCSigningToolKit``

Typed argv builders for `xcrun xcsigningtool`, which signs apps and frameworks with cloud-managed
certificates.

## Overview

``XCSigningTool`` models `cloud-sign`, the tool's one subcommand. An App Store Connect API key to
authenticate with is an ``XCSigningToolAuthenticationKey``, which renders its key flags together.

`XCSigningTool(context:launcher:)` runs `xcrun xcsigningtool` by default; `launcher: .direct(path:)`
runs the `xcsigningtool` executable itself.

```swift
let sign = XCSigningTool(context: shell)
    .cloudSign("build/ExampleApp.app", certificateSerialNumber: "0123456789ABCDEF", team: "ABCDE12345")
// sign.command().arguments == ["xcsigningtool", "cloud-sign", "--path", "build/ExampleApp.app",
//     "--certificate-serial-number", "0123456789ABCDEF", "--team", "ABCDE12345"]
```

## Topics

### Command family

- ``XCSigningTool``

### Values

- ``XCSigningToolAuthenticationKey``
