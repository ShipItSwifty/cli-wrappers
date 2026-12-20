# ``AltoolKit``

Typed argv builders for `xcrun altool`, Apple's command-line client for App Store Connect.

## Overview

``Altool`` uploads and validates app archives, uploads asset packs and reports their status, lists
apps and providers, transfers App Store text, reports build status, and stores a password in a
keychain item or generates a JWT for the App Store Connect API.

`Altool(context:launcher:)` runs `xcrun altool` by default. Pass `launcher: .direct(path:)` with the
path `xcrun --find altool` reports to skip the `xcrun` lookup on every call.

The authentication (``Altool/authentication(_:)``, ``Altool/providerPublicID(_:)``) and the common
options (``Altool/outputFormat(_:)``, ``Altool/showProgress(_:)``, ``Altool/verbose(_:)``,
``Altool/cdTempDir(_:)``) persist across operations. Prefer an API key with a `.p8` file, or a
password from ``AltoolPassword/keychainItem(_:)`` or ``AltoolPassword/environment(_:)``: a plain
password or private key on the command line is visible to other local users in the process list.

```swift
let upload = Altool(context: shell)
    .authentication(.password(username: "user@example.com", password: .keychainItem("altool-password")))
    .uploadPackage("build/ExampleApp.ipa", wait: true)
// upload.command().arguments == ["altool", "--upload-package", "build/ExampleApp.ipa", "--wait",
//     "--username", "user@example.com", "--password", "@keychain:altool-password"]
```

The wrapper does not decode altool's XML or JSON output. Flags it does not model, such as
`--use-old-altool`, go in ``Altool/trailingArguments(_:)``.

altool reads a value that starts with `-` as a flag, and has neither a `--` to end its options nor
a `--name=value` form that escapes one, so the wrapper passes values unchanged. Pass a file whose
name starts with a dash as `./-name` (`./-ExampleApp.ipa`), and avoid other values that start with
one.

## Topics

### Command family

- ``Altool``

### Authentication

- ``AltoolAuthentication``
- ``AltoolPassword``
- ``AltoolPrivateKey``
- ``AltoolKeychainStorage``

### Queries and filters

- ``AltoolAssetPackQuery``
- ``AltoolBuildQuery``
- ``AltoolAppFilter``

### Values

- ``AltoolTransport``
- ``AltoolPlatform``
- ``AltoolOutputFormat``
- ``AltoolTextTransfer``
