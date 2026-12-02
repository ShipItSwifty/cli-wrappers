# ``XcodeBuildKit``

Typed argv builders for `xcodebuild` and `xcode-select`, plus destination discovery.

## Overview

``XcodeBuild`` builds the argument list for one `xcodebuild` action. Pick the container with
``XcodeBuild/project(_:)`` or ``XcodeBuild/workspace(_:)``, add typed ``XcodeBuildOption`` values and
build settings, then select an action such as ``XcodeBuild/build(clean:)`` or ``XcodeBuild/test()``.
`command()` returns the pure command value; `run()` executes it.

```swift
let output = try await XcodeBuild(context: shell)
    .workspace("App.xcworkspace")
    .option(.scheme("App"))
    .option(.destination("platform=iOS Simulator,id=\(udid)"))
    .option(.parallelTestingEnabled(true))
    .test()
    .run()
```

``DestinationDiscovery`` runs `xcodebuild -showdestinations` and parses the result into
``XcodebuildDestination`` values. Discovery excludes generic build destinations by default.
Pass `includeGeneric: true` to include them and use ``XcodebuildDestination/isGeneric`` to identify
them. Discovery throws when `xcodebuild` fails without listing a matching destination.
Use ``DestinationDiscovery/parseDestinations(from:)`` to parse output directly.

## Topics

### Building and testing

- ``XcodeBuild``
- ``XcodeBuildOption``
- ``XcodeBuildContainer``

### Packaging

- ``XcodeBuildXCFrameworkInput``

### Destinations

- ``DestinationDiscovery``
- ``XcodebuildDestination``

### Developer directory

- ``XcodeSelect``
