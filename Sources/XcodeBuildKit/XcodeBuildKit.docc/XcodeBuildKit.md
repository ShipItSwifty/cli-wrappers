# ``XcodeBuildKit``

Typed argv builders for `xcodebuild` and `xcode-select`, plus a typed parser for `-showdestinations` output.

## Overview

``XcodeBuild`` builds the argument list for one `xcodebuild` invocation. Pick the container with
``XcodeBuild/project(_:)`` or ``XcodeBuild/workspace(_:)``, add typed ``XcodeBuildOption`` values and
build settings, then select what `xcodebuild` does with an operation such as
``XcodeBuild/build(clean:)``, ``XcodeBuild/test()``, or ``XcodeBuild/showBuildSettings(json:action:)``.
`command()` returns the pure command value; `run()` executes it.

The container, options, and build settings are configuration: they stay in place when another
operation is selected, so one configured value can build and then test. An ``XcodeBuildOption``
only modifies an action; anything that selects the action is a method of ``XcodeBuild``.

```swift
let output = try await XcodeBuild(context: shell)
    .workspace("App.xcworkspace")
    .option(.scheme("App"))
    .option(.destination(.id(platform: .iOSSimulator, id: udid)))
    .option(.parallelTestingEnabled(true))
    .test()
    .run()
```

Build a `-destination` value with ``XcodeBuildDestinationSpecifier`` factories such as
``XcodeBuildDestinationSpecifier/simulator(platform:name:os:)`` and
``XcodeBuildDestinationSpecifier/generic(platform:variant:)``. Platforms and variants are open
types, ``XcodeBuildDestinationPlatform`` and ``XcodeBuildDestinationVariant``, separate from the
``XcodeBuildPlatform`` names `-downloadPlatform` takes.

``XcodeBuild/showDestinations()`` builds the `-showdestinations` command. Running it, filtering and
ordering the result, and deciding what a failure means are up to the caller.
``XcodeBuildDestination/parse(_:)`` is a pure function that turns the captured output into
``XcodeBuildDestination`` values, in the order `xcodebuild` lists them. Use
``XcodeBuildDestination/isGeneric`` to tell generic build destinations from runnable ones, and
``XcodeBuildDestination/specifier`` to pass one back to `xcodebuild`. The specifier carries the
destination's architecture and variant, because the Mac is listed once per variant (native,
Mac Catalyst, DriverKit, Designed for iPad) under one identifier.

### Build actions

``XcodeBuildAction`` lists every build action `xcodebuild` documents. The action methods
(``XcodeBuild/build(clean:)``, ``XcodeBuild/test()``, ``XcodeBuild/install()``, …) select one;
``XcodeBuild/actions(_:)`` runs several in order:

```swift
// xcodebuild -project App.xcodeproj -target App clean install
let install = XcodeBuild(context: shell)
    .project("App.xcodeproj")
    .option(.target("App"))
    .actions([.clean, .install])
```

### Other usage forms

Each `xcodebuild` usage form that is not a build action is an operation method, with the flags
that only it takes as parameters: ``XcodeBuild/showTestPlans(json:)``,
``XcodeBuild/exportNotarizedApp(archivePath:exportPath:)``,
``XcodeBuild/exportLocalizations(localizationPath:exportLanguages:defaultLanguage:includeScreenshots:)``,
``XcodeBuild/downloadPlatform(_:exportPath:buildVersion:architectureVariant:)``,
``XcodeBuild/showComponent(_:json:buildVersion:)``, and the rest. Methods that install, delete,
or rewrite something on the machine or in the project are marked **Mutating**.

The forms that read no project (`-exportArchive`, `-create-xcframework`, `-exportNotarizedApp`,
`-version`, `-find-executable`, `-find-library`, `-showsdks`, `-usage`, `-help`, and the license,
first launch, platform, component, and device support forms) are standalone: the container stays
configured but does not render for them. Every option and build setting does, except what the form
rejects: `-exportArchive` and `-exportNotarizedApp` reject `-scheme` and so `-derivedDataPath`,
which needs a scheme, and `-create-xcframework` rejects every option and build setting. One
configured value can archive and then export:

```swift
let builder = XcodeBuild(context: shell)
    .workspace("App.xcworkspace")
    .option(.scheme("App"))
    .option(.allowProvisioningUpdates)
let archive = builder.archive(path: "build/App.xcarchive")
// xcodebuild -exportArchive -archivePath build/App.xcarchive -exportOptionsPlist ExportOptions.plist -allowProvisioningUpdates
let export = builder.exportArchive(archivePath: "build/App.xcarchive", exportOptionsPlist: "ExportOptions.plist")
```

### Options and actions the wrapper does not model

``XcodeBuildOption`` has a public initializer for a flag without a factory, ``XcodeBuild/custom(_:)``
selects an action without a method, and ``XcodeBuild/trailingArguments(_:)`` places raw arguments
after everything else:

```swift
let command = XcodeBuild(context: shell)
    .workspace("App.xcworkspace")
    .option(.scheme("App"))
    .option(XcodeBuildOption("-newFlag", "value"))
    .custom(["-newAction"])
```

## Topics

### Building and testing

- ``XcodeBuild``
- ``XcodeBuildAction``
- ``XcodeBuildOption``
- ``XcodeBuildContainer``

### Packaging

- ``XcodeBuildXCFrameworkInput``

### Option values

- ``XcodeBuildTestDiagnosticsCollection``
- ``XcodeBuildTestEnumerationStyle``
- ``XcodeBuildTestEnumerationFormat``
- ``XcodeBuildPackageAuthorizationProvider``
- ``XcodeBuildPackageRegistryTransformation``
- ``XcodeBuildPackagePolicy``
- ``XcodeBuildSCMProvider``

### Platforms and components

- ``XcodeBuildPlatform``
- ``XcodeBuildArchitectureVariant``
- ``XcodeBuildComponent``

### Destinations

- ``XcodeBuildDestination``
- ``XcodeBuildDestinationSpecifier``
- ``XcodeBuildDestinationPlatform``
- ``XcodeBuildDestinationVariant``

### Developer directory

- ``XcodeSelect``
