# ``TuistCLIKit``

Typed argv builders for the `tuist` CLI, which generates Xcode projects from Swift manifests.

## Overview

``Tuist`` models the project subcommands: `install`, `generate`, `edit`, `dump`, `graph`, `clean`,
`build`, `test`, `run`, and `version`; the caching and selective testing ones, `cache warm`,
`hash cache`, and `hash selective-testing`; `setup` and `teardown` for insights and
`registry setup`; the `xcodebuild` wrappers `build`, `build-for-testing`, `test`,
`test-without-building`, and `archive`; `inspect build`, `inspect test`, `inspect bundle`, and
`inspect dependencies`; `share`; `init`, `scaffold`, and `scaffold list`; the `migration`
subcommands; and the `plugin` subcommands. Account, organization, project, token, runner, sandbox,
and dashboard commands go through ``Tuist/custom(_:)``.

Its options (``Tuist/path(_:)``, ``Tuist/configuration(_:)``, ``Tuist/platform(_:)``,
``Tuist/device(_:)``, ``Tuist/os(_:)``, ``Tuist/verbose(_:)``, ``Tuist/quiet(_:)``) stay
configured when another subcommand is selected, and each renders only for the subcommands that
accept it: `--device` reaches `build`, `test`, and `run`, never `generate`.

```swift
let tuist = Tuist(context: shell).path("ExampleApp")

let generate = try await tuist.generate(open: false).run()
let test = try await tuist.platform(.iOS).device("iPhone 16").test(scheme: "ExampleApp").run()
```

`test`, `build`, and `generate` render their `run` subcommand only when a scheme or focus targets
follow (`tuist test run ExampleApp …`), so one named like another subcommand of the group, such as
`list` or `xcode`, stays a scheme or target. That form needs Tuist 4.131 (`test run`), 4.134
(`build run`), or 4.136 (`generate run`) or later; without a scheme or focus target the group's
default subcommand runs (`tuist generate --no-open`).

`generate(open:)` passes `--open` or `--no-open` only when asked: `nil` keeps Tuist's default,
which opens Xcode outside CI. ``TuistCleanCategory`` is open, because the set of cache categories
grows with Tuist releases.

## Topics

### Command family

- ``Tuist``

### Project values

- ``TuistPlatform``
- ``TuistManifest``
- ``TuistGraphFormat``
- ``TuistGraphLayoutAlgorithm``
- ``TuistCleanCategory``
- ``TuistInitBuildSystem``
- ``TuistPluginConfiguration``

### Caching

- ``TuistCacheProfile``
- ``TuistCacheDestination``

### Testing

- ``TuistTestOptions``
- ``TuistTestKind``
- ``TuistTestPhase``
- ``TuistTestProcessingMode``
- ``TuistStressNewTestsMode``
- ``TuistShard``
- ``TuistShardPlan``
- ``TuistShardGranularity``

### Insights and inspection

- ``TuistSetupComponent``
- ``TuistDependencyInspection``
- ``TuistDependencyInspectionOutput``
