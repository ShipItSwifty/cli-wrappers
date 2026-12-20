# ``XcodeProjCLIKit``

Typed argv builders for `xcrun xcodeproj`, Xcode's command-line editor for `.xcodeproj` files.

## Overview

``XcodeProjCLI`` models every leaf command of `xcodeproj`: creating a project, reading and writing
raw build settings, linking xcconfig files, adding and removing targets, dependencies, and build
phases, editing the group tree and target membership, and managing Swift package dependencies.

`XcodeProjCLI(context:launcher:)` runs `xcrun xcodeproj` by default. Pass `launcher: .direct(path:)`
with the path `xcrun --find xcodeproj` reports to skip the `xcrun` lookup on every call.

``XcodeProjCLI/project(_:)`` persists across operations and reaches every operation except
``XcodeProjCLI/initProject(_:)``. Values that select a mode are typed, so combinations `xcodeproj`
rejects do not compile: ``XcodeProjSettingValue`` picks `setting set` or `setting set-multi`,
``XcodeProjPackageRequirement`` is exactly one version requirement, ``XcodeProjGroupFolder`` is at
most one folder mode, ``XcodeProjProductLink`` passes `--product` and `--target` together, and
``XcodeProjEmbedding`` only passes `--no-codesign` with `--embed`.

```swift
let set = XcodeProjCLI(context: shell)
    .project("/tmp/ExampleApp/ExampleApp.xcodeproj")
    .settingSet("OTHER_LDFLAGS", value: .list(["-ObjC", "-lz"]), target: "ExampleApp")
```

This produces the following command.

```text
xcrun xcodeproj setting set-multi --project=/tmp/ExampleApp/ExampleApp.xcodeproj --target=ExampleApp -- OTHER_LDFLAGS -ObjC -lz
```

Every operation's positionals follow a `--`, after its flags and any
``XcodeProjCLI/trailingArguments(_:)``, so a name, path, or value that starts with `-` stays a
positional. Every option value is attached to its option (`--target=<name>`), because `xcodeproj`
reads a separate value that starts with a dash as the next option. `xcodeproj` prints
human-readable text only, so the wrapper decodes none of its output.
Operations that change the project file are marked **Mutating** in their documentation.

## Topics

### Command family

- ``XcodeProjCLI``

### Settings and packages

- ``XcodeProjSettingValue``
- ``XcodeProjPackageRequirement``
- ``XcodeProjProductLink``
- ``XcodeProjEmbedding``

### Targets and build phases

- ``XcodeProjProductType``
- ``XcodeProjPhaseKind``
- ``XcodeProjPhasePosition``
- ``XcodeProjScript``
- ``XcodeProjCopyDestination``

### Groups

- ``XcodeProjGroupFolder``
- ``XcodeProjHeaderVisibility``
