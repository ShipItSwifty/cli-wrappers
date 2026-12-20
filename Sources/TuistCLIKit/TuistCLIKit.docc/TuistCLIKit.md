# ``TuistCLIKit``

Typed argv builders for the `tuist` CLI, which generates Xcode projects from Swift manifests.

## Overview

``Tuist`` models `install`, `generate`, `build`, `test`, `clean`, `graph`, and `version`. Its
options (``Tuist/path(_:)``, ``Tuist/configuration(_:)``, ``Tuist/platform(_:)``,
``Tuist/device(_:)``, ``Tuist/os(_:)``, ``Tuist/verbose(_:)``) stay configured when another
subcommand is selected, and each renders only for the subcommands that accept it: `--device`
reaches `build` and `test`, never `generate`.

```swift
let tuist = Tuist(context: shell).path("ExampleApp")

let generate = try await tuist.generate(open: false).run()
let test = try await tuist.platform(.iOS).device("iPhone 16").test(scheme: "ExampleApp").run()
```

`generate(open:)` passes `--open` or `--no-open` only when asked: `nil` keeps Tuist's default,
which opens Xcode outside CI. ``TuistCleanCategory`` is open, because the set of cache categories
grows with Tuist releases.

## Topics

### Command family

- ``Tuist``

### Values

- ``TuistPlatform``
- ``TuistGraphFormat``
- ``TuistCleanCategory``
