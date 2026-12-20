# ``ApkSignerKit``

Typed argv builders for the Android SDK's `apksigner`, which signs APKs and checks whether their
signatures verify on Android.

## Overview

``ApkSigner`` builds one `apksigner` command. ``ApkSignerKey`` selects the keystore or key passed
to ``ApkSigner/sign(_:signer:out:options:)``, ``ApkSignerPassword`` avoids putting a password in
argv, and ``ApkSignerSignOption`` carries the signing flags the parameters do not model.
``ApkSigner/verbose(_:)`` persists across operations and reaches only `sign` and `verify`. The APK
always comes last, after `--` when its path starts with `-`.

`apksigner` ships in `build-tools/<version>/` and is a Java program: it needs a JDK, found through
`JAVA_HOME` or `PATH` in the shell context's environment.

```swift
let signed = try await ApkSigner(context: shell, buildToolsVersion: "37.0.0")
    .sign(
        "app-release-unsigned.apk",
        signer: .keystore(path: "release.jks", keyAlias: "upload", keystorePassword: .environment("KS_PASS")),
        out: "app-release.apk"
    )
    .run()
```

`sign` writes a signed APK, so it is marked **Mutating**.

## Topics

### Command family

- ``ApkSigner``

### Signing keys and options

- ``ApkSignerKey``
- ``ApkSignerPassword``
- ``ApkSignerSignOption``
- ``ApkSignerPrintCerts``
