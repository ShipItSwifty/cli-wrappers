# ``CocoaPodsKit``

Typed argv builders for CocoaPods' `pod`, run directly or through Bundler.

## Overview

``Pod`` installs and updates the pods an iOS project depends on before `xcodebuild` builds the
generated workspace. Pass `bundlerPath:` to run `bundle exec pod …`, so the CocoaPods version
locked in the project's `Gemfile.lock` is used.

The options (``Pod/projectDirectory(_:)``, ``Pod/verbose(_:)``, ``Pod/noANSI(_:)``,
``Pod/silent(_:)``, ``Pod/allowRoot(_:)``) stay configured when another subcommand is selected,
and render only for the subcommands that take them: `--project-directory` reaches `install`,
`update`, `outdated`, `deintegrate`, and the `ipc podfile` subcommands, and `--silent` skips `env`,
`search`, and the `plugins` subcommands, which always print.

```swift
let install = try await Pod(context: shell, bundlerPath: "bundle")
    .projectDirectory("ios")
    .noANSI()
    .install(deployment: true)
    .run()
```

These operations change the project, the local spec repos, the cache, or a published pod, so
they are marked **Mutating**: `install`, `update`, `deintegrate`, `init`
(``Pod/initialize(path:)``), `repo add`, `repo add-cdn`, `repo update`, `repo remove`,
`repo push`, `spec create`, `trunk push`, `trunk deprecate`, `cache clean`, and
`ipc update-search-index`.

## Topics

### Command family

- ``Pod``

### Values

- ``PodPlatform``
- ``PodLintOptions``
- ``PodRepoPushOptions``
