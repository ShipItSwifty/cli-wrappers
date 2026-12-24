# ``NodeCLIKit``

Typed argv builders for `node`, `npx`, and Jest's options.

## Overview

``NodeCLI`` and ``NpxCLI`` each run their own executable from `PATH` unless `executablePath` names
another.

```swift
let node = try await NodeCLI(context: shell).version().run()
let npx = try await NpxCLI(context: shell).version().run()
```

``JestOption`` renders Jest's options for ``NpxCLI/custom(_:)`` or for a `package.json` script:

```swift
let options: [JestOption] = [.json, .outputFile("build/jest.json"), .runTestsByPath(["src/login.test.ts"])]
let tests = try await NpxCLI(context: shell).custom(["jest"] + options.flatMap(\.arguments)).run()
```

To install dependencies or run a script with npm, Yarn, pnpm, or Bun, use SwiftyShell's `Npm`, `Yarn`,
`Pnpm`, and `Bun` families. Each is behind a package trait of the same name.

## Topics

### Command families

- ``NodeCLI``
- ``NpxCLI``

### Values

- ``JestOption``
