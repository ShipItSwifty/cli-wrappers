# ``XcodeBuildKit``

Typed argv builders for `xcodebuild` and `xcode-select`, plus a typed parser for `-showdestinations` output.

## Overview

``XcodeBuild`` builds the argument list for one `xcodebuild` action. Pick the container with
``XcodeBuild/project(_:)`` or ``XcodeBuild/workspace(_:)``, add typed ``XcodeBuildOption`` values and
build settings, then select an action such as ``XcodeBuild/build(clean:)`` or ``XcodeBuild/test()``.
`command()` returns the pure command value; `run()` executes it.

```swift
let output = try await XcodeBuild(context: shell)
    .workspace("App.xcworkspace")
    .option(.scheme("App"))
    .option(.destination(.id(platform: "iOS Simulator", id: udid)))
    .option(.parallelTestingEnabled(true))
    .test()
    .run()
```

Build a `-destination` value with ``XcodeBuildDestinationSpecifier`` factories such as
``XcodeBuildDestinationSpecifier/simulator(platform:name:os:)`` and
``XcodeBuildDestinationSpecifier/generic(platform:)``.

``XcodeBuild/showDestinations()`` builds the `-showdestinations` command. Running it, filtering the
result, and deciding what a failure means are up to the caller. ``XcodeBuildDestination/parse(_:)``
is a pure function that turns the captured output into ``XcodeBuildDestination`` values. Use
``XcodeBuildDestination/isGeneric`` to tell generic build destinations from runnable ones, and
``XcodeBuildDestination/specifier`` to pass one back to `xcodebuild`.

## Topics

### Building and testing

- ``XcodeBuild``
- ``XcodeBuildOption``
- ``XcodeBuildContainer``

### Packaging

- ``XcodeBuildXCFrameworkInput``

### Destinations

- ``XcodeBuildDestination``
- ``XcodeBuildDestinationSpecifier``

### Developer directory

- ``XcodeSelect``
