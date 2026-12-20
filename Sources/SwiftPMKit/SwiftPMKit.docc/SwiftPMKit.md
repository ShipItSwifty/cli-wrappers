# ``SwiftPMKit``

Typed argv builders for the `swift` package commands: build, test, coverage, format, and manifest
inspection.

## Overview

``SwiftPM`` models `swift build`, `swift test`, `swift format lint`, and the `swift package`
subcommands that describe or resolve a package. The package options (``SwiftPM/packagePath(_:)``,
``SwiftPM/scratchPath(_:)``, ``SwiftPM/configuration(_:)``) stay configured when another operation
is selected, and render only for the operations that take them.

```swift
let package = SwiftPM(context: shell).packagePath("ExamplePackage").configuration(.debug)

let build = try await package.build(buildTests: true).run()
let tests = try await package.test(eventStreamOutputPath: "events.jsonl", enableCodeCoverage: true, skipBuild: true).run()
let coveragePath = try await package.codeCoveragePath().run()
```

``SwiftPM/describePackage(type:)``, ``SwiftPM/dumpPackage()``, and
``SwiftPM/showDependencies(format:outputPath:)`` evaluate `Package.swift`, which runs the package's own code.

SwiftPMKit declares its own family instead of extending SwiftyShell's `Swift` type: enabling that
SwiftyShell trait adds a public type named `Swift` to every module that imports SwiftyShell, which
shadows the standard library's module name.

## Topics

### Command family

- ``SwiftPM``

### Values

- ``SwiftPMConfiguration``
- ``SwiftPMDescribeType``
- ``SwiftPMDependencyFormat``
