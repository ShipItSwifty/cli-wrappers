# ``SwiftPMKit``

Typed argv builders for the `swift` package commands: build, test, run, the `swift package`
subcommands, and `swift format`.

## Overview

``SwiftPM`` models `swift build`, `swift test` (and `swift test list`), `swift run`, the
`swift package` subcommands that inspect a package, resolve and edit its dependencies, clean its
build directory, edit its manifest, and run its command plugins, `swift format lint`, `format`, and
`dump-configuration`, and `swift --version`. The global options (``SwiftPM/packagePath(_:)``,
``SwiftPM/scratchPath(_:)``, ``SwiftPM/configuration(_:)``, and the ``SwiftPMOption`` list) stay
configured when another operation is selected, and render only for the operations that take them.

```swift
let package = SwiftPM(context: shell).packagePath("ExamplePackage").configuration(.debug)

let build = try await package.build(subset: .allIncludingTests, codeCoverage: true).run()
let tests = try await package.test(eventStreamOutputPath: "events.jsonl", codeCoverage: true, skipBuild: true).run()
let coveragePath = try await package.codeCoveragePath().run()
```

Options the tool rejects together are one typed value: ``SwiftPMBuildSubset`` is one of
`--product`, `--target`, and `--build-tests`, ``SwiftPMParallelism`` passes `--num-workers` only
with `--parallel`, and ``SwiftPMPin`` is one of the pins `swift package resolve` takes.

Every option value renders attached to its option (`--product=<product>`, `--filter=<pattern>`,
`--package-path=<path>`), because `swift` reads a separate value that starts with a dash as the
next option. The `-X…` options keep their value as the next argument, which the tool always reads
as a value, and the paths of `compute-checksum`, `format lint`, and `format format` render after a
`--`.

``SwiftPM/describePackage(type:)``, ``SwiftPM/dumpPackage()``, and
``SwiftPM/showDependencies(format:outputPath:)`` evaluate `Package.swift`, which runs the package's
own code; ``SwiftPM/runExecutable(_:arguments:skipBuild:buildTests:)`` and the command plugins run
it too. Operations that change the package, its dependencies, or its build directory are marked
**Mutating**.

SwiftPMKit declares its own family instead of extending SwiftyShell's `Swift` type: enabling that
SwiftyShell trait adds a public type named `Swift` to every module that imports SwiftyShell, which
shadows the standard library's module name.

## Topics

### Command family

- ``SwiftPM``

### Global options

- ``SwiftPMOption``
- ``SwiftPMConfiguration``
- ``SwiftPMBuildSystem``
- ``SwiftPMManifestCacheMode``
- ``SwiftPMCheckingMode``
- ``SwiftPMSanitizer``
- ``SwiftPMImportCheckMode``
- ``SwiftPMDebugInfoFormat``

### Build and test

- ``SwiftPMBuildSubset``
- ``SwiftPMParallelism``
- ``SwiftPMRepeatCondition``
- ``SwiftPMSBOM``
- ``SwiftPMSBOMSpec``
- ``SwiftPMSBOMFilter``

### Package inspection

- ``SwiftPMDescribeType``
- ``SwiftPMDependencyFormat``
- ``SwiftPMExecutablesFormat``
- ``SwiftPMTraitsFormat``
- ``SwiftPMAccessLevel``
- ``SwiftPMCompletionMode``

### Dependencies and manifest editing

- ``SwiftPMPin``
- ``SwiftPMDependencyRequirement``
- ``SwiftPMDependencyType``
- ``SwiftPMPackageType``
- ``SwiftPMProductType``
- ``SwiftPMTargetType``
- ``SwiftPMTestingLibrary``
- ``SwiftPMSwiftSetting``
- ``SwiftPMToolsVersionChange``

### Plugins

- ``SwiftPMNetworkPermission``
