# ``JavaCLIKit``

A typed argv builder for the `java` launcher.

## Overview

``JavaCLI`` runs `java` from `PATH` unless `executablePath` names another. `java -version` prints to
standard error, so read the version from there.

```swift
let version = try await JavaCLI(context: shell, executablePath: "/opt/jdk/bin/java").version().run()
```

## Topics

### Command family

- ``JavaCLI``
