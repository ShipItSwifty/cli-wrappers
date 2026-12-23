# ``GitCLIKit``

Typed argv builders for `git`: repository setup, commits, tags, pushes, and history queries.

## Overview

``GitCLI`` builds one `git` operation. The executable is `git` from `PATH` unless
`executablePath` names another. The repository set with ``GitCLI/repository(_:)`` renders as `-C`
before the subcommand and stays configured when another operation is selected.

```swift
let commits = try await GitCLI(context: shell)
    .repository("app")
    .revList("HEAD", count: true)
    .run()
```

Initializing, cloning, adding, committing, tagging, and pushing are **Mutating**. Arguments are
visible in `ps`, so keep credentials out of clone URLs. An operand that starts with a dash is
rendered after `--` or `--end-of-options` where the operation says so.

## Topics

### Command family

- ``GitCLI``
