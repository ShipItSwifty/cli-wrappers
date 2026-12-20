# ``CocoaPodsKit``

Typed argv builders for CocoaPods' `pod`, run directly or through Bundler.

## Overview

``Pod`` installs and updates the pods an iOS project depends on before `xcodebuild` builds the
generated workspace. Pass `bundlerPath:` to run `bundle exec pod …`, so the CocoaPods version
locked in the project's `Gemfile.lock` is used.

The options (``Pod/projectDirectory(_:)``, ``Pod/verbose(_:)``, ``Pod/noANSI(_:)``) stay
configured when another subcommand is selected, and render only for the subcommands that take
them.

```swift
let install = try await Pod(context: shell, bundlerPath: "bundle")
    .projectDirectory("ios")
    .noANSI()
    .install(deployment: true)
    .run()
```

`install`, `update`, `repo update`, and `deintegrate` change the project or the local spec repos,
so they are marked **Mutating**.

## Topics

### Command family

- ``Pod``
