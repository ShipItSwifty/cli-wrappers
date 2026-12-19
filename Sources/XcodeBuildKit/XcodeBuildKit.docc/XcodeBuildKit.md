# ``XcodeBuildKit``

Typed argv builders for `xcodebuild` and `xcode-select`, plus a typed parser for `-showdestinations` output.

## Overview

``XcodeBuild`` builds the argument list for one `xcodebuild` invocation. Pick the container with
``XcodeBuild/project(_:)`` or ``XcodeBuild/workspace(_:)``, add typed ``XcodeBuildOption`` values and
build settings, then select what `xcodebuild` does with an operation such as
``XcodeBuild/build(clean:)``, ``XcodeBuild/test()``, or ``XcodeBuild/showBuildSettings(json:)``.
`command()` returns the pure command value; `run()` executes it.

The container, options, and build settings are configuration: they stay in place when another
operation is selected, so one configured value can build and then test. An ``XcodeBuildOption``
only modifies an action; anything that selects the action is a method of ``XcodeBuild``.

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

### Options and actions the wrapper does not model

``XcodeBuildOption`` has a public initializer for a flag without a factory, ``XcodeBuild/custom(_:)``
selects an action without a method, and ``XcodeBuild/trailingArguments(_:)`` places raw arguments
after everything else:

```swift
let plans = XcodeBuild(context: shell)
    .workspace("App.xcworkspace")
    .option(.scheme("App"))
    .option(XcodeBuildOption("-json"))
    .custom(["-showTestPlans"])
```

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
