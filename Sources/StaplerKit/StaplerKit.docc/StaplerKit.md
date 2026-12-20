# ``StaplerKit``

Typed argv builders for `xcrun stapler`, which attaches and validates notarization tickets.

## Overview

``Stapler`` staples the ticket of a notarized disk image, app bundle, or flat installer package to
the file, so Gatekeeper can verify it offline, and validates a stapled ticket. Both operations fetch
the latest ticket from Apple's ticketing service.

`Stapler(context:launcher:)` runs `xcrun stapler` by default; `launcher: .direct(path:)` runs the
`stapler` executable itself.

The path follows a `--`, so a file name that starts with a dash stays a file name.

```swift
let staple = Stapler(context: shell).verbose().staple("build/ExampleApp.dmg")
// staple.command().arguments == ["stapler", "staple", "-v", "--", "build/ExampleApp.dmg"]
```

``Stapler/staple(_:)`` changes the file, so it is marked **Mutating**.

## Topics

### Command family

- ``Stapler``
