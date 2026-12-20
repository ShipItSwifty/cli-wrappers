# ``XcodeGenKit``

Typed argv builders for `xcodegen`, which generates Xcode projects from a YAML or JSON spec.

## Overview

``XcodeGen`` models `generate`, `dump`, `cache`, `version`, and `help`. The spec options
(``XcodeGen/spec(_:)``, ``XcodeGen/projectRoot(_:)``, ``XcodeGen/quiet(_:)``, ``XcodeGen/noEnv(_:)``)
stay configured when another subcommand is selected, so one configured value can dump the resolved
spec and then generate the project:

```swift
let xcodegen = XcodeGen(context: shell).spec("project.yml").quiet()

let resolvedSpec = try await xcodegen.dump(type: .json).run()
let generated = try await xcodegen.generate(useCache: true).run()
```

Generating writes the `.xcodeproj`, and `cache` writes the cache file, so both are marked
**Mutating**. ``XcodeGen/version()`` takes none of the spec options.

## Topics

### Command family

- ``XcodeGen``
- ``XcodeGenDumpType``
