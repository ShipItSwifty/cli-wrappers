# ``LLVMCovKit``

Typed argv builders for `llvm-cov`, which reports source-based code coverage.

## Overview

``LLVMCov`` reads the coverage of an instrumented binary from the `.profdata` file an instrumented
run produced. ``LLVMCov/report(binary:instrumentProfile:sources:showFunctions:)`` summarises it per file,
``LLVMCov/show(binary:instrumentProfile:sources:format:outputDir:options:)`` annotates the source line by line, and
``LLVMCov/export(binary:instrumentProfile:sources:format:summaryOnly:skipBranches:skipExpansions:skipFunctions:unifyInstantiations:)`` writes JSON or LCOV for other
tools.

`LLVMCov(context:launcher:)` takes the `XcrunLauncher` that XcrunKit declares. The default runs
`xcrun llvm-cov …`, the copy in the selected Xcode; `.direct(path:)` runs an `llvm-cov`
executable instead, for example on Linux, which has no `xcrun`.

```swift
let lcov = try await LLVMCov(context: shell, launcher: .direct(path: "llvm-cov"))
    .export(binary: ".build/debug/ExamplePackageTests.xctest", instrumentProfile: "default.profdata", format: .lcov)
    .run()
```

Add a flag the wrapper does not model, such as `-ignore-filename-regex=<pattern>`, with
``LLVMCov/trailingArguments(_:)``, and select another `llvm-cov` subcommand with
``LLVMCov/custom(_:)``.

## Topics

### Command family

- ``LLVMCov``
- ``LLVMCovExportFormat``
