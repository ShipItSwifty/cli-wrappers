# ``LLVMCovKit``

Typed argv builders for `llvm-cov`, which reports source-based code coverage.

## Overview

``LLVMCov`` reads the coverage of an instrumented binary from the `.profdata` file an instrumented
run produced. ``LLVMCov/report(binary:profile:sources:showFunctions:)`` summarises it per file,
``LLVMCov/show(binary:profile:sources:format:outputDir:options:)`` annotates the source line by
line, and
``LLVMCov/export(binary:profile:sources:format:summaryOnly:skipBranches:skipExpansions:skipFunctions:unifyInstantiations:)``
writes JSON or LCOV for other tools. Each takes an ``LLVMCovProfile``, because `llvm-cov` requires
exactly one of `-instr-profile` and `-empty-profile`.

`LLVMCov(context:launcher:)` takes the `XcrunLauncher` that XcrunKit declares. The default runs
`xcrun llvm-cov …`, the copy in the selected Xcode; `.direct(path:)` runs an `llvm-cov`
executable instead, for example on Linux, which has no `xcrun`.

```swift
let lcov = try await LLVMCov(context: shell, launcher: .direct(path: "llvm-cov"))
    .options([.ignoreFilenameRegex("Tests/")])
    .export(binary: ".build/debug/ExamplePackageTests.xctest", profile: .instrProfile("default.profdata"), format: .lcov)
    .run()
```

The ``LLVMCovOption`` values set with ``LLVMCov/option(_:)`` or ``LLVMCov/options(_:)``, such as
``LLVMCovOption/ignoreFilenameRegex(_:)``, ``LLVMCovOption/object(_:)``, and
``LLVMCovOption/pathEquivalence(from:to:)``, stay configured when another of `report`, `show`, and
`export` is selected, in either call order, and never reach `gcov`, `--version`, or
``LLVMCov/custom(_:)``. ``LLVMCovShowOption`` values belong to one `show` call.

The binary and source paths render last, after a `--`, so a path that starts with `-` stays a
path. Add a flag the wrapper does not model with ``LLVMCov/trailingArguments(_:)``, which renders
before that `--`, and select another `llvm-cov` subcommand with ``LLVMCov/custom(_:)``.

## Topics

### Command family

- ``LLVMCov``
- ``LLVMCovProfile``

### report, show, and export

- ``LLVMCovOption``
- ``LLVMCovExportFormat``
- ``LLVMCovShowOption``
- ``LLVMCovShowFormat``
- ``LLVMCovShowBranches``

### gcov

- ``LLVMCovGcovOption``
