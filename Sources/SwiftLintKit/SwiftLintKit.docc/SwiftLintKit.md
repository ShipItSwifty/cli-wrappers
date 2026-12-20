# ``SwiftLintKit``

Typed argv builders for `swiftlint`, which enforces Swift style and conventions.

## Overview

``SwiftLint`` collects ``SwiftLintOption`` values and renders them right after the `lint` or
`analyze` subcommand (``SwiftLint/lint(_:useStdin:cachePath:noCache:enableAllRules:disableSourceKit:silenceDeprecationWarnings:)``,
``SwiftLint/analyze(_:compilerLogPath:compileCommands:)``), and after the arguments of
``SwiftLint/custom(_:)``. The subcommand's own options follow, then
``SwiftLint/trailingArguments(_:)``, then a `--` and the paths, so a path that starts with `-`
stays a path; `baseline report` and `baseline compare` end the same way with their baseline file.
Every option value is attached to its option (`--config=<path>`), because `swiftlint` reads a
separate value that starts with a dash as the next option. The other subcommands (`baseline`,
`docs`, `generate-docs`, `reporters`, `rules`, `version`, `help`) take none of the configured
options. Paths, `--config` files, and the default
`.swiftlint.yml` resolve against the process working directory, so set the working directory to
lint another project.

```swift
let report = try await SwiftLint(context: shell)
    .workingDirectory("ExampleApp")
    .options([.strict, .reporter(.githubActionsLogging)])
    .lint(["Sources"])
    .run()
```

With ``SwiftLintOption/fix(format:)`` configured, `lint` and `analyze` correct violations and so
**mutate** the files; ``SwiftLint/generateDocs(path:config:enablement:correctable:)`` writes files.

``SwiftLintReporter`` is open: its static members are the reporters SwiftLint documents, and its
initializer takes any other name. ``SwiftLintOption`` has a public initializer for a flag without a
factory.

## Topics

### Command family

- ``SwiftLint``

### Options

- ``SwiftLintOption``
- ``SwiftLintReporter``
- ``SwiftLintRuleEnablement``
