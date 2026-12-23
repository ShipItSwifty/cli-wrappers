# ``JavaCLIKit``

Typed argv builders for the `java` launcher and `keytool`.

## Overview

``JavaCLI`` runs `java` from `PATH` unless `executablePath` names another. `java -version` prints to
standard error, so read the version from there.

```swift
let version = try await JavaCLI(context: shell, executablePath: "/opt/jdk/bin/java").version().run()
```

``KeytoolCLI`` lists a keystore and generates key pairs. A ``KeytoolPassword`` given as
``KeytoolPassword/plain(_:)`` is visible in `ps`; prefer the environment-variable or file form.
Generating a key pair is **Mutating**.

```swift
let listing = try await KeytoolCLI(context: shell)
    .list(keystorePath: "release.jks", storePassword: .file("store-password.txt"))
    .run()
```

## Topics

### Command family

- ``JavaCLI``
- ``KeytoolCLI``

### Values

- ``KeytoolPassword``
