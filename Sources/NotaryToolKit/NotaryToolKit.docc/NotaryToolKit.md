# ``NotaryToolKit``

Typed argv builders for `xcrun notarytool`, the client of Apple's notary service.

## Overview

``NotaryTool`` submits an archive for notarization, waits for it, reads a submission's status and
log, lists the team's history, and stores credentials in a keychain profile.

`NotaryTool(context:launcher:)` runs `xcrun notarytool` by default. Pass `launcher: .direct(path:)`
with the path `xcrun --find notarytool` reports to skip the `xcrun` lookup on every call.

The service options (``NotaryTool/credentials(_:)``, ``NotaryTool/outputFormat(_:)``,
``NotaryTool/progress(_:)``, ``NotaryTool/verbose(_:)``) persist across operations. Prefer
``NotaryCredentials/keychainProfile(_:keychain:)``: a password passed on the command line is visible
to other local users in the process list.

```swift
let submit = NotaryTool(context: shell)
    .credentials(.keychainProfile("notary-profile"))
    .outputFormat(.json)
    .submit("build/ExampleApp.zip", wait: .timeout(.hours(1)))
// submit.command().arguments == ["notarytool", "submit", "--keychain-profile=notary-profile",
//     "--output-format=json", "--wait", "--timeout=1h", "--", "build/ExampleApp.zip"]
```

notarytool reads a separate value that starts with `-` as another flag, so every option with a
value renders as one `--name=value` argument, and the positionals (the file to submit, a
submission identifier, a profile name) follow a `--`.

The wrapper does not decode notarytool's JSON or property-list output.

## Topics

### Command family

- ``NotaryTool``

### Credentials

- ``NotaryCredentials``
- ``NotaryCredentialSource``
- ``NotaryKeychainStorage``

### Values

- ``NotaryOutputFormat``
- ``NotaryWait``
- ``NotaryDuration``
