# ``FastlaneKit``

Build commands to run fastlane lanes and actions, inspect available lanes, and manage plugins.

## Overview

``Fastlane`` resolves `fastlane` through `PATH` by default. Supply a Bundler path to run
`bundle exec fastlane` with the project's locked dependencies.

Global flags and environment names persist when you select another operation.
The new operation replaces the previous operation and its trailing arguments.
``Fastlane/lane(_:platform:options:)`` renders `fastlane trigger [<platform>] <lane>`, so a lane
named like a built-in command, such as `docs` or `list`, still runs the lane.

```swift
let output = try await Fastlane(context: shell, bundlerPath: "bundle")
    .environments(["staging"])
    .lane("beta", platform: "ios", options: ["build_number": "42"])
    .run()
```

**Mutating** operations include plugin changes and documentation generation.
Lanes and actions can also modify files or publish builds. Keep secrets out of lane
options and action parameters because they appear in the command arguments.

## Topics

### Commands and lane metadata

- ``Fastlane``
- ``FastlaneLane``
