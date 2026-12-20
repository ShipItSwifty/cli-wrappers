# ``BazelKit``

Typed argv builders for `bazel` and `bazelisk`, for Bazel 8 and 9.

## Overview

``Bazel`` renders each part where Bazel expects it: startup options before the command, then the
command, its options, the targets, and the arguments of
``Bazel/runTarget(_:arguments:scriptPath:runInCWD:)`` after a `--`. Startup options and command options persist when another command is selected; the targets
belong to the command and are replaced with it.

The flags are those of the Bazel 8 and Bazel 9 command-line references. A flag that Bazel 9
deprecates but Bazel 8 and 9 still accept, such as `--batch`, stays and is documented as deprecated.
Bazel 7 is not targeted. A flag a later release added, such as `--run_in_cwd` (Bazel 8.5), says so
in its documentation; Bazel itself rejects a flag its version does not know.

Pass `executablePath: "bazelisk"` (or a workspace-local wrapper such as `./tools/bazel`) to choose
the launcher.

```swift
let bazel = Bazel(context: shell, executablePath: "bazelisk")
    .startupOption(.outputBase("/tmp/example-output-base"))
    .options([.config("ci"), .keepGoing])

let tests = try await bazel.option(.testOutput(.errors)).test(["//app:unit_tests"]).run()
let labels = try await bazel.query("deps(//app:App)", output: .label).run()
```

``BazelOption`` and ``BazelStartupOption`` have a public initializer for a flag without a factory,
for example `BazelOption("--remote_cache", "grpcs://cache.example.test")`.

## Topics

### Command family

- ``Bazel``
- ``BazelModSubcommand``

### Options

- ``BazelStartupOption``
- ``BazelOption``
- ``BazelCompilationMode``
- ``BazelTestOutput``
- ``BazelAutoSetting``

### Query output

- ``BazelQueryOutput``
- ``BazelCQueryOutput``
- ``BazelAQueryOutput``
