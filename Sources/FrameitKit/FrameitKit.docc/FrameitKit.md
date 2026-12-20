# ``FrameitKit``

Typed argv builders for `frameit`, which puts device frames around screenshots.

## Overview

``Frameit/render(path:output:)`` frames the screenshots found under one directory and writes the
results to another, so it is marked **Mutating**. Use ``Frameit/trailingArguments(_:)`` for a
`frameit` flag the wrapper does not model, and ``Frameit/custom(_:)`` for another operation.

```swift
let framed = try await Frameit(context: shell)
    .render(path: "screenshots/raw", output: "screenshots/framed")
    .run()
```

## Topics

### Command family

- ``Frameit``
