# ``SwiftLintKit``

Typed argv builders for `swiftlint`, which enforces Swift style and conventions.

## Overview

``SwiftLint`` collects ``SwiftLintOption`` values and renders them before the paths of
``SwiftLint/lint(_:useStdin:cachePath:noCache:enableAllRules:disableSourceKit:silenceDeprecationWarnings:)``; ``SwiftLint/version(verbose:checkForUpdates:)`` takes none of them. Paths, `--config` files, and the
default `.swiftlint.yml` resolve against the process working directory, so set the working
directory to lint another project.

```swift
let report = try await SwiftLint(context: shell)
    .workingDirectory("ExampleApp")
    .options([.strict, .reporter(.githubActionsLogging)])
    .lint(["Sources"])
    .run()
```

``SwiftLintReporter`` is open: its static members are the reporters SwiftLint documents, and its
initializer takes any other name. ``SwiftLintOption`` has a public initializer for a flag without a
factory.

## Topics

### Command family

- ``SwiftLint``

### Options

- ``SwiftLintOption``
- ``SwiftLintReporter``
