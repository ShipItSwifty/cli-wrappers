# ``NodeCLIKit``

Typed argv builders for `node` and `npx`.

## Overview

``NodeCLI`` and ``NpxCLI`` each run their own executable from `PATH` unless `executablePath` names
another.

```swift
let node = try await NodeCLI(context: shell).version().run()
let npx = try await NpxCLI(context: shell).version().run()
```

## Topics

### Command families

- ``NodeCLI``
- ``NpxCLI``
