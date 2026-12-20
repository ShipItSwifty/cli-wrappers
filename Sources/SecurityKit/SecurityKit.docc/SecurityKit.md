# ``SecurityKit``

Typed argv builders for the keychain and certificate commands of macOS `security`.

## Overview

``SecurityCLI`` creates, unlocks, and deletes keychains, sets the keychain search list, imports
certificates and keys, and sets a key's partition list so tools such as `codesign` can use it
without a prompt. A keychain operand follows a `--`, so a path that starts with a dash stays a
path.

```swift
let security = SecurityCLI(context: shell)
let keychain = "build.keychain-db"

let create = try await security.createKeychain(keychain).run()
let importIdentity = try await security.importItems(
    "signing.p12", keychain: keychain, type: .aggregate, format: .pkcs12, trustedApplications: ["/usr/bin/codesign"]
).run()
```

A PKCS #12 file is an aggregate of a certificate and its private key, so it is imported with
``SecurityImportType/aggregate``. `trustedApplications` (`-T`) applies to the imported keys only.

> Important: `security` takes passwords only as command-line arguments, where every local user can
> read them from the process list while the command runs. Prefer the prompting forms
> (``SecurityPasswordSource/terminal`` and ``SecurityPasswordSource/securityAgent``), and pass
> ``SecurityPasswordSource/plain(_:)`` only on isolated, single-user hosts such as CI runners.

Operations that change a keychain or the search list are marked **Mutating**.

## Topics

### Command family

- ``SecurityCLI``

### Keychains

- ``SecurityPasswordSource``
- ``SecurityPreferenceDomain``
- ``SecurityLockTarget``

### Importing and exporting items

- ``SecurityImportType``
- ``SecurityImportFormat``
- ``SecurityExportType``
- ``SecurityExportFormat``

### Keys and key partition lists

- ``SecurityKeyMatch``
- ``SecurityKeyType``

### Identities and certificates

- ``SecurityIdentityPolicy``
- ``SecurityCertificateSelector``

### Passwords

- ``SecurityPasswordDisplay``
- ``SecurityGenericPasswordMatch``
- ``SecurityInternetPasswordMatch``

### Trust settings and certificate verification

- ``SecurityTrustPolicy``
- ``SecurityTrustResult``
- ``SecurityAllowedTrustError``
- ``SecurityTrustSettingsOption``
- ``SecurityTrustSettingsDomain``
- ``SecurityRevocationCheck``
- ``SecurityVerifyCertOption``
